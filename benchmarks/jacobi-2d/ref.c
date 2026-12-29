#include <stddef.h>

/*
 * PolyBench/C Jacobi-2D 5-point stencil (runtime-strided restrict ABI):
 *   tsteps ping-pong iterations on n x n grids A and B.
 */
void kernel_jacobi_2d(
    int tsteps,
    int n,
    double * restrict A,
    double * restrict B
) {
    for (int t = 0; t < tsteps; t++) {
        for (int i = 1; i < n - 1; i++) {
            for (int j = 1; j < n - 1; j++) {
                B[(size_t)i * n + j] = 0.2 * (
                    A[(size_t)i * n + j] +
                    A[(size_t)i * n + (j - 1)] +
                    A[(size_t)i * n + (j + 1)] +
                    A[(size_t)(i + 1) * n + j] +
                    A[(size_t)(i - 1) * n + j]
                );
            }
        }
        for (int i = 1; i < n - 1; i++) {
            for (int j = 1; j < n - 1; j++) {
                A[(size_t)i * n + j] = 0.2 * (
                    B[(size_t)i * n + j] +
                    B[(size_t)i * n + (j - 1)] +
                    B[(size_t)i * n + (j + 1)] +
                    B[(size_t)(i + 1) * n + j] +
                    B[(size_t)(i - 1) * n + j]
                );
            }
        }
    }
}
