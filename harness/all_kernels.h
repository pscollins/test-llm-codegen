#ifndef TLC_ALL_KERNELS_H
#define TLC_ALL_KERNELS_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

#include "abi_trampoline.h"
#include "gemm_cases.h"

#define MAX_KBUFS 6

typedef enum {
    DTYPE_F64 = 0,
    DTYPE_I32 = 1,
    DTYPE_U32 = 2,
    DTYPE_U8  = 3
} tlc_dtype_t;

typedef enum {
    K_GEMM = 0,
    K_2MM,
    K_TRMM,
    K_CHOLESKY,
    K_ATAX,
    K_BICG,
    K_MVT,
    K_JACOBI_2D,
    K_SEIDEL_2D,
    K_FDTD_2D,
    K_CHACHA20,
    K_CRC32,
    K_FLOYD_WARSHALL,
    K_BINARY_SEARCH,
    K_COUNT
} kernel_id_t;

static inline int kernel_id_from_name(const char *name) {
    if (strcmp(name, "gemm") == 0) return K_GEMM;
    if (strcmp(name, "2mm") == 0) return K_2MM;
    if (strcmp(name, "trmm") == 0) return K_TRMM;
    if (strcmp(name, "cholesky") == 0) return K_CHOLESKY;
    if (strcmp(name, "atax") == 0) return K_ATAX;
    if (strcmp(name, "bicg") == 0) return K_BICG;
    if (strcmp(name, "mvt") == 0) return K_MVT;
    if (strcmp(name, "jacobi-2d") == 0) return K_JACOBI_2D;
    if (strcmp(name, "seidel-2d") == 0) return K_SEIDEL_2D;
    if (strcmp(name, "fdtd-2d") == 0) return K_FDTD_2D;
    if (strcmp(name, "chacha20_stream") == 0) return K_CHACHA20;
    if (strcmp(name, "crc32_buf") == 0) return K_CRC32;
    if (strcmp(name, "floyd_warshall") == 0) return K_FLOYD_WARSHALL;
    if (strcmp(name, "binary_search_batch") == 0) return K_BINARY_SEARCH;
    return -1;
}

typedef struct {
    int num_bufs;
    size_t bytes[MAX_KBUFS];
    size_t align[MAX_KBUFS];
    bool is_readonly[MAX_KBUFS];
    bool is_output[MAX_KBUFS];
    tlc_dtype_t out_dtype;
    size_t total_out_bytes;
} kernel_layout_t;

typedef struct {
    int d0, d1, d2;
    int pattern;
} kernel_dims_t;

static inline void kernel_describe_layout(kernel_id_t kid, int d0, int d1, int d2, kernel_layout_t *L) {
    memset(L, 0, sizeof(*L));
    for (int i = 0; i < MAX_KBUFS; i++) L->align[i] = 8;

    switch (kid) {
        case K_GEMM:
            /* C(ni*nj), A(ni*nk), B(nk*nj) */
            L->num_bufs = 3;
            L->bytes[0] = (size_t)d0 * (size_t)d1 * sizeof(double); L->is_readonly[0] = false; L->is_output[0] = true;
            L->bytes[1] = (size_t)d0 * (size_t)d2 * sizeof(double); L->is_readonly[1] = true;
            L->bytes[2] = (size_t)d2 * (size_t)d1 * sizeof(double); L->is_readonly[2] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_2MM:
            /* tmp(n*n), D(n*n), A(n*n), B(n*n), C(n*n) */
            L->num_bufs = 5;
            for (int i = 0; i < 5; i++) L->bytes[i] = (size_t)d0 * (size_t)d0 * sizeof(double);
            L->is_readonly[0] = false; L->is_output[0] = true;
            L->is_readonly[1] = false; L->is_output[1] = true;
            L->is_readonly[2] = true; L->is_readonly[3] = true; L->is_readonly[4] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_TRMM:
            /* A(m*m), B(m*n) */
            L->num_bufs = 2;
            L->bytes[0] = (size_t)d0 * (size_t)d0 * sizeof(double); L->is_readonly[0] = true;
            L->bytes[1] = (size_t)d0 * (size_t)d1 * sizeof(double); L->is_readonly[1] = false; L->is_output[1] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_CHOLESKY:
            /* A(n*n) in-place */
            L->num_bufs = 1;
            L->bytes[0] = (size_t)d0 * (size_t)d0 * sizeof(double); L->is_readonly[0] = false; L->is_output[0] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_ATAX:
            /* A(m*n), x(n), y(n), tmp(m) */
            L->num_bufs = 4;
            L->bytes[0] = (size_t)d0 * (size_t)d1 * sizeof(double); L->is_readonly[0] = true;
            L->bytes[1] = (size_t)d1 * sizeof(double);              L->is_readonly[1] = true;
            L->bytes[2] = (size_t)d1 * sizeof(double);              L->is_readonly[2] = false; L->is_output[2] = true;
            L->bytes[3] = (size_t)d0 * sizeof(double);              L->is_readonly[3] = false; L->is_output[3] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_BICG:
            /* A(n*n), p(n), r(n), s(n), q(n) */
            L->num_bufs = 5;
            L->bytes[0] = (size_t)d0 * (size_t)d0 * sizeof(double); L->is_readonly[0] = true;
            L->bytes[1] = (size_t)d0 * sizeof(double);              L->is_readonly[1] = true;
            L->bytes[2] = (size_t)d0 * sizeof(double);              L->is_readonly[2] = true;
            L->bytes[3] = (size_t)d0 * sizeof(double);              L->is_readonly[3] = false; L->is_output[3] = true;
            L->bytes[4] = (size_t)d0 * sizeof(double);              L->is_readonly[4] = false; L->is_output[4] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_MVT:
            /* x1(n), x2(n), y1(n), y2(n), A(n*n) */
            L->num_bufs = 5;
            L->bytes[0] = (size_t)d0 * sizeof(double);              L->is_readonly[0] = false; L->is_output[0] = true;
            L->bytes[1] = (size_t)d0 * sizeof(double);              L->is_readonly[1] = false; L->is_output[1] = true;
            L->bytes[2] = (size_t)d0 * sizeof(double);              L->is_readonly[2] = true;
            L->bytes[3] = (size_t)d0 * sizeof(double);              L->is_readonly[3] = true;
            L->bytes[4] = (size_t)d0 * (size_t)d0 * sizeof(double); L->is_readonly[4] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_JACOBI_2D:
            /* A(n*n), B(n*n), d0=tsteps, d1=n */
            L->num_bufs = 2;
            L->bytes[0] = (size_t)d1 * (size_t)d1 * sizeof(double); L->is_readonly[0] = false; L->is_output[0] = true;
            L->bytes[1] = (size_t)d1 * (size_t)d1 * sizeof(double); L->is_readonly[1] = false; L->is_output[1] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_SEIDEL_2D:
            /* A(n*n), d0=tsteps, d1=n */
            L->num_bufs = 1;
            L->bytes[0] = (size_t)d1 * (size_t)d1 * sizeof(double); L->is_readonly[0] = false; L->is_output[0] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_FDTD_2D:
            /* ex(n*n), ey(n*n), hz(n*n), fict(tsteps), d0=tsteps, d1=n */
            L->num_bufs = 4;
            L->bytes[0] = (size_t)d1 * (size_t)d1 * sizeof(double); L->is_readonly[0] = false; L->is_output[0] = true;
            L->bytes[1] = (size_t)d1 * (size_t)d1 * sizeof(double); L->is_readonly[1] = false; L->is_output[1] = true;
            L->bytes[2] = (size_t)d1 * (size_t)d1 * sizeof(double); L->is_readonly[2] = false; L->is_output[2] = true;
            L->bytes[3] = (size_t)d0 * sizeof(double);              L->is_readonly[3] = true;
            L->out_dtype = DTYPE_F64;
            break;

        case K_CHACHA20:
            /* key(8*u32), nonce(3*u32), in(len*u8), out(len*u8) */
            L->num_bufs = 4;
            L->bytes[0] = 8 * sizeof(uint32_t); L->align[0] = 4; L->is_readonly[0] = true;
            L->bytes[1] = 3 * sizeof(uint32_t); L->align[1] = 4; L->is_readonly[1] = true;
            L->bytes[2] = (size_t)d0;           L->align[2] = 1; L->is_readonly[2] = true;
            L->bytes[3] = (size_t)d0;           L->align[3] = 1; L->is_readonly[3] = false; L->is_output[3] = true;
            L->out_dtype = DTYPE_U8;
            break;

        case K_CRC32:
            /* buf(len*u8), out_crc(1*u32) */
            L->num_bufs = 2;
            L->bytes[0] = (size_t)d0;         L->align[0] = 1; L->is_readonly[0] = true;
            L->bytes[1] = sizeof(uint32_t);   L->align[1] = 4; L->is_readonly[1] = false; L->is_output[1] = true;
            L->out_dtype = DTYPE_U32;
            break;

        case K_FLOYD_WARSHALL:
            /* path(n*n*i32) in-place */
            L->num_bufs = 1;
            L->bytes[0] = (size_t)d0 * (size_t)d0 * sizeof(int32_t); L->align[0] = 4;
            L->is_readonly[0] = false; L->is_output[0] = true;
            L->out_dtype = DTYPE_I32;
            break;

        case K_BINARY_SEARCH:
            /* arr(n_arr*i64), queries(n_queries*i64), out(n_queries*i32) */
            L->num_bufs = 3;
            L->bytes[0] = (size_t)d0 * sizeof(int64_t); L->align[0] = 8; L->is_readonly[0] = true;
            L->bytes[1] = (size_t)d1 * sizeof(int64_t); L->align[1] = 8; L->is_readonly[1] = true;
            L->bytes[2] = (size_t)d1 * sizeof(int32_t); L->align[2] = 4; L->is_readonly[2] = false; L->is_output[2] = true;
            L->out_dtype = DTYPE_I32;
            break;

        default:
            break;
    }

    size_t tot = 0;
    for (int i = 0; i < L->num_bufs; i++) {
        if (L->is_output[i]) tot += L->bytes[i];
    }
    L->total_out_bytes = tot;
}

static inline int kernel_num_edge_cases(kernel_id_t kid) {
    if (kid == K_GEMM) return GEMM_NUM_EDGE_CASES;
    return 8;
}

static inline kernel_dims_t kernel_next_case(kernel_id_t kid, int tc, tlc_rng_t *rng) {
    kernel_dims_t k = {1, 1, 1, 0};
    if (kid == K_GEMM) {
        gemm_case_spec_t g = gemm_next_case(tc, rng);
        k.d0 = g.ni; k.d1 = g.nj; k.d2 = g.nk; k.pattern = g.pattern;
        return k;
    }

    static const int E1[8] = {1, 2, 3, 7, 8, 15, 16, 17};
    static const int E_STENCIL[8] = {3, 4, 5, 7, 8, 15, 16, 17};
    static const int E_BYTES[8] = {1, 3, 7, 15, 63, 64, 65, 129};

    if (tc < 8) {
        switch (kid) {
            case K_2MM:
            case K_CHOLESKY:
            case K_BICG:
            case K_MVT:
            case K_FLOYD_WARSHALL:
                k.d0 = E1[tc]; break;
            case K_TRMM:
            case K_ATAX:
                k.d0 = E1[tc]; k.d1 = E1[(tc + 3) % 8]; break;
            case K_JACOBI_2D:
            case K_SEIDEL_2D:
            case K_FDTD_2D:
                k.d0 = 1 + (tc % 3); k.d1 = E_STENCIL[tc]; break;
            case K_CHACHA20:
            case K_CRC32:
                k.d0 = E_BYTES[tc]; break;
            case K_BINARY_SEARCH:
                k.d0 = E1[tc]; k.d1 = E1[(tc + 2) % 8]; break;
            default:
                break;
        }
        return k;
    }

    switch (kid) {
        case K_2MM:            k.d0 = 1 + (int)(tlc_rng_u64(rng) % 24); break;
        case K_TRMM:           k.d0 = 1 + (int)(tlc_rng_u64(rng) % 32); k.d1 = 1 + (int)(tlc_rng_u64(rng) % 32); break;
        case K_CHOLESKY:       k.d0 = 1 + (int)(tlc_rng_u64(rng) % 32); break;
        case K_ATAX:           k.d0 = 1 + (int)(tlc_rng_u64(rng) % 64); k.d1 = 1 + (int)(tlc_rng_u64(rng) % 64); break;
        case K_BICG:
        case K_MVT:            k.d0 = 1 + (int)(tlc_rng_u64(rng) % 64); break;
        case K_JACOBI_2D:
        case K_SEIDEL_2D:
        case K_FDTD_2D:        k.d0 = 1 + (int)(tlc_rng_u64(rng) % 4); k.d1 = 3 + (int)(tlc_rng_u64(rng) % 30); break;
        case K_CHACHA20:
        case K_CRC32:          k.d0 = 1 + (int)(tlc_rng_u64(rng) % 512); break;
        case K_FLOYD_WARSHALL: k.d0 = 1 + (int)(tlc_rng_u64(rng) % 32); break;
        case K_BINARY_SEARCH:  k.d0 = 1 + (int)(tlc_rng_u64(rng) % 256); k.d1 = 1 + (int)(tlc_rng_u64(rng) % 128); break;
        default: break;
    }
    return k;
}

static inline void fill_f64(double *p, size_t n, tlc_rng_t *rng, double lo, double hi) {
    for (size_t i = 0; i < n; i++) p[i] = tlc_rng_double(rng, lo, hi);
}

static inline void kernel_fill_inputs(
    kernel_id_t kid,
    const kernel_dims_t *kd,
    tlc_rng_t *rng,
    void *bufs[MAX_KBUFS],
    double *alpha_out,
    double *beta_out,
    uint32_t *u32_out
) {
    *alpha_out = 1.5;
    *beta_out = 1.2;
    *u32_out = 0;

    int d0 = kd->d0, d1 = kd->d1, d2 = kd->d2;
    switch (kid) {
        case K_GEMM: {
            gemm_case_spec_t g = {d0, d1, d2, kd->pattern};
            gemm_fill_inputs(&g, rng, alpha_out, beta_out,
                             (double *)bufs[0], (double *)bufs[1], (double *)bufs[2]);
            break;
        }
        case K_2MM: {
            size_t nn = (size_t)d0 * (size_t)d0;
            *alpha_out = tlc_rng_double(rng, -1.5, 1.5);
            *beta_out = tlc_rng_double(rng, -1.5, 1.5);
            memset(bufs[0], 0, nn * sizeof(double));
            fill_f64((double *)bufs[1], nn, rng, -1.0, 1.0);
            fill_f64((double *)bufs[2], nn, rng, -1.0, 1.0);
            fill_f64((double *)bufs[3], nn, rng, -1.0, 1.0);
            fill_f64((double *)bufs[4], nn, rng, -1.0, 1.0);
            break;
        }
        case K_TRMM: {
            *alpha_out = tlc_rng_double(rng, -2.0, 2.0);
            fill_f64((double *)bufs[0], (size_t)d0 * (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[1], (size_t)d0 * (size_t)d1, rng, -1.0, 1.0);
            break;
        }
        case K_CHOLESKY: {
            /* Strictly diagonally dominant SPD matrix: A[i,j] = A[j,i] in [-0.5, 0.5], diag = n + 2.0 */
            double *A = (double *)bufs[0];
            for (int i = 0; i < d0; i++) {
                for (int j = 0; j < i; j++) {
                    double v = tlc_rng_double(rng, -0.5, 0.5);
                    A[(size_t)i * d0 + j] = v;
                    A[(size_t)j * d0 + i] = v;
                }
                A[(size_t)i * d0 + i] = (double)d0 + 2.0 + tlc_rng_double(rng, 0.0, 1.0);
            }
            break;
        }
        case K_ATAX: {
            fill_f64((double *)bufs[0], (size_t)d0 * (size_t)d1, rng, -1.0, 1.0);
            fill_f64((double *)bufs[1], (size_t)d1, rng, -1.0, 1.0);
            memset(bufs[2], 0, (size_t)d1 * sizeof(double));
            memset(bufs[3], 0, (size_t)d0 * sizeof(double));
            break;
        }
        case K_BICG: {
            fill_f64((double *)bufs[0], (size_t)d0 * (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[1], (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[2], (size_t)d0, rng, -1.0, 1.0);
            memset(bufs[3], 0, (size_t)d0 * sizeof(double));
            memset(bufs[4], 0, (size_t)d0 * sizeof(double));
            break;
        }
        case K_MVT: {
            fill_f64((double *)bufs[0], (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[1], (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[2], (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[3], (size_t)d0, rng, -1.0, 1.0);
            fill_f64((double *)bufs[4], (size_t)d0 * (size_t)d0, rng, -1.0, 1.0);
            break;
        }
        case K_JACOBI_2D: {
            size_t nn = (size_t)d1 * (size_t)d1;
            fill_f64((double *)bufs[0], nn, rng, -2.0, 2.0);
            fill_f64((double *)bufs[1], nn, rng, -2.0, 2.0);
            break;
        }
        case K_SEIDEL_2D: {
            fill_f64((double *)bufs[0], (size_t)d1 * (size_t)d1, rng, -2.0, 2.0);
            break;
        }
        case K_FDTD_2D: {
            size_t nn = (size_t)d1 * (size_t)d1;
            fill_f64((double *)bufs[0], nn, rng, -1.0, 1.0);
            fill_f64((double *)bufs[1], nn, rng, -1.0, 1.0);
            fill_f64((double *)bufs[2], nn, rng, -1.0, 1.0);
            fill_f64((double *)bufs[3], (size_t)d0, rng, -1.0, 1.0);
            break;
        }
        case K_CHACHA20: {
            *u32_out = (uint32_t)(tlc_rng_u64(rng) & 0xFFFFU);
            uint32_t *key = (uint32_t *)bufs[0];
            uint32_t *nonce = (uint32_t *)bufs[1];
            uint8_t *in = (uint8_t *)bufs[2];
            for (int i = 0; i < 8; i++) key[i] = (uint32_t)tlc_rng_u64(rng);
            for (int i = 0; i < 3; i++) nonce[i] = (uint32_t)tlc_rng_u64(rng);
            for (int i = 0; i < d0; i++) in[i] = (uint8_t)(tlc_rng_u64(rng) & 0xFFU);
            memset(bufs[3], 0, (size_t)d0);
            break;
        }
        case K_CRC32: {
            *u32_out = (uint32_t)tlc_rng_u64(rng);
            uint8_t *buf = (uint8_t *)bufs[0];
            for (int i = 0; i < d0; i++) buf[i] = (uint8_t)(tlc_rng_u64(rng) & 0xFFU);
            *(uint32_t *)bufs[1] = 0;
            break;
        }
        case K_FLOYD_WARSHALL: {
            int32_t *path = (int32_t *)bufs[0];
            for (int i = 0; i < d0; i++) {
                for (int j = 0; j < d0; j++) {
                    path[(size_t)i * d0 + j] = (i == j) ? 0 : (1 + (int32_t)(tlc_rng_u64(rng) % 1000));
                }
            }
            break;
        }
        case K_BINARY_SEARCH: {
            int64_t *arr = (int64_t *)bufs[0];
            int64_t *q = (int64_t *)bufs[1];
            int64_t cur = -((int64_t)d0 * 2);
            for (int i = 0; i < d0; i++) {
                cur += 1 + (int64_t)(tlc_rng_u64(rng) % 7);
                arr[i] = cur;
            }
            for (int i = 0; i < d1; i++) {
                uint64_t r = tlc_rng_u64(rng);
                if (r & 1ULL) {
                    /* Hit: pick an existing element */
                    q[i] = arr[(size_t)((r >> 1) % (uint64_t)d0)];
                } else {
                    /* Miss or boundary */
                    q[i] = arr[(size_t)((r >> 1) % (uint64_t)d0)] + 1;
                }
            }
            memset(bufs[2], 0, (size_t)d1 * sizeof(int32_t));
            break;
        }
        default:
            break;
    }
}

static inline void kernel_pack_abi_args(
    kernel_id_t kid,
    void *fn,
    int d0, int d1, int d2,
    double alpha, double beta, uint32_t u32_arg,
    void *bufs[MAX_KBUFS],
    abi_call_args_t *args
) {
    memset(args, 0, sizeof(*args));
    args->fn = fn;
    switch (kid) {
        case K_GEMM:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(int64_t)d2;
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[5] = (uint64_t)(uintptr_t)bufs[2];
            args->fpr[0] = alpha;
            args->fpr[1] = beta;
            break;
        case K_2MM:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[2];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[3];
            args->gpr[5] = (uint64_t)(uintptr_t)bufs[4];
            args->fpr[0] = alpha;
            args->fpr[1] = beta;
            break;
        case K_TRMM:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            args->fpr[0] = alpha;
            break;
        case K_CHOLESKY:
        case K_FLOYD_WARSHALL:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(uintptr_t)bufs[0];
            break;
        case K_ATAX:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[2];
            args->gpr[5] = (uint64_t)(uintptr_t)bufs[3];
            break;
        case K_BICG:
        case K_MVT:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[2];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[3];
            args->gpr[5] = (uint64_t)(uintptr_t)bufs[4];
            break;
        case K_JACOBI_2D:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            break;
        case K_SEIDEL_2D:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            break;
        case K_FDTD_2D:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[2];
            args->gpr[5] = (uint64_t)(uintptr_t)bufs[3];
            break;
        case K_CHACHA20:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)u32_arg;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[2];
            args->gpr[5] = (uint64_t)(uintptr_t)bufs[3];
            break;
        case K_CRC32:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[2] = (uint64_t)u32_arg;
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            break;
        case K_BINARY_SEARCH:
            args->gpr[0] = (uint64_t)(int64_t)d0;
            args->gpr[1] = (uint64_t)(int64_t)d1;
            args->gpr[2] = (uint64_t)(uintptr_t)bufs[0];
            args->gpr[3] = (uint64_t)(uintptr_t)bufs[1];
            args->gpr[4] = (uint64_t)(uintptr_t)bufs[2];
            break;
        default:
            break;
    }
}

static inline void kernel_invoke_direct(
    kernel_id_t kid,
    void *fn,
    int d0, int d1, int d2,
    double alpha, double beta, uint32_t u32_arg,
    void *bufs[MAX_KBUFS]
) {
    switch (kid) {
        case K_GEMM:
            ((void (*)(int, int, int, double, double, double *, const double *, const double *))fn)(
                d0, d1, d2, alpha, beta, (double *)bufs[0], (const double *)bufs[1], (const double *)bufs[2]);
            break;
        case K_2MM:
            ((void (*)(int, double, double, double *, double *, const double *, const double *, const double *))fn)(
                d0, alpha, beta, (double *)bufs[0], (double *)bufs[1],
                (const double *)bufs[2], (const double *)bufs[3], (const double *)bufs[4]);
            break;
        case K_TRMM:
            ((void (*)(int, int, double, const double *, double *))fn)(
                d0, d1, alpha, (const double *)bufs[0], (double *)bufs[1]);
            break;
        case K_CHOLESKY:
            ((void (*)(int, double *))fn)(d0, (double *)bufs[0]);
            break;
        case K_ATAX:
            ((void (*)(int, int, const double *, const double *, double *, double *))fn)(
                d0, d1, (const double *)bufs[0], (const double *)bufs[1], (double *)bufs[2], (double *)bufs[3]);
            break;
        case K_BICG:
            ((void (*)(int, const double *, const double *, const double *, double *, double *))fn)(
                d0, (const double *)bufs[0], (const double *)bufs[1], (const double *)bufs[2],
                (double *)bufs[3], (double *)bufs[4]);
            break;
        case K_MVT:
            ((void (*)(int, double *, double *, const double *, const double *, const double *))fn)(
                d0, (double *)bufs[0], (double *)bufs[1], (const double *)bufs[2],
                (const double *)bufs[3], (const double *)bufs[4]);
            break;
        case K_JACOBI_2D:
            ((void (*)(int, int, double *, double *))fn)(d0, d1, (double *)bufs[0], (double *)bufs[1]);
            break;
        case K_SEIDEL_2D:
            ((void (*)(int, int, double *))fn)(d0, d1, (double *)bufs[0]);
            break;
        case K_FDTD_2D:
            ((void (*)(int, int, double *, double *, double *, const double *))fn)(
                d0, d1, (double *)bufs[0], (double *)bufs[1], (double *)bufs[2], (const double *)bufs[3]);
            break;
        case K_CHACHA20:
            ((void (*)(int, uint32_t, const uint32_t *, const uint32_t *, const uint8_t *, uint8_t *))fn)(
                d0, u32_arg, (const uint32_t *)bufs[0], (const uint32_t *)bufs[1],
                (const uint8_t *)bufs[2], (uint8_t *)bufs[3]);
            break;
        case K_CRC32:
            ((void (*)(int, const uint8_t *, uint32_t, uint32_t *))fn)(
                d0, (const uint8_t *)bufs[0], u32_arg, (uint32_t *)bufs[1]);
            break;
        case K_FLOYD_WARSHALL:
            ((void (*)(int, int32_t *))fn)(d0, (int32_t *)bufs[0]);
            break;
        case K_BINARY_SEARCH:
            ((void (*)(int, int, const int64_t *, const int64_t *, int32_t *))fn)(
                d0, d1, (const int64_t *)bufs[0], (const int64_t *)bufs[1], (int32_t *)bufs[2]);
            break;
        default:
            break;
    }
}

#endif /* TLC_ALL_KERNELS_H */
