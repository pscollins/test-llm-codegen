#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <math.h>
#include <sched.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>
#include <linux/perf_event.h>

#include "abi_trampoline.h"

/* Reference kernel compiled with -Dkernel_gemm=ref_kernel_gemm */
extern void ref_kernel_gemm(
    int ni, int nj, int nk,
    double alpha, double beta,
    double *C, const double *A, const double *B
);

/* ---------- ABI Register Names ---------- */

#if defined(__x86_64__)
static const char *ABI_REG_NAMES[] = {"rbx", "rbp", "r12", "r13", "r14", "r15"};
#elif defined(__riscv)
static const char *ABI_REG_NAMES[] = {
    "s0", "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11",
    "fs0", "fs1", "fs2", "fs3", "fs4", "fs5", "fs6", "fs7", "fs8", "fs9", "fs10", "fs11"
};
#else
static const char *ABI_REG_NAMES[] = {};
#endif

int abi_reg_count(void) {
    return (int)(sizeof(ABI_REG_NAMES) / sizeof(ABI_REG_NAMES[0]));
}

const char *abi_reg_name(int bit_index) {
    if (bit_index < 0 || bit_index >= abi_reg_count()) {
        return NULL;
    }
    return ABI_REG_NAMES[bit_index];
}

/* ---------- RISC-V ROI Hint Markers (Architectural NOPs) ---------- */

static inline void roi_start(bool enabled) {
    if (!enabled) return;
#if defined(__riscv)
    __asm__ volatile("slti zero, zero, 0x701" ::: "memory");
#endif
}

static inline void roi_end(bool enabled) {
    if (!enabled) return;
#if defined(__riscv)
    __asm__ volatile("slti zero, zero, 0x702" ::: "memory");
#endif
}

/* ---------- Deterministic PRNG (xoshiro256**) ---------- */

typedef struct {
    uint64_t s[4];
} rng_t;

static inline uint64_t rotl64(const uint64_t x, int k) {
    return (x << k) | (x >> (64 - k));
}

static uint64_t splitmix64(uint64_t *x) {
    uint64_t z = (*x += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}

static void rng_seed(rng_t *r, uint64_t seed) {
    for (int i = 0; i < 4; i++) {
        r->s[i] = splitmix64(&seed);
    }
}

static uint64_t rng_u64(rng_t *r) {
    const uint64_t result = rotl64(r->s[1] * 5, 7) * 9;
    const uint64_t t = r->s[1] << 17;
    r->s[2] ^= r->s[0];
    r->s[3] ^= r->s[1];
    r->s[1] ^= r->s[2];
    r->s[0] ^= r->s[3];
    r->s[2] ^= t;
    r->s[3] = rotl64(r->s[3], 45);
    return result;
}

static double rng_double(rng_t *r, double lo, double hi) {
    double u = (double)(rng_u64(r) >> 11) * (1.0 / 9007199254740992.0);
    return lo + u * (hi - lo);
}

/* ---------- Guarded Buffer Allocation ---------- */

#define GUARD_BYTES 64
#define GUARD_PATTERN 0xA5

typedef struct {
    uint8_t *raw;
    double *data;
    size_t count;
    size_t data_bytes;
} guarded_buf_t;

static guarded_buf_t alloc_guarded_doubles(size_t count) {
    guarded_buf_t b;
    b.count = count;
    b.data_bytes = count * sizeof(double);
    size_t total = GUARD_BYTES + b.data_bytes + GUARD_BYTES;
    /* Align to 64 bytes so data pointer is also 64-byte aligned */
    size_t alloc_size = ((total + 63) / 64) * 64;
    if (posix_memalign((void **)&b.raw, 64, alloc_size) != 0) {
        fprintf(stderr, "Out of memory allocating %zu bytes\n", alloc_size);
        exit(2);
    }
    memset(b.raw, GUARD_PATTERN, GUARD_BYTES);
    memset(b.raw + GUARD_BYTES + b.data_bytes, GUARD_PATTERN, GUARD_BYTES);
    b.data = (double *)(b.raw + GUARD_BYTES);
    return b;
}

static bool check_guarded_buf(const guarded_buf_t *b, const char **where) {
    for (size_t i = 0; i < GUARD_BYTES; i++) {
        if (b->raw[i] != GUARD_PATTERN) {
            if (where) *where = "underflow (before start)";
            return false;
        }
    }
    const uint8_t *tail = b->raw + GUARD_BYTES + b->data_bytes;
    for (size_t i = 0; i < GUARD_BYTES; i++) {
        if (tail[i] != GUARD_PATTERN) {
            if (where) *where = "overflow (past end)";
            return false;
        }
    }
    return true;
}

static void free_guarded_buf(guarded_buf_t *b) {
    free(b->raw);
    b->raw = NULL;
    b->data = NULL;
}

/* ---------- Perf Counters & High-Res Timers ---------- */

static long perf_event_open_wrap(struct perf_event_attr *hw_event) {
    return syscall(__NR_perf_event_open, hw_event, 0, -1, -1, 0);
}

static int open_perf_counter(uint32_t type, uint64_t config) {
    struct perf_event_attr pe;
    memset(&pe, 0, sizeof(pe));
    pe.type = type;
    pe.size = sizeof(pe);
    pe.config = config;
    pe.disabled = 1;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    return (int)perf_event_open_wrap(&pe);
}

typedef struct {
    int fd_cycles;
    int fd_insts;
    int fd_l1d_loads;
    int fd_l1d_misses;
    int fd_llc_misses;
    int fd_branch_misses;
    bool has_pmu_cycles;
} perf_ctx_t;

static void perf_ctx_init(perf_ctx_t *ctx) {
    ctx->fd_cycles = open_perf_counter(PERF_TYPE_HARDWARE, PERF_COUNT_HW_CPU_CYCLES);
    ctx->fd_insts = open_perf_counter(PERF_TYPE_HARDWARE, PERF_COUNT_HW_INSTRUCTIONS);
    ctx->fd_l1d_loads = open_perf_counter(
        PERF_TYPE_HW_CACHE,
        (PERF_COUNT_HW_CACHE_L1D) |
        (PERF_COUNT_HW_CACHE_OP_READ << 8) |
        (PERF_COUNT_HW_CACHE_RESULT_ACCESS << 16)
    );
    ctx->fd_l1d_misses = open_perf_counter(
        PERF_TYPE_HW_CACHE,
        (PERF_COUNT_HW_CACHE_L1D) |
        (PERF_COUNT_HW_CACHE_OP_READ << 8) |
        (PERF_COUNT_HW_CACHE_RESULT_MISS << 16)
    );
    ctx->fd_llc_misses = open_perf_counter(
        PERF_TYPE_HW_CACHE,
        (PERF_COUNT_HW_CACHE_LL) |
        (PERF_COUNT_HW_CACHE_OP_READ << 8) |
        (PERF_COUNT_HW_CACHE_RESULT_MISS << 16)
    );
    ctx->fd_branch_misses = open_perf_counter(PERF_TYPE_HARDWARE, PERF_COUNT_HW_BRANCH_MISSES);
    ctx->has_pmu_cycles = (ctx->fd_cycles >= 0);
}

static void perf_fd_reset_enable(int fd) {
    if (fd >= 0) {
        ioctl(fd, PERF_EVENT_IOC_RESET, 0);
        ioctl(fd, PERF_EVENT_IOC_ENABLE, 0);
    }
}

static int64_t perf_fd_disable_read(int fd) {
    if (fd < 0) return -1;
    ioctl(fd, PERF_EVENT_IOC_DISABLE, 0);
    uint64_t val = 0;
    if (read(fd, &val, sizeof(val)) != (ssize_t)sizeof(val)) return -1;
    return (int64_t)val;
}

static void perf_ctx_close(perf_ctx_t *ctx) {
    int fds[] = {
        ctx->fd_cycles, ctx->fd_insts, ctx->fd_l1d_loads,
        ctx->fd_l1d_misses, ctx->fd_llc_misses, ctx->fd_branch_misses
    };
    for (size_t i = 0; i < sizeof(fds) / sizeof(fds[0]); i++) {
        if (fds[i] >= 0) close(fds[i]);
    }
}

static inline uint64_t read_tsc(void) {
#if defined(__x86_64__)
    unsigned int aux;
    uint32_t lo, hi;
    __asm__ volatile("rdtscp" : "=a"(lo), "=d"(hi), "=c"(aux) :: "memory");
    return ((uint64_t)hi << 32) | lo;
#else
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC_RAW, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
#endif
}

static inline uint64_t read_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC_RAW, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static int cmp_u64(const void *a, const void *b) {
    uint64_t va = *(const uint64_t *)a;
    uint64_t vb = *(const uint64_t *)b;
    return (va > vb) - (va < vb);
}

static void flush_llc(uint8_t *scratch, size_t bytes) {
    volatile uint8_t acc = 0;
    for (size_t i = 0; i < bytes; i += 64) {
        scratch[i] ^= 1;
        acc ^= scratch[i];
    }
    (void)acc;
}

/* ---------- JSON Helpers ---------- */

static void print_clobbered_regs_json(uint32_t mask) {
    printf("[");
    bool first = true;
    for (int i = 0; i < abi_reg_count(); i++) {
        if (mask & (1U << i)) {
            if (!first) printf(", ");
            printf("\"%s\"", abi_reg_name(i));
            first = false;
        }
    }
    printf("]");
}

/* ---------- GEMM Fuzzing ---------- */

typedef struct {
    int ni, nj, nk;
    int pattern; /* 0=random, 1=zeros, 2=ones, 3=alternating, 4=beta_zero, 5=alpha_zero */
} gemm_case_t;

static int run_gemm_fuzz(
    void *cand_fn,
    uint64_t seed,
    int num_random,
    double rtol,
    double atol
) {
    static const gemm_case_t edge_cases[] = {
        {1, 1, 1, 0},
        {1, 1, 1, 1},
        {1, 1, 1, 4},
        {1, 1, 1, 5},
        {1, 7, 3, 0},
        {3, 1, 5, 0},
        {2, 3, 4, 2},
        {7, 9, 5, 3},
        {8, 8, 8, 0},
        {15, 17, 13, 0},
        {16, 16, 16, 0},
        {31, 33, 19, 0}
    };
    const int num_edges = (int)(sizeof(edge_cases) / sizeof(edge_cases[0]));
    const int total_cases = num_edges + num_random;

    rng_t rng;
    rng_seed(&rng, seed);

    double global_max_abs = 0.0;
    double global_max_rel = 0.0;

    for (int tc = 0; tc < total_cases; tc++) {
        gemm_case_t c;
        if (tc < num_edges) {
            c = edge_cases[tc];
        } else {
            c.ni = 1 + (int)(rng_u64(&rng) % 48);
            c.nj = 1 + (int)(rng_u64(&rng) % 48);
            c.nk = 1 + (int)(rng_u64(&rng) % 48);
            c.pattern = 0;
        }

        size_t sz_c = (size_t)c.ni * (size_t)c.nj;
        size_t sz_a = (size_t)c.ni * (size_t)c.nk;
        size_t sz_b = (size_t)c.nk * (size_t)c.nj;

        guarded_buf_t C_cand = alloc_guarded_doubles(sz_c);
        guarded_buf_t A_buf = alloc_guarded_doubles(sz_a);
        guarded_buf_t B_buf = alloc_guarded_doubles(sz_b);
        double *C_ref = (double *)malloc(sz_c * sizeof(double));
        double *A_orig = (double *)malloc(sz_a * sizeof(double));
        double *B_orig = (double *)malloc(sz_b * sizeof(double));

        double alpha = rng_double(&rng, -3.0, 3.0);
        double beta = rng_double(&rng, -3.0, 3.0);
        if (c.pattern == 1) {
            alpha = 1.0; beta = 1.0;
        } else if (c.pattern == 4) {
            beta = 0.0;
        } else if (c.pattern == 5) {
            alpha = 0.0;
        }

        for (size_t i = 0; i < sz_c; i++) {
            double v = (c.pattern == 1) ? 0.0 :
                       (c.pattern == 2) ? 1.0 :
                       (c.pattern == 3) ? ((i & 1) ? -2.5 : 2.5) :
                       rng_double(&rng, -10.0, 10.0);
            C_cand.data[i] = v;
            C_ref[i] = v;
        }
        for (size_t i = 0; i < sz_a; i++) {
            double v = (c.pattern == 1) ? 0.0 :
                       (c.pattern == 2) ? 1.0 :
                       (c.pattern == 3) ? ((i & 1) ? 1.5 : -1.5) :
                       rng_double(&rng, -10.0, 10.0);
            A_buf.data[i] = v;
            A_orig[i] = v;
        }
        for (size_t i = 0; i < sz_b; i++) {
            double v = (c.pattern == 1) ? 0.0 :
                       (c.pattern == 2) ? 1.0 :
                       (c.pattern == 3) ? ((i & 1) ? -0.75 : 0.75) :
                       rng_double(&rng, -10.0, 10.0);
            B_buf.data[i] = v;
            B_orig[i] = v;
        }

        /* Run reference */
        ref_kernel_gemm(c.ni, c.nj, c.nk, alpha, beta, C_ref, A_orig, B_orig);

        /* Run candidate through ABI canary trampoline */
        abi_call_args_t args;
        memset(&args, 0, sizeof(args));
        args.fn = cand_fn;
        args.gpr[0] = (uint64_t)(int64_t)c.ni;
        args.gpr[1] = (uint64_t)(int64_t)c.nj;
        args.gpr[2] = (uint64_t)(int64_t)c.nk;
        args.gpr[3] = (uint64_t)(uintptr_t)C_cand.data;
        args.gpr[4] = (uint64_t)(uintptr_t)A_buf.data;
        args.gpr[5] = (uint64_t)(uintptr_t)B_buf.data;
        args.fpr[0] = alpha;
        args.fpr[1] = beta;

        abi_check_result_t abi_res = {0, 0};
        abi_invoke_checked(&args, &abi_res);

        if (abi_res.sp_corrupted || abi_res.clobber_mask != 0) {
            printf("{\"ok\": false, \"failure_type\": \"abi_violation\", "
                   "\"case_index\": %d, \"dims\": [%d, %d, %d], "
                   "\"sp_corrupted\": %s, \"clobbered_regs\": ",
                   tc, c.ni, c.nj, c.nk, abi_res.sp_corrupted ? "true" : "false");
            print_clobbered_regs_json(abi_res.clobber_mask);
            printf("}\n");
            free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
            free(C_ref); free(A_orig); free(B_orig);
            return 1;
        }

        /* Check buffer guard canaries */
        const char *where = NULL;
        if (!check_guarded_buf(&C_cand, &where)) {
            printf("{\"ok\": false, \"failure_type\": \"buffer_canary\", "
                   "\"buffer\": \"C\", \"detail\": \"%s\", "
                   "\"case_index\": %d, \"dims\": [%d, %d, %d]}\n",
                   where, tc, c.ni, c.nj, c.nk);
            free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
            free(C_ref); free(A_orig); free(B_orig);
            return 1;
        }
        if (!check_guarded_buf(&A_buf, &where)) {
            printf("{\"ok\": false, \"failure_type\": \"buffer_canary\", "
                   "\"buffer\": \"A\", \"detail\": \"%s\", "
                   "\"case_index\": %d, \"dims\": [%d, %d, %d]}\n",
                   where, tc, c.ni, c.nj, c.nk);
            free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
            free(C_ref); free(A_orig); free(B_orig);
            return 1;
        }
        if (!check_guarded_buf(&B_buf, &where)) {
            printf("{\"ok\": false, \"failure_type\": \"buffer_canary\", "
                   "\"buffer\": \"B\", \"detail\": \"%s\", "
                   "\"case_index\": %d, \"dims\": [%d, %d, %d]}\n",
                   where, tc, c.ni, c.nj, c.nk);
            free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
            free(C_ref); free(A_orig); free(B_orig);
            return 1;
        }

        /* Verify const inputs A and B were not mutated */
        if (memcmp(A_buf.data, A_orig, sz_a * sizeof(double)) != 0) {
            printf("{\"ok\": false, \"failure_type\": \"input_mutated\", "
                   "\"buffer\": \"A\", \"case_index\": %d, \"dims\": [%d, %d, %d]}\n",
                   tc, c.ni, c.nj, c.nk);
            free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
            free(C_ref); free(A_orig); free(B_orig);
            return 1;
        }
        if (memcmp(B_buf.data, B_orig, sz_b * sizeof(double)) != 0) {
            printf("{\"ok\": false, \"failure_type\": \"input_mutated\", "
                   "\"buffer\": \"B\", \"case_index\": %d, \"dims\": [%d, %d, %d]}\n",
                   tc, c.ni, c.nj, c.nk);
            free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
            free(C_ref); free(A_orig); free(B_orig);
            return 1;
        }

        /* Compare C output elementwise */
        for (size_t i = 0; i < sz_c; i++) {
            double expected = C_ref[i];
            double actual = C_cand.data[i];
            bool exp_nan = isnan(expected);
            bool act_nan = isnan(actual);
            bool exp_inf = isinf(expected);
            bool act_inf = isinf(actual);

            bool mismatch = false;
            double abs_err = 0.0;
            double rel_err = 0.0;

            if (exp_nan || act_nan) {
                mismatch = (exp_nan != act_nan);
            } else if (exp_inf || act_inf) {
                mismatch = !(exp_inf && act_inf && ((expected > 0) == (actual > 0)));
            } else {
                abs_err = fabs(actual - expected);
                double denom = fabs(expected);
                rel_err = (denom > 0.0) ? (abs_err / denom) : abs_err;
                if (abs_err > atol + rtol * denom) {
                    mismatch = true;
                }
                if (abs_err > global_max_abs) global_max_abs = abs_err;
                if (rel_err > global_max_rel) global_max_rel = rel_err;
            }

            if (mismatch) {
                printf("{\"ok\": false, \"failure_type\": \"mismatch\", "
                       "\"case_index\": %d, \"dims\": [%d, %d, %d], "
                       "\"flat_index\": %zu, \"row\": %zu, \"col\": %zu, "
                       "\"expected\": %.17g, \"actual\": %.17g, "
                       "\"abs_error\": %.6e, \"rel_error\": %.6e}\n",
                       tc, c.ni, c.nj, c.nk, i, i / (size_t)c.nj, i % (size_t)c.nj,
                       expected, actual, abs_err, rel_err);
                free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
                free(C_ref); free(A_orig); free(B_orig);
                return 1;
            }
        }

        free_guarded_buf(&C_cand); free_guarded_buf(&A_buf); free_guarded_buf(&B_buf);
        free(C_ref); free(A_orig); free(B_orig);
    }

    printf("{\"ok\": true, \"cases_passed\": %d, \"max_abs_error\": %.6e, \"max_rel_error\": %.6e}\n",
           total_cases, global_max_abs, global_max_rel);
    return 0;
}

/* ---------- GEMM Benchmarking ---------- */

typedef void (*gemm_fn_t)(
    int, int, int, double, double, double *, const double *, const double *
);

static int run_gemm_bench(
    void *cand_fn,
    int ni, int nj, int nk,
    int warmup,
    int trials,
    int core_id,
    bool cold_cache,
    bool roi_markers,
    uint64_t seed
) {
    if (core_id >= 0) {
        cpu_set_t set;
        CPU_ZERO(&set);
        CPU_SET(core_id, &set);
        (void)sched_setaffinity(0, sizeof(set), &set);
    }

    size_t sz_c = (size_t)ni * (size_t)nj;
    size_t sz_a = (size_t)ni * (size_t)nk;
    size_t sz_b = (size_t)nk * (size_t)nj;

    guarded_buf_t C_buf = alloc_guarded_doubles(sz_c);
    guarded_buf_t A_buf = alloc_guarded_doubles(sz_a);
    guarded_buf_t B_buf = alloc_guarded_doubles(sz_b);
    double *C_init = (double *)malloc(sz_c * sizeof(double));

    rng_t rng;
    rng_seed(&rng, seed);
    double alpha = 1.5;
    double beta = 1.2;
    for (size_t i = 0; i < sz_c; i++) C_init[i] = rng_double(&rng, -1.0, 1.0);
    for (size_t i = 0; i < sz_a; i++) A_buf.data[i] = rng_double(&rng, -1.0, 1.0);
    for (size_t i = 0; i < sz_b; i++) B_buf.data[i] = rng_double(&rng, -1.0, 1.0);

    size_t flush_bytes = 64 * 1024 * 1024;
    uint8_t *scratch = NULL;
    if (cold_cache) {
        scratch = (uint8_t *)malloc(flush_bytes);
        if (scratch) memset(scratch, 0x55, flush_bytes);
    }

    gemm_fn_t fn = (gemm_fn_t)cand_fn;

    for (int w = 0; w < warmup; w++) {
        memcpy(C_buf.data, C_init, sz_c * sizeof(double));
        if (cold_cache && scratch) flush_llc(scratch, flush_bytes);
        fn(ni, nj, nk, alpha, beta, C_buf.data, A_buf.data, B_buf.data);
    }

    perf_ctx_t pctx;
    perf_ctx_init(&pctx);

    uint64_t *cycles_arr = (uint64_t *)malloc((size_t)trials * sizeof(uint64_t));
    uint64_t *ns_arr = (uint64_t *)malloc((size_t)trials * sizeof(uint64_t));
    int64_t last_insts = -1, last_l1d_loads = -1, last_l1d_misses = -1;
    int64_t last_llc_misses = -1, last_branch_misses = -1;

    for (int t = 0; t < trials; t++) {
        memcpy(C_buf.data, C_init, sz_c * sizeof(double));
        if (cold_cache && scratch) flush_llc(scratch, flush_bytes);

        perf_fd_reset_enable(pctx.fd_cycles);
        perf_fd_reset_enable(pctx.fd_insts);
        perf_fd_reset_enable(pctx.fd_l1d_loads);
        perf_fd_reset_enable(pctx.fd_l1d_misses);
        perf_fd_reset_enable(pctx.fd_llc_misses);
        perf_fd_reset_enable(pctx.fd_branch_misses);

        uint64_t t0_ns = read_ns();
        uint64_t t0_tsc = read_tsc();
        roi_start(roi_markers);

        fn(ni, nj, nk, alpha, beta, C_buf.data, A_buf.data, B_buf.data);

        roi_end(roi_markers);
        uint64_t t1_tsc = read_tsc();
        uint64_t t1_ns = read_ns();

        int64_t pmu_cyc = perf_fd_disable_read(pctx.fd_cycles);
        last_insts = perf_fd_disable_read(pctx.fd_insts);
        last_l1d_loads = perf_fd_disable_read(pctx.fd_l1d_loads);
        last_l1d_misses = perf_fd_disable_read(pctx.fd_l1d_misses);
        last_llc_misses = perf_fd_disable_read(pctx.fd_llc_misses);
        last_branch_misses = perf_fd_disable_read(pctx.fd_branch_misses);

        cycles_arr[t] = (pmu_cyc > 0) ? (uint64_t)pmu_cyc : (t1_tsc - t0_tsc);
        ns_arr[t] = t1_ns - t0_ns;
    }

    qsort(cycles_arr, (size_t)trials, sizeof(uint64_t), cmp_u64);
    qsort(ns_arr, (size_t)trials, sizeof(uint64_t), cmp_u64);

    uint64_t med_cyc = cycles_arr[trials / 2];
    uint64_t p10_cyc = cycles_arr[trials / 10];
    uint64_t q1_cyc = cycles_arr[trials / 4];
    uint64_t q3_cyc = cycles_arr[(3 * trials) / 4];
    uint64_t med_ns = ns_arr[trials / 2];

    const char *timer_source = pctx.has_pmu_cycles ? "perf_event_open" :
#if defined(__x86_64__)
        "rdtscp_fallback";
#else
        "clock_monotonic_raw";
#endif

    double ipc = (last_insts > 0 && med_cyc > 0) ? ((double)last_insts / (double)med_cyc) : -1.0;

    printf("{\"ok\": true, \"dims\": [%d, %d, %d], \"trials\": %d, "
           "\"timer_source\": \"%s\", "
           "\"cycles_median\": %llu, \"cycles_p10\": %llu, \"cycles_min\": %llu, "
           "\"cycles_max\": %llu, \"cycles_iqr\": %llu, "
           "\"time_ns_median\": %llu, "
           "\"instructions\": %lld, \"ipc\": %.4f, "
           "\"l1d_loads\": %lld, \"l1d_misses\": %lld, "
           "\"llc_misses\": %lld, \"branch_misses\": %lld}\n",
           ni, nj, nk, trials, timer_source,
           (unsigned long long)med_cyc,
           (unsigned long long)p10_cyc,
           (unsigned long long)cycles_arr[0],
           (unsigned long long)cycles_arr[trials - 1],
           (unsigned long long)(q3_cyc - q1_cyc),
           (unsigned long long)med_ns,
           (long long)last_insts,
           ipc,
           (long long)last_l1d_loads,
           (long long)last_l1d_misses,
           (long long)last_llc_misses,
           (long long)last_branch_misses);

    perf_ctx_close(&pctx);
    free(cycles_arr);
    free(ns_arr);
    free(scratch);
    free(C_init);
    free_guarded_buf(&C_buf);
    free_guarded_buf(&A_buf);
    free_guarded_buf(&B_buf);
    return 0;
}

/* ---------- CLI Main ---------- */

int main(int argc, char **argv) {
    const char *kernel = "gemm";
    const char *so_path = NULL;
    const char *symbol = "kernel_gemm";
    const char *mode = "fuzz";
    uint64_t seed = 42;
    int num_random = 40;
    int ni = 128, nj = 128, nk = 128;
    int warmup = 5;
    int trials = 21;
    int core_id = -1;
    bool cold_cache = false;
    bool roi_markers = false;
    double rtol = 1e-9;
    double atol = 1e-11;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--kernel") == 0 && i + 1 < argc) {
            kernel = argv[++i];
        } else if (strcmp(argv[i], "--so") == 0 && i + 1 < argc) {
            so_path = argv[++i];
        } else if (strcmp(argv[i], "--symbol") == 0 && i + 1 < argc) {
            symbol = argv[++i];
        } else if (strcmp(argv[i], "--mode") == 0 && i + 1 < argc) {
            mode = argv[++i];
        } else if (strcmp(argv[i], "--seed") == 0 && i + 1 < argc) {
            seed = strtoull(argv[++i], NULL, 10);
        } else if (strcmp(argv[i], "--num-random") == 0 && i + 1 < argc) {
            num_random = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--ni") == 0 && i + 1 < argc) {
            ni = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--nj") == 0 && i + 1 < argc) {
            nj = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--nk") == 0 && i + 1 < argc) {
            nk = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--warmup") == 0 && i + 1 < argc) {
            warmup = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--trials") == 0 && i + 1 < argc) {
            trials = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--core") == 0 && i + 1 < argc) {
            core_id = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--cold-cache") == 0) {
            cold_cache = true;
        } else if (strcmp(argv[i], "--roi") == 0) {
            roi_markers = true;
        } else if (strcmp(argv[i], "--rtol") == 0 && i + 1 < argc) {
            rtol = strtod(argv[++i], NULL);
        } else if (strcmp(argv[i], "--atol") == 0 && i + 1 < argc) {
            atol = strtod(argv[++i], NULL);
        } else {
            fprintf(stderr, "Unknown argument: %s\n", argv[i]);
            return 2;
        }
    }

    if (!so_path) {
        fprintf(stderr, "Missing required --so <path>\n");
        return 2;
    }

    if (strcmp(kernel, "gemm") != 0) {
        printf("{\"ok\": false, \"failure_type\": \"unknown_kernel\", \"kernel\": \"%s\"}\n", kernel);
        return 2;
    }

    void *handle = dlopen(so_path, RTLD_NOW | RTLD_LOCAL);
    if (!handle) {
        printf("{\"ok\": false, \"failure_type\": \"dlopen_failed\", \"detail\": \"%s\"}\n",
               dlerror());
        return 1;
    }

    dlerror();
    void *fn = dlsym(handle, symbol);
    const char *dlsym_err = dlerror();
    if (!fn || dlsym_err) {
        printf("{\"ok\": false, \"failure_type\": \"dlsym_failed\", \"symbol\": \"%s\", \"detail\": \"%s\"}\n",
               symbol, dlsym_err ? dlsym_err : "null symbol");
        dlclose(handle);
        return 1;
    }

    int rc = 0;
    if (strcmp(mode, "fuzz") == 0) {
        rc = run_gemm_fuzz(fn, seed, num_random, rtol, atol);
    } else if (strcmp(mode, "bench") == 0) {
        rc = run_gemm_bench(fn, ni, nj, nk, warmup, trials, core_id, cold_cache, roi_markers, seed);
    } else {
        printf("{\"ok\": false, \"failure_type\": \"unknown_mode\", \"mode\": \"%s\"}\n", mode);
        rc = 2;
    }

    dlclose(handle);
    return rc;
}
