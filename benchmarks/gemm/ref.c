#include <stddef.h>

/*
 * PolyBench/C-style GEMM kernel (runtime-strided flat row-major ABI with restrict):
 *   C := alpha * A * B + beta * C
 *
 * Dimensions:
 *   C: ni x nj  (row-major, stride nj)
 *   A: ni x nk  (row-major, stride nk)
 *   B: nk x nj  (row-major, stride nj)
 */
void kernel_gemm(
    int ni,
    int nj,
    int nk,
    double alpha,
    double beta,
    double * restrict C,
    const double * restrict A,
    const double * restrict B
) {
    for (int i = 0; i < ni; i++) {
        for (int j = 0; j < nj; j++) {
            C[(size_t)i * (size_t)nj + (size_t)j] *= beta;
        }
        for (int k = 0; k < nk; k++) {
            double a_ik = alpha * A[(size_t)i * (size_t)nk + (size_t)k];
            for (int j = 0; j < nj; j++) {
                C[(size_t)i * (size_t)nj + (size_t)j] +=
                    a_ik * B[(size_t)k * (size_t)nj + (size_t)j];
            }
        }
    }
}
