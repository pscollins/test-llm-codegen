#include <stddef.h>

/*
 * PolyBench/C Seidel-2D 9-point Gauss-Seidel in-place stencil (runtime-strided restrict ABI).
 */
void kernel_seidel_2d(
    int tsteps,
    int n,
    double * restrict A
) {
    const double inv9 = 1.0 / 9.0;
    for (int t = 0; t < tsteps; t++) {
        for (int i = 1; i < n - 1; i++) {
            for (int j = 1; j < n - 1; j++) {
                A[(size_t)i * n + j] = (
                    A[(size_t)(i - 1) * n + (j - 1)] +
                    A[(size_t)(i - 1) * n + j] +
                    A[(size_t)(i - 1) * n + (j + 1)] +
                    A[(size_t)i * n + (j - 1)] +
                    A[(size_t)i * n + j] +
                    A[(size_t)i * n + (j + 1)] +
                    A[(size_t)(i + 1) * n + (j - 1)] +
                    A[(size_t)(i + 1) * n + j] +
                    A[(size_t)(i + 1) * n + (j + 1)]
                ) * inv9;
            }
        }
    }
}
