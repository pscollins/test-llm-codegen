#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/perf_event.h>
#include <linux/seccomp.h>
#include <math.h>
#include <sched.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

#include "abi_trampoline.h"
#include "gemm_cases.h"

#if defined(__riscv)
extern void __tlc_roi_enter(void);
extern void __tlc_roi_exit(void);
extern void __tlc_warmup_enter(void);
extern void __tlc_warmup_exit(void);
#endif

/* ---------- Raw FD I/O (safe under seccomp-bpf) ---------- */

static void write_fd_all(int fd, const void *buf, size_t nbytes) {
    const uint8_t *p = (const uint8_t *)buf;
    size_t remaining = nbytes;
    while (remaining > 0) {
        ssize_t n = write(fd, p, remaining);
        if (n <= 0) {
            if (n < 0 && errno == EINTR) continue;
            _exit(2);
        }
        p += (size_t)n;
        remaining -= (size_t)n;
    }
}

/* ---------- Post-dlopen seccomp-bpf Sandbox (native x86_64) ---------- */

static int install_seccomp_filter(int allowed_pmu_fd) {
#if defined(__x86_64__)
    if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0) {
        return -1;
    }

    /*
     * Strict allowlist BPF filter:
     *   - Verifies AUDIT_ARCH_X86_64
     *   - write(fd=1 or fd=2)
     *   - read(fd=allowed_pmu_fd) and ioctl(fd=allowed_pmu_fd) when PMU active
     *   - clock_gettime, rt_sigreturn, exit, exit_group
     *   - Everything else -> SECCOMP_RET_KILL_PROCESS (SIGSYS)
     */
    struct sock_filter filter[32];
    int n = 0;

    /* Load arch */
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, arch));
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_X86_64, 1, 0);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);

    /* Load syscall nr */
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr));

    /* Always allow exit_group, exit, rt_sigreturn, clock_gettime */
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_exit_group, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_exit, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_rt_sigreturn, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_clock_gettime, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    /* Allow write ONLY on fd 1 or fd 2 */
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_write, 0, 5);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0]));
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, 1, 1, 0);
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, 2, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);

    if (allowed_pmu_fd >= 0) {
        /* Allow read and ioctl ONLY on allowed_pmu_fd */
        filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_ioctl, 1, 0);
        filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_read, 0, 4);
        filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0]));
        filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (uint32_t)allowed_pmu_fd, 0, 1);
        filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);
        filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);
    }

    /* Default: kill process with SIGSYS */
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);

    struct sock_fprog prog = {
        .len = (unsigned short)n,
        .filter = filter,
    };
    if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &prog) != 0) {
        return -1;
    }
    return 0;
#else
    (void)allowed_pmu_fd;
    return 0;
#endif
}

/* ---------- Dual-Alignment PROT_NONE Redzone Buffer Allocator ---------- */

#define SENTINEL_BYTE 0xA5

typedef struct {
    uint8_t *map_base;
    size_t map_len;
    size_t page_size;
    size_t data_pages_len;
    size_t data_offset;   /* offset within data pages */
    size_t data_bytes;
    double *data;
} redzone_buf_t;

static redzone_buf_t alloc_redzone_doubles_at(size_t count, bool end_aligned, void *addr_hint) {
    redzone_buf_t b;
    long ps = sysconf(_SC_PAGESIZE);
    b.page_size = (ps > 0) ? (size_t)ps : 4096;
    b.data_bytes = count * sizeof(double);
    b.data_pages_len = ((b.data_bytes + b.page_size - 1) / b.page_size) * b.page_size;
    if (b.data_pages_len == 0) b.data_pages_len = b.page_size;
    b.map_len = b.page_size + b.data_pages_len + b.page_size;

    void *mem = mmap(addr_hint, b.map_len, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (mem == MAP_FAILED) {
        fprintf(stderr, "mmap failed for %zu bytes\n", b.map_len);
        exit(2);
    }
    b.map_base = (uint8_t *)mem;

    if (mprotect(b.map_base, b.page_size, PROT_NONE) != 0 ||
        mprotect(b.map_base + b.page_size + b.data_pages_len, b.page_size, PROT_NONE) != 0) {
        fprintf(stderr, "mprotect PROT_NONE redzone failed\n");
        exit(2);
    }

    uint8_t *data_region = b.map_base + b.page_size;
    memset(data_region, SENTINEL_BYTE, b.data_pages_len);

    if (end_aligned) {
        /* Flush against trailing PROT_NONE page (8-byte aligned since data_bytes = 8*count) */
        b.data_offset = b.data_pages_len - b.data_bytes;
    } else {
        /* Page & 64-byte start-aligned right after leading PROT_NONE page */
        b.data_offset = 0;
    }
    b.data = (double *)(data_region + b.data_offset);
    return b;
}

static redzone_buf_t alloc_redzone_doubles(size_t count, bool end_aligned) {
    return alloc_redzone_doubles_at(count, end_aligned, NULL);
}

static void protect_redzone_readonly(redzone_buf_t *b) {
    if (mprotect(b->map_base + b->page_size, b->data_pages_len, PROT_READ) != 0) {
        fprintf(stderr, "mprotect PROT_READ failed\n");
        exit(2);
    }
}

static bool check_redzone_sentinels(const redzone_buf_t *b) {
    const uint8_t *region = b->map_base + b->page_size;
    for (size_t i = 0; i < b->data_offset; i++) {
        if (region[i] != SENTINEL_BYTE) return false;
    }
    for (size_t i = b->data_offset + b->data_bytes; i < b->data_pages_len; i++) {
        if (region[i] != SENTINEL_BYTE) return false;
    }
    return true;
}

/* ---------- 4-Counter Non-Multiplexed Core PMU Group ---------- */

static long perf_event_open_wrap(struct perf_event_attr *hw_event, int group_fd) {
    return syscall(__NR_perf_event_open, hw_event, 0, -1, group_fd, 0);
}

typedef struct {
    int fd_leader;      /* cycles */
    int fd_insts;
    int fd_l1d_misses;
    int fd_branch_misses;
    int idx_insts;
    int idx_l1d_misses;
    int idx_branch_misses;
    int num_members;
    bool has_pmu;
} pmu_group_t;

static void pmu_group_init(pmu_group_t *g) {
    memset(g, 0, sizeof(*g));
    g->fd_leader = -1;
    g->fd_insts = -1;
    g->fd_l1d_misses = -1;
    g->fd_branch_misses = -1;
    g->idx_insts = -1;
    g->idx_l1d_misses = -1;
    g->idx_branch_misses = -1;

    struct perf_event_attr pe;
    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HARDWARE;
    pe.config = PERF_COUNT_HW_CPU_CYCLES;
    pe.disabled = 1;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    pe.read_format = PERF_FORMAT_GROUP | PERF_FORMAT_TOTAL_TIME_ENABLED | PERF_FORMAT_TOTAL_TIME_RUNNING;

    g->fd_leader = (int)perf_event_open_wrap(&pe, -1);
    if (g->fd_leader < 0) {
        g->has_pmu = false;
        return;
    }
    g->has_pmu = true;
    g->num_members = 1;

    /* Follower 1: instructions */
    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HARDWARE;
    pe.config = PERF_COUNT_HW_INSTRUCTIONS;
    pe.disabled = 0;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    g->fd_insts = (int)perf_event_open_wrap(&pe, g->fd_leader);
    if (g->fd_insts >= 0) {
        g->idx_insts = g->num_members++;
    }

    /* Follower 2: L1D read misses */
    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HW_CACHE;
    pe.config = (PERF_COUNT_HW_CACHE_L1D) |
                (PERF_COUNT_HW_CACHE_OP_READ << 8) |
                (PERF_COUNT_HW_CACHE_RESULT_MISS << 16);
    pe.disabled = 0;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    g->fd_l1d_misses = (int)perf_event_open_wrap(&pe, g->fd_leader);
    if (g->fd_l1d_misses >= 0) {
        g->idx_l1d_misses = g->num_members++;
    }

    /* Follower 3: branch misses */
    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HARDWARE;
    pe.config = PERF_COUNT_HW_BRANCH_MISSES;
    pe.disabled = 0;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    g->fd_branch_misses = (int)perf_event_open_wrap(&pe, g->fd_leader);
    if (g->fd_branch_misses >= 0) {
        g->idx_branch_misses = g->num_members++;
    }
}

typedef struct {
    uint64_t nr;
    uint64_t time_enabled;
    uint64_t time_running;
    uint64_t values[4];
} pmu_read_buf_t;

static void pmu_group_start(const pmu_group_t *g) {
    if (!g->has_pmu) return;
    ioctl(g->fd_leader, PERF_EVENT_IOC_RESET, PERF_IOC_FLAG_GROUP);
    ioctl(g->fd_leader, PERF_EVENT_IOC_ENABLE, PERF_IOC_FLAG_GROUP);
}

static bool pmu_group_stop_read(
    const pmu_group_t *g,
    int64_t *cycles_out,
    int64_t *insts_out,
    int64_t *l1d_misses_out,
    int64_t *branch_misses_out,
    bool *multiplexed_out
) {
    *cycles_out = -1;
    *insts_out = -1;
    *l1d_misses_out = -1;
    *branch_misses_out = -1;
    *multiplexed_out = false;
    if (!g->has_pmu) return false;

    ioctl(g->fd_leader, PERF_EVENT_IOC_DISABLE, PERF_IOC_FLAG_GROUP);
    pmu_read_buf_t buf;
    memset(&buf, 0, sizeof(buf));
    size_t want = (3 + (size_t)g->num_members) * sizeof(uint64_t);
    if (read(g->fd_leader, &buf, want) != (ssize_t)want) {
        return false;
    }
    *multiplexed_out = (buf.time_enabled != buf.time_running);
    *cycles_out = (int64_t)buf.values[0];
    if (g->idx_insts >= 0) *insts_out = (int64_t)buf.values[g->idx_insts];
    if (g->idx_l1d_misses >= 0) *l1d_misses_out = (int64_t)buf.values[g->idx_l1d_misses];
    if (g->idx_branch_misses >= 0) *branch_misses_out = (int64_t)buf.values[g->idx_branch_misses];
    return true;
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

static void warm_touch(const double *p, size_t count) {
    volatile double acc = 0.0;
    for (size_t i = 0; i < count; i += 8) {
        acc += p[i];
    }
    (void)acc;
}

/* ---------- Mode: probe-pmu (for tlc doctor) ---------- */

static int run_probe_pmu(void) {
    pmu_group_t pmu;
    pmu_group_init(&pmu);
    int64_t cyc = -1, insts = -1, l1m = -1, bm = -1;
    bool mux = false;
    if (pmu.has_pmu) {
        pmu_group_start(&pmu);
        volatile uint64_t acc = 0;
        for (int i = 0; i < 100000; i++) acc += (uint64_t)i * 3ULL;
        (void)acc;
        pmu_group_stop_read(&pmu, &cyc, &insts, &l1m, &bm, &mux);
    }
    char out[512];
    int len = snprintf(
        out, sizeof(out),
        "{\"has_pmu\": %s, \"num_members\": %d, \"multiplexed\": %s, "
        "\"cycles\": %lld, \"instructions\": %lld, \"l1d_misses\": %lld, \"branch_misses\": %lld}\n",
        pmu.has_pmu ? "true" : "false",
        pmu.num_members,
        mux ? "true" : "false",
        (long long)cyc, (long long)insts, (long long)l1m, (long long)bm
    );
    write_fd_all(1, out, (size_t)len);
    _exit(0);
}

/* ---------- Mode: fuzz (Out-of-Process Oracle + Dual Redzones + seccomp-bpf) ---------- */

typedef struct {
    gemm_case_spec_t spec;
    double alpha;
    double beta;
    redzone_buf_t C[2];
    redzone_buf_t A[2];
    redzone_buf_t B[2];
} prepared_gemm_case_t;

typedef struct {
    uint32_t status;            /* 0=ok, 1=abi_violation, 2=buffer_canary */
    uint32_t case_index;
    uint32_t placement;         /* 0=start_aligned, 1=end_aligned */
    int32_t ni;
    int32_t nj;
    int32_t nk;
    uint32_t clobber_mask;
    uint32_t sp_corrupted;
    uint32_t stack_canary_bad;
    uint32_t flags_or_fp_bad;
} fuzz_record_hdr_t;

static int run_gemm_fuzz(void *cand_fn, uint64_t seed, int num_random, bool enable_seccomp) {
    const int total_cases = GEMM_NUM_EDGE_CASES + num_random;
    prepared_gemm_case_t *cases = (prepared_gemm_case_t *)calloc((size_t)total_cases, sizeof(prepared_gemm_case_t));
    if (!cases) _exit(2);

    tlc_rng_t rng;
    tlc_rng_seed(&rng, seed);

    /* Phase A (before seccomp): allocate all dual-alignment PROT_NONE + PROT_READ buffers */
    for (int tc = 0; tc < total_cases; tc++) {
        gemm_case_spec_t c = gemm_next_case(tc, &rng);
        cases[tc].spec = c;
        size_t sz_c = (size_t)c.ni * (size_t)c.nj;
        size_t sz_a = (size_t)c.ni * (size_t)c.nk;
        size_t sz_b = (size_t)c.nk * (size_t)c.nj;

        cases[tc].C[0] = alloc_redzone_doubles(sz_c, false);
        cases[tc].A[0] = alloc_redzone_doubles(sz_a, false);
        cases[tc].B[0] = alloc_redzone_doubles(sz_b, false);

        cases[tc].C[1] = alloc_redzone_doubles(sz_c, true);
        cases[tc].A[1] = alloc_redzone_doubles(sz_a, true);
        cases[tc].B[1] = alloc_redzone_doubles(sz_b, true);

        gemm_fill_inputs(
            &c, &rng,
            &cases[tc].alpha, &cases[tc].beta,
            cases[tc].C[0].data, cases[tc].A[0].data, cases[tc].B[0].data
        );

        memcpy(cases[tc].C[1].data, cases[tc].C[0].data, sz_c * sizeof(double));
        memcpy(cases[tc].A[1].data, cases[tc].A[0].data, sz_a * sizeof(double));
        memcpy(cases[tc].B[1].data, cases[tc].B[0].data, sz_b * sizeof(double));

        /* Lock const inputs A & B as PROT_READ so illegal writes trap immediately */
        protect_redzone_readonly(&cases[tc].A[0]);
        protect_redzone_readonly(&cases[tc].B[0]);
        protect_redzone_readonly(&cases[tc].A[1]);
        protect_redzone_readonly(&cases[tc].B[1]);
    }

    /* Phase B: install post-dlopen seccomp-bpf sandbox before executing candidate code */
    if (enable_seccomp && install_seccomp_filter(-1) != 0) {
        const char *msg = "seccomp_install_failed\n";
        write_fd_all(2, msg, strlen(msg));
        _exit(2);
    }

    /* Phase C: execute all cases under both placements and stream binary outputs to stdout */
    uint32_t hdr_magic[2] = {0x544C4343U, (uint32_t)total_cases}; /* "TLCC" */
    write_fd_all(1, hdr_magic, sizeof(hdr_magic));

    for (int tc = 0; tc < total_cases; tc++) {
        gemm_case_spec_t c = cases[tc].spec;
        size_t sz_c = (size_t)c.ni * (size_t)c.nj;

        for (int p = 0; p < 2; p++) {
            abi_call_args_t args;
            memset(&args, 0, sizeof(args));
            args.fn = cand_fn;
            args.gpr[0] = (uint64_t)(int64_t)c.ni;
            args.gpr[1] = (uint64_t)(int64_t)c.nj;
            args.gpr[2] = (uint64_t)(int64_t)c.nk;
            args.gpr[3] = (uint64_t)(uintptr_t)cases[tc].C[p].data;
            args.gpr[4] = (uint64_t)(uintptr_t)cases[tc].A[p].data;
            args.gpr[5] = (uint64_t)(uintptr_t)cases[tc].B[p].data;
            args.fpr[0] = cases[tc].alpha;
            args.fpr[1] = cases[tc].beta;

            abi_check_result_t abi_res = {0, 0, 0, 0};
            abi_invoke_checked(&args, &abi_res);

            fuzz_record_hdr_t rec;
            memset(&rec, 0, sizeof(rec));
            rec.case_index = (uint32_t)tc;
            rec.placement = (uint32_t)p;
            rec.ni = c.ni;
            rec.nj = c.nj;
            rec.nk = c.nk;
            rec.clobber_mask = abi_res.clobber_mask;
            rec.sp_corrupted = abi_res.sp_corrupted;
            rec.stack_canary_bad = abi_res.stack_canary_bad;
            rec.flags_or_fp_bad = abi_res.flags_or_fp_bad;

            if (abi_res.clobber_mask || abi_res.sp_corrupted ||
                abi_res.stack_canary_bad || abi_res.flags_or_fp_bad) {
                rec.status = 1; /* abi_violation */
                write_fd_all(1, &rec, sizeof(rec));
                _exit(1);
            }
            if (!check_redzone_sentinels(&cases[tc].C[p])) {
                rec.status = 2; /* buffer_canary */
                write_fd_all(1, &rec, sizeof(rec));
                _exit(1);
            }

            rec.status = 0;
            write_fd_all(1, &rec, sizeof(rec));
            write_fd_all(1, cases[tc].C[p].data, sz_c * sizeof(double));
        }
    }

    _exit(0);
}

/* ---------- Mode: bench (Clean ROI, Out-of-ROI Restore, Non-Multiplexed 4-PMC) ---------- */

typedef void (*gemm_fn_t)(
    int, int, int, double, double,
    double * restrict, const double * restrict, const double * restrict
);

static int run_gemm_bench(
    void *cand_fn,
    int ni, int nj, int nk,
    int warmup,
    int trials,
    int core_id,
    bool cold_cache,
    bool roi_markers,
    bool enable_seccomp,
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

#if defined(__riscv)
    redzone_buf_t C_buf = alloc_redzone_doubles_at(sz_c, false, (void *)0x2000000000ULL);
    redzone_buf_t C_golden = alloc_redzone_doubles_at(sz_c, false, (void *)0x2010000000ULL);
    redzone_buf_t A_buf = alloc_redzone_doubles_at(sz_a, false, (void *)0x2020000000ULL);
    redzone_buf_t B_buf = alloc_redzone_doubles_at(sz_b, false, (void *)0x2030000000ULL);
#else
    redzone_buf_t C_buf = alloc_redzone_doubles(sz_c, false);
    redzone_buf_t C_golden = alloc_redzone_doubles(sz_c, false);
    redzone_buf_t A_buf = alloc_redzone_doubles(sz_a, false);
    redzone_buf_t B_buf = alloc_redzone_doubles(sz_b, false);
#endif

    tlc_rng_t rng;
    tlc_rng_seed(&rng, seed);
    double alpha = 1.5;
    double beta = 1.2;
    for (size_t i = 0; i < sz_c; i++) C_golden.data[i] = tlc_rng_double(&rng, -1.0, 1.0);
    for (size_t i = 0; i < sz_a; i++) A_buf.data[i] = tlc_rng_double(&rng, -1.0, 1.0);
    for (size_t i = 0; i < sz_b; i++) B_buf.data[i] = tlc_rng_double(&rng, -1.0, 1.0);

    /* Golden snapshot and read-only inputs are PROT_READ */
    protect_redzone_readonly(&C_golden);
    protect_redzone_readonly(&A_buf);
    protect_redzone_readonly(&B_buf);

    size_t flush_bytes = 64 * 1024 * 1024;
    uint8_t *scratch = NULL;
    if (cold_cache) {
        scratch = (uint8_t *)malloc(flush_bytes);
        if (scratch) memset(scratch, 0x55, flush_bytes);
    }

    uint64_t *cycles_arr = (uint64_t *)malloc((size_t)trials * sizeof(uint64_t));
    uint64_t *ns_arr = (uint64_t *)malloc((size_t)trials * sizeof(uint64_t));
    if (!cycles_arr || !ns_arr) _exit(2);

    pmu_group_t pmu;
    pmu_group_init(&pmu);

    /* Install seccomp-bpf BEFORE calling candidate code */
    if (enable_seccomp && install_seccomp_filter(pmu.fd_leader) != 0) {
        const char *msg = "seccomp_install_failed\n";
        write_fd_all(2, msg, strlen(msg));
        _exit(2);
    }

    gemm_fn_t fn = (gemm_fn_t)cand_fn;

    /* Untimed warmup iterations (with out-of-ROI golden restoration) */
    for (int w = 0; w < warmup; w++) {
        memcpy(C_buf.data, C_golden.data, sz_c * sizeof(double));
        if (cold_cache && scratch) flush_llc(scratch, flush_bytes);
#if defined(__riscv)
        if (roi_markers) __tlc_warmup_enter();
#endif
        fn(ni, nj, nk, alpha, beta, C_buf.data, A_buf.data, B_buf.data);
#if defined(__riscv)
        if (roi_markers) __tlc_warmup_exit();
#endif
    }

    int64_t last_insts = -1, last_l1d_misses = -1, last_branch_misses = -1;
    bool any_multiplexed = false;

    for (int t = 0; t < trials; t++) {
        /* Strictly outside ROI: restore C from PROT_READ golden snapshot & set cache state */
        memcpy(C_buf.data, C_golden.data, sz_c * sizeof(double));
        if (cold_cache && scratch) {
            flush_llc(scratch, flush_bytes);
        } else {
            warm_touch(C_buf.data, sz_c);
            warm_touch(A_buf.data, sz_a);
            warm_touch(B_buf.data, sz_b);
        }

        pmu_group_start(&pmu);
        uint64_t t0_ns = read_ns();
        uint64_t t0_tsc = read_tsc();
#if defined(__riscv)
        if (roi_markers) __tlc_roi_enter();
#else
        (void)roi_markers;
#endif

        fn(ni, nj, nk, alpha, beta, C_buf.data, A_buf.data, B_buf.data);

#if defined(__riscv)
        if (roi_markers) __tlc_roi_exit();
#endif
        uint64_t t1_tsc = read_tsc();
        uint64_t t1_ns = read_ns();

        int64_t pmu_cyc = -1;
        bool mux = false;
        pmu_group_stop_read(&pmu, &pmu_cyc, &last_insts, &last_l1d_misses, &last_branch_misses, &mux);
        if (mux) any_multiplexed = true;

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

    const char *timer_source = pmu.has_pmu ? "perf_event_open" :
#if defined(__x86_64__)
        "rdtscp_fallback";
#else
        "clock_monotonic_raw";
#endif

    double ipc = (last_insts > 0 && med_cyc > 0) ? ((double)last_insts / (double)med_cyc) : -1.0;

    char out[1024];
    int len = snprintf(
        out, sizeof(out),
        "{\"ok\": true, \"dims\": [%d, %d, %d], \"trials\": %d, "
        "\"timer_source\": \"%s\", \"pmu_multiplexed\": %s, "
        "\"cycles_median\": %llu, \"cycles_p10\": %llu, \"cycles_min\": %llu, "
        "\"cycles_max\": %llu, \"cycles_iqr\": %llu, "
        "\"time_ns_median\": %llu, "
        "\"instructions\": %lld, \"ipc\": %.4f, "
        "\"l1d_misses\": %lld, \"branch_misses\": %lld}\n",
        ni, nj, nk, trials,
        timer_source, any_multiplexed ? "true" : "false",
        (unsigned long long)med_cyc,
        (unsigned long long)p10_cyc,
        (unsigned long long)cycles_arr[0],
        (unsigned long long)cycles_arr[trials - 1],
        (unsigned long long)(q3_cyc - q1_cyc),
        (unsigned long long)med_ns,
        (long long)last_insts,
        ipc,
        (long long)last_l1d_misses,
        (long long)last_branch_misses
    );
    write_fd_all(1, out, (size_t)len);
    _exit(0);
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
    int trials = 31;
    int core_id = -1;
    bool cold_cache = false;
    bool roi_markers = false;
    bool enable_seccomp = true;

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
        } else if (strcmp(argv[i], "--no-seccomp") == 0) {
            enable_seccomp = false;
        } else {
            fprintf(stderr, "Unknown argument: %s\n", argv[i]);
            return 2;
        }
    }

    if (strcmp(mode, "probe-pmu") == 0) {
        return run_probe_pmu();
    }

    if (!so_path) {
        fprintf(stderr, "Missing required --so <path>\n");
        return 2;
    }

    if (strcmp(kernel, "gemm") != 0) {
        fprintf(stderr, "Unknown kernel: %s\n", kernel);
        return 2;
    }

    void *handle = dlopen(so_path, RTLD_NOW | RTLD_LOCAL);
    if (!handle) {
        fprintf(stderr, "dlopen_failed: %s\n", dlerror());
        return 3;
    }

    dlerror();
    void *fn = dlsym(handle, symbol);
    const char *dlsym_err = dlerror();
    if (!fn || dlsym_err) {
        fprintf(stderr, "dlsym_failed (%s): %s\n", symbol, dlsym_err ? dlsym_err : "null");
        dlclose(handle);
        return 3;
    }

    if (strcmp(mode, "fuzz") == 0) {
        return run_gemm_fuzz(fn, seed, num_random, enable_seccomp);
    }
    if (strcmp(mode, "bench") == 0) {
        return run_gemm_bench(
            fn, ni, nj, nk, warmup, trials, core_id,
            cold_cache, roi_markers, enable_seccomp, seed
        );
    }

    fprintf(stderr, "Unknown mode: %s\n", mode);
    return 2;
}
