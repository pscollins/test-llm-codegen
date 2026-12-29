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
#include "all_kernels.h"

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

    struct sock_filter filter[32];
    int n = 0;

    filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, arch));
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_X86_64, 1, 0);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);

    filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr));

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_exit_group, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_exit, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_rt_sigreturn, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_clock_gettime, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_write, 0, 5);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0]));
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, 1, 1, 0);
    filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, 2, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);

    if (allowed_pmu_fd >= 0) {
        filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_ioctl, 1, 0);
        filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_read, 0, 4);
        filter[n++] = (struct sock_filter)BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0]));
        filter[n++] = (struct sock_filter)BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (uint32_t)allowed_pmu_fd, 0, 1);
        filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);
        filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS);
    }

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
    size_t data_offset;
    size_t data_bytes;
    void *data;
} redzone_buf_t;

static redzone_buf_t alloc_redzone_bytes_at(size_t data_bytes, size_t elem_align, bool end_aligned, void *addr_hint) {
    redzone_buf_t b;
    long ps = sysconf(_SC_PAGESIZE);
    b.page_size = (ps > 0) ? (size_t)ps : 4096;
    b.data_bytes = data_bytes;
    b.data_pages_len = ((data_bytes + b.page_size - 1) / b.page_size) * b.page_size;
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
        size_t a = (elem_align > 0) ? elem_align : 1;
        size_t off = b.data_pages_len - b.data_bytes;
        /* Ensure element alignment while staying as close as possible to trailing PROT_NONE page */
        b.data_offset = (off / a) * a;
    } else {
        b.data_offset = 0;
    }
    b.data = (void *)(data_region + b.data_offset);
    return b;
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
    int fd_leader;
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
    g->fd_leader = g->fd_insts = g->fd_l1d_misses = g->fd_branch_misses = -1;
    g->idx_insts = g->idx_l1d_misses = g->idx_branch_misses = -1;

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
    if (g->fd_leader < 0) return;
    g->has_pmu = true;
    g->num_members = 1;

    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HARDWARE;
    pe.config = PERF_COUNT_HW_INSTRUCTIONS;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    g->fd_insts = (int)perf_event_open_wrap(&pe, g->fd_leader);
    if (g->fd_insts >= 0) g->idx_insts = g->num_members++;

    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HW_CACHE;
    pe.config = (PERF_COUNT_HW_CACHE_L1D) |
                (PERF_COUNT_HW_CACHE_OP_READ << 8) |
                (PERF_COUNT_HW_CACHE_RESULT_MISS << 16);
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    g->fd_l1d_misses = (int)perf_event_open_wrap(&pe, g->fd_leader);
    if (g->fd_l1d_misses >= 0) g->idx_l1d_misses = g->num_members++;

    memset(&pe, 0, sizeof(pe));
    pe.size = sizeof(pe);
    pe.type = PERF_TYPE_HARDWARE;
    pe.config = PERF_COUNT_HW_BRANCH_MISSES;
    pe.exclude_kernel = 1;
    pe.exclude_hv = 1;
    g->fd_branch_misses = (int)perf_event_open_wrap(&pe, g->fd_leader);
    if (g->fd_branch_misses >= 0) g->idx_branch_misses = g->num_members++;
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
    *cycles_out = *insts_out = *l1d_misses_out = *branch_misses_out = -1;
    *multiplexed_out = false;
    if (!g->has_pmu) return false;
    ioctl(g->fd_leader, PERF_EVENT_IOC_DISABLE, PERF_IOC_FLAG_GROUP);
    pmu_read_buf_t buf;
    memset(&buf, 0, sizeof(buf));
    size_t want = (3 + (size_t)g->num_members) * sizeof(uint64_t);
    if (read(g->fd_leader, &buf, want) != (ssize_t)want) return false;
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

static void warm_touch_bytes(const uint8_t *p, size_t bytes) {
    volatile uint8_t acc = 0;
    for (size_t i = 0; i < bytes; i += 64) acc ^= p[i];
    (void)acc;
}

static int parse_custom_dims(const char *s, kernel_dims_t *out, int max_cases) {
    int count = 0;
    const char *p = s;
    while (p && *p && count < max_cases) {
        int d0 = 1, d1 = 1, d2 = 1;
        int matched = sscanf(p, "%d,%d,%d", &d0, &d1, &d2);
        if (matched >= 1) {
            out[count].d0 = d0;
            out[count].d1 = (matched >= 2) ? d1 : 1;
            out[count].d2 = (matched >= 3) ? d2 : 1;
            out[count].pattern = 0;
            count++;
        }
        p = strchr(p, ';');
        if (p) p++;
    }
    return count;
}

/* ---------- Mode: probe-pmu ---------- */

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
        pmu.has_pmu ? "true" : "false", pmu.num_members, mux ? "true" : "false",
        (long long)cyc, (long long)insts, (long long)l1m, (long long)bm
    );
    write_fd_all(1, out, (size_t)len);
    _exit(0);
}

/* ---------- Mode: fuzz (All 14 Kernels, Dual Redzones + PROT_READ + seccomp-bpf) ---------- */

typedef struct {
    kernel_dims_t kd;
    kernel_layout_t layout;
    double alpha, beta;
    uint32_t u32_arg;
    redzone_buf_t bufs[2][MAX_KBUFS];
} prepared_case_t;

typedef struct {
    uint32_t status;            /* 0=ok, 1=abi_violation, 2=buffer_canary */
    uint32_t case_index;
    uint32_t placement;         /* 0=start_aligned, 1=end_aligned */
    int32_t d0;
    int32_t d1;
    int32_t d2;
    uint32_t out_dtype;
    uint32_t total_out_bytes;
    uint32_t clobber_mask;
    uint32_t sp_corrupted;
    uint32_t stack_canary_bad;
    uint32_t flags_or_fp_bad;
} fuzz_record_hdr_t;

static int run_kernel_fuzz(
    kernel_id_t kid,
    void *cand_fn,
    uint64_t seed,
    int num_random,
    const char *custom_dims_str,
    bool enable_seccomp
) {
    kernel_dims_t custom_cases[64];
    int total_cases = custom_dims_str
        ? parse_custom_dims(custom_dims_str, custom_cases, 64)
        : (kernel_num_edge_cases(kid) + num_random);

    prepared_case_t *cases = (prepared_case_t *)calloc((size_t)total_cases, sizeof(prepared_case_t));
    if (!cases) _exit(2);

    tlc_rng_t rng;
    tlc_rng_seed(&rng, seed);

    for (int tc = 0; tc < total_cases; tc++) {
        kernel_dims_t kd = custom_dims_str ? custom_cases[tc] : kernel_next_case(kid, tc, &rng);
        cases[tc].kd = kd;
        kernel_describe_layout(kid, kd.d0, kd.d1, kd.d2, &cases[tc].layout);
        kernel_layout_t *L = &cases[tc].layout;

        void *ptrs0[MAX_KBUFS] = {0};
        for (int b = 0; b < L->num_bufs; b++) {
            cases[tc].bufs[0][b] = alloc_redzone_bytes_at(L->bytes[b], L->align[b], false, NULL);
            cases[tc].bufs[1][b] = alloc_redzone_bytes_at(L->bytes[b], L->align[b], true, NULL);
            ptrs0[b] = cases[tc].bufs[0][b].data;
        }

        kernel_fill_inputs(kid, &kd, &rng, ptrs0, &cases[tc].alpha, &cases[tc].beta, &cases[tc].u32_arg);

        for (int b = 0; b < L->num_bufs; b++) {
            if (L->bytes[b] > 0) {
                memcpy(cases[tc].bufs[1][b].data, cases[tc].bufs[0][b].data, L->bytes[b]);
            }
            if (L->is_readonly[b]) {
                protect_redzone_readonly(&cases[tc].bufs[0][b]);
                protect_redzone_readonly(&cases[tc].bufs[1][b]);
            }
        }
    }

    if (enable_seccomp && install_seccomp_filter(-1) != 0) {
        const char *msg = "seccomp_install_failed\n";
        write_fd_all(2, msg, strlen(msg));
        _exit(2);
    }

    uint32_t hdr_magic[2] = {0x544C4344U, (uint32_t)total_cases}; /* "TLCD" v2 multi-kernel cand stream */
    write_fd_all(1, hdr_magic, sizeof(hdr_magic));

    for (int tc = 0; tc < total_cases; tc++) {
        kernel_dims_t kd = cases[tc].kd;
        kernel_layout_t *L = &cases[tc].layout;

        for (int p = 0; p < 2; p++) {
            void *ptrs[MAX_KBUFS] = {0};
            for (int b = 0; b < L->num_bufs; b++) ptrs[b] = cases[tc].bufs[p][b].data;

            abi_call_args_t args;
            kernel_pack_abi_args(kid, cand_fn, kd.d0, kd.d1, kd.d2,
                                 cases[tc].alpha, cases[tc].beta, cases[tc].u32_arg, ptrs, &args);

            abi_check_result_t abi_res = {0, 0, 0, 0};
            abi_invoke_checked(&args, &abi_res);

            fuzz_record_hdr_t rec;
            memset(&rec, 0, sizeof(rec));
            rec.case_index = (uint32_t)tc;
            rec.placement = (uint32_t)p;
            rec.d0 = kd.d0;
            rec.d1 = kd.d1;
            rec.d2 = kd.d2;
            rec.out_dtype = (uint32_t)L->out_dtype;
            rec.total_out_bytes = (uint32_t)L->total_out_bytes;
            rec.clobber_mask = abi_res.clobber_mask;
            rec.sp_corrupted = abi_res.sp_corrupted;
            rec.stack_canary_bad = abi_res.stack_canary_bad;
            rec.flags_or_fp_bad = abi_res.flags_or_fp_bad;

            if (abi_res.clobber_mask || abi_res.sp_corrupted ||
                abi_res.stack_canary_bad || abi_res.flags_or_fp_bad) {
                rec.status = 1;
                write_fd_all(1, &rec, sizeof(rec));
                _exit(1);
            }

            for (int b = 0; b < L->num_bufs; b++) {
                if (!L->is_readonly[b] && !check_redzone_sentinels(&cases[tc].bufs[p][b])) {
                    rec.status = 2;
                    write_fd_all(1, &rec, sizeof(rec));
                    _exit(1);
                }
            }

            rec.status = 0;
            write_fd_all(1, &rec, sizeof(rec));
            for (int b = 0; b < L->num_bufs; b++) {
                if (L->is_output[b]) {
                    write_fd_all(1, cases[tc].bufs[p][b].data, L->bytes[b]);
                }
            }
        }
    }

    _exit(0);
}

/* ---------- Mode: bench (All 14 Kernels, Clean ROI, Out-of-ROI Restore, 4-PMC) ---------- */

static int run_kernel_bench(
    kernel_id_t kid,
    void *cand_fn,
    int d0, int d1, int d2,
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

    kernel_layout_t L;
    kernel_describe_layout(kid, d0, d1, d2, &L);

    redzone_buf_t work[MAX_KBUFS];
    redzone_buf_t golden[MAX_KBUFS];
    void *work_ptrs[MAX_KBUFS] = {0};

    for (int b = 0; b < L.num_bufs; b++) {
#if defined(__riscv)
        void *hint_w = (void *)(0x2000000000ULL + (uint64_t)b * 0x10000000ULL);
        void *hint_g = (void *)(0x2100000000ULL + (uint64_t)b * 0x10000000ULL);
#else
        void *hint_w = NULL;
        void *hint_g = NULL;
#endif
        work[b] = alloc_redzone_bytes_at(L.bytes[b], L.align[b], false, hint_w);
        golden[b] = alloc_redzone_bytes_at(L.bytes[b], L.align[b], false, hint_g);
        work_ptrs[b] = work[b].data;
    }

    tlc_rng_t rng;
    tlc_rng_seed(&rng, seed);
    kernel_dims_t kd = {d0, d1, d2, 0};
    double alpha = 1.5, beta = 1.2;
    uint32_t u32_arg = 0;
    kernel_fill_inputs(kid, &kd, &rng, work_ptrs, &alpha, &beta, &u32_arg);

    for (int b = 0; b < L.num_bufs; b++) {
        if (L.bytes[b] > 0) memcpy(golden[b].data, work[b].data, L.bytes[b]);
        protect_redzone_readonly(&golden[b]);
        if (L.is_readonly[b]) protect_redzone_readonly(&work[b]);
    }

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

    if (enable_seccomp && install_seccomp_filter(pmu.fd_leader) != 0) {
        const char *msg = "seccomp_install_failed\n";
        write_fd_all(2, msg, strlen(msg));
        _exit(2);
    }

    for (int w = 0; w < warmup; w++) {
        for (int b = 0; b < L.num_bufs; b++) {
            if (!L.is_readonly[b] && L.bytes[b] > 0) memcpy(work[b].data, golden[b].data, L.bytes[b]);
        }
        if (cold_cache && scratch) flush_llc(scratch, flush_bytes);
#if defined(__riscv)
        if (roi_markers) __tlc_warmup_enter();
#endif
        kernel_invoke_direct(kid, cand_fn, d0, d1, d2, alpha, beta, u32_arg, work_ptrs);
#if defined(__riscv)
        if (roi_markers) __tlc_warmup_exit();
#endif
    }

    int64_t last_insts = -1, last_l1d_misses = -1, last_branch_misses = -1;
    bool any_multiplexed = false;

    for (int t = 0; t < trials; t++) {
        for (int b = 0; b < L.num_bufs; b++) {
            if (!L.is_readonly[b] && L.bytes[b] > 0) memcpy(work[b].data, golden[b].data, L.bytes[b]);
        }
        if (cold_cache && scratch) {
            flush_llc(scratch, flush_bytes);
        } else {
            for (int b = 0; b < L.num_bufs; b++) {
                warm_touch_bytes((const uint8_t *)work[b].data, L.bytes[b]);
            }
        }

        pmu_group_start(&pmu);
        uint64_t t0_ns = read_ns();
        uint64_t t0_tsc = read_tsc();
#if defined(__riscv)
        if (roi_markers) __tlc_roi_enter();
#else
        (void)roi_markers;
#endif

        kernel_invoke_direct(kid, cand_fn, d0, d1, d2, alpha, beta, u32_arg, work_ptrs);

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
        d0, d1, d2, trials,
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
    const char *custom_dims_str = NULL;
    uint64_t seed = 42;
    int num_random = 30;
    int d0 = 128, d1 = 128, d2 = 128;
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
        } else if (strcmp(argv[i], "--custom-dims") == 0 && i + 1 < argc) {
            custom_dims_str = argv[++i];
        } else if ((strcmp(argv[i], "--dim0") == 0 || strcmp(argv[i], "--ni") == 0) && i + 1 < argc) {
            d0 = atoi(argv[++i]);
        } else if ((strcmp(argv[i], "--dim1") == 0 || strcmp(argv[i], "--nj") == 0) && i + 1 < argc) {
            d1 = atoi(argv[++i]);
        } else if ((strcmp(argv[i], "--dim2") == 0 || strcmp(argv[i], "--nk") == 0) && i + 1 < argc) {
            d2 = atoi(argv[++i]);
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

    int kid_i = kernel_id_from_name(kernel);
    if (kid_i < 0) {
        fprintf(stderr, "Unknown kernel: %s\n", kernel);
        return 2;
    }
    kernel_id_t kid = (kernel_id_t)kid_i;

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
        return run_kernel_fuzz(kid, fn, seed, num_random, custom_dims_str, enable_seccomp);
    }
    if (strcmp(mode, "bench") == 0) {
        return run_kernel_bench(
            kid, fn, d0, d1, d2, warmup, trials, core_id,
            cold_cache, roi_markers, enable_seccomp, seed
        );
    }

    fprintf(stderr, "Unknown mode: %s\n", mode);
    return 2;
}
