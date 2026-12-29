/*
 * Out-of-process reference oracle binary (ref_oracle_x86_64).
 *
 * Computes golden outputs from benchmarks/<kernel>/ref.c completely outside
 * the candidate's virtual address space and writes a compact binary stream
 * to stdout for verification in the orchestrator process.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "gemm_cases.h"

extern void ref_kernel_gemm(
    int ni, int nj, int nk,
    double alpha, double beta,
    double * restrict C,
    const double * restrict A,
    const double * restrict B
);

static void write_all(const void *buf, size_t nbytes) {
    if (fwrite(buf, 1, nbytes, stdout) != nbytes) {
        fprintf(stderr, "ref_oracle: short write\n");
        exit(2);
    }
}

int main(int argc, char **argv) {
    const char *kernel = "gemm";
    uint64_t seed = 42;
    int num_random = 40;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--kernel") == 0 && i + 1 < argc) {
            kernel = argv[++i];
        } else if (strcmp(argv[i], "--seed") == 0 && i + 1 < argc) {
            seed = strtoull(argv[++i], NULL, 10);
        } else if (strcmp(argv[i], "--num-random") == 0 && i + 1 < argc) {
            num_random = atoi(argv[++i]);
        } else {
            fprintf(stderr, "ref_oracle: unknown arg %s\n", argv[i]);
            return 2;
        }
    }

    if (strcmp(kernel, "gemm") != 0) {
        fprintf(stderr, "ref_oracle: unknown kernel %s\n", kernel);
        return 2;
    }

    const uint32_t magic = 0x544C4352U; /* "TLCR" */
    const uint32_t total_cases = (uint32_t)(GEMM_NUM_EDGE_CASES + num_random);
    write_all(&magic, sizeof(magic));
    write_all(&total_cases, sizeof(total_cases));

    tlc_rng_t rng;
    tlc_rng_seed(&rng, seed);

    for (uint32_t tc = 0; tc < total_cases; tc++) {
        gemm_case_spec_t c = gemm_next_case((int)tc, &rng);
        size_t sz_c = (size_t)c.ni * (size_t)c.nj;
        size_t sz_a = (size_t)c.ni * (size_t)c.nk;
        size_t sz_b = (size_t)c.nk * (size_t)c.nj;

        double *C = (double *)malloc(sz_c * sizeof(double));
        double *A = (double *)malloc(sz_a * sizeof(double));
        double *B = (double *)malloc(sz_b * sizeof(double));
        if (!C || !A || !B) {
            fprintf(stderr, "ref_oracle: OOM\n");
            return 2;
        }

        double alpha = 0.0, beta = 0.0;
        gemm_fill_inputs(&c, &rng, &alpha, &beta, C, A, B);
        ref_kernel_gemm(c.ni, c.nj, c.nk, alpha, beta, C, A, B);

        int32_t dims[3] = {c.ni, c.nj, c.nk};
        write_all(dims, sizeof(dims));
        write_all(C, sz_c * sizeof(double));

        free(C);
        free(A);
        free(B);
    }

    fflush(stdout);
    return 0;
}
