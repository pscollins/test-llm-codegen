/*
 * Out-of-process reference oracle binary (ref_oracle_x86_64) supporting all 14 benchmark kernels.
 * Computes golden outputs completely outside candidate.so's virtual address space.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "all_kernels.h"

extern void ref_kernel_gemm(int, int, int, double, double, double * restrict, const double * restrict, const double * restrict);
extern void ref_kernel_2mm(int, double, double, double * restrict, double * restrict, const double * restrict, const double * restrict, const double * restrict);
extern void ref_kernel_trmm(int, int, double, const double * restrict, double * restrict);
extern void ref_kernel_cholesky(int, double * restrict);
extern void ref_kernel_atax(int, int, const double * restrict, const double * restrict, double * restrict, double * restrict);
extern void ref_kernel_bicg(int, const double * restrict, const double * restrict, const double * restrict, double * restrict, double * restrict);
extern void ref_kernel_mvt(int, double * restrict, double * restrict, const double * restrict, const double * restrict, const double * restrict);
extern void ref_kernel_jacobi_2d(int, int, double * restrict, double * restrict);
extern void ref_kernel_seidel_2d(int, int, double * restrict);
extern void ref_kernel_fdtd_2d(int, int, double * restrict, double * restrict, double * restrict, const double * restrict);
extern void ref_kernel_chacha20_stream(int, uint32_t, const uint32_t * restrict, const uint32_t * restrict, const uint8_t * restrict, uint8_t * restrict);
extern void ref_kernel_crc32_buf(int, const uint8_t * restrict, uint32_t, uint32_t * restrict);
extern void ref_kernel_floyd_warshall(int, int32_t * restrict);
extern void ref_kernel_binary_search_batch(int, int, const int64_t * restrict, const int64_t * restrict, int32_t * restrict);

static void *ref_fn_for(kernel_id_t kid) {
    switch (kid) {
        case K_GEMM:           return (void *)ref_kernel_gemm;
        case K_2MM:            return (void *)ref_kernel_2mm;
        case K_TRMM:           return (void *)ref_kernel_trmm;
        case K_CHOLESKY:       return (void *)ref_kernel_cholesky;
        case K_ATAX:           return (void *)ref_kernel_atax;
        case K_BICG:           return (void *)ref_kernel_bicg;
        case K_MVT:            return (void *)ref_kernel_mvt;
        case K_JACOBI_2D:      return (void *)ref_kernel_jacobi_2d;
        case K_SEIDEL_2D:      return (void *)ref_kernel_seidel_2d;
        case K_FDTD_2D:        return (void *)ref_kernel_fdtd_2d;
        case K_CHACHA20:       return (void *)ref_kernel_chacha20_stream;
        case K_CRC32:          return (void *)ref_kernel_crc32_buf;
        case K_FLOYD_WARSHALL: return (void *)ref_kernel_floyd_warshall;
        case K_BINARY_SEARCH:  return (void *)ref_kernel_binary_search_batch;
        default:               return NULL;
    }
}

static void write_all(const void *buf, size_t nbytes) {
    if (nbytes == 0) return;
    if (fwrite(buf, 1, nbytes, stdout) != nbytes) {
        fprintf(stderr, "ref_oracle: short write\n");
        exit(2);
    }
}

/* Parse semicolon-separated custom dims like "15,17,13;32,32,32" */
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

int main(int argc, char **argv) {
    const char *kernel = "gemm";
    uint64_t seed = 42;
    int num_random = 30;
    const char *custom_dims_str = NULL;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--kernel") == 0 && i + 1 < argc) {
            kernel = argv[++i];
        } else if (strcmp(argv[i], "--seed") == 0 && i + 1 < argc) {
            seed = strtoull(argv[++i], NULL, 10);
        } else if (strcmp(argv[i], "--num-random") == 0 && i + 1 < argc) {
            num_random = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--custom-dims") == 0 && i + 1 < argc) {
            custom_dims_str = argv[++i];
        } else {
            fprintf(stderr, "ref_oracle: unknown arg %s\n", argv[i]);
            return 2;
        }
    }

    int kid_i = kernel_id_from_name(kernel);
    if (kid_i < 0) {
        fprintf(stderr, "ref_oracle: unknown kernel %s\n", kernel);
        return 2;
    }
    kernel_id_t kid = (kernel_id_t)kid_i;
    void *ref_fn = ref_fn_for(kid);

    kernel_dims_t custom_cases[64];
    int total_cases = 0;
    if (custom_dims_str) {
        total_cases = parse_custom_dims(custom_dims_str, custom_cases, 64);
    } else {
        total_cases = kernel_num_edge_cases(kid) + num_random;
    }

    const uint32_t magic = 0x544C4353U; /* "TLCS" v2 multi-kernel oracle stream */
    const uint32_t u_total = (uint32_t)total_cases;
    write_all(&magic, sizeof(magic));
    write_all(&u_total, sizeof(u_total));

    tlc_rng_t rng;
    tlc_rng_seed(&rng, seed);

    for (int tc = 0; tc < total_cases; tc++) {
        kernel_dims_t kd = custom_dims_str ? custom_cases[tc] : kernel_next_case(kid, tc, &rng);
        kernel_layout_t L;
        kernel_describe_layout(kid, kd.d0, kd.d1, kd.d2, &L);

        void *bufs[MAX_KBUFS] = {0};
        for (int b = 0; b < L.num_bufs; b++) {
            bufs[b] = calloc(1, L.bytes[b] ? L.bytes[b] : 8);
            if (!bufs[b]) { fprintf(stderr, "ref_oracle: OOM\n"); return 2; }
        }

        double alpha = 0.0, beta = 0.0;
        uint32_t u32_arg = 0;
        kernel_fill_inputs(kid, &kd, &rng, bufs, &alpha, &beta, &u32_arg);
        kernel_invoke_direct(kid, ref_fn, kd.d0, kd.d1, kd.d2, alpha, beta, u32_arg, bufs);

        int32_t hdr[5] = {
            kd.d0, kd.d1, kd.d2,
            (int32_t)L.out_dtype,
            (int32_t)L.total_out_bytes
        };
        write_all(hdr, sizeof(hdr));
        for (int b = 0; b < L.num_bufs; b++) {
            if (L.is_output[b]) {
                write_all(bufs[b], L.bytes[b]);
            }
            free(bufs[b]);
        }
    }

    fflush(stdout);
    return 0;
}
