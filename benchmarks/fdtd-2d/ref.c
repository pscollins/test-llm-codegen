#include <stddef.h>

/*
 * PolyBench/C FDTD-2D (runtime-strided restrict ABI):
 *   2D Finite-Difference Time-Domain kernel on n x n fields ex, ey, hz with fict[tsteps].
 */
void kernel_fdtd_2d(
    int tsteps,
    int n,
    double * restrict ex,
    double * restrict ey,
    double * restrict hz,
    const double * restrict fict
) {
    for (int t = 0; t < tsteps; t++) {
        double ft = fict[t];
        for (int j = 0; j < n; j++) {
            ey[j] = ft;
        }
        for (int i = 1; i < n; i++) {
            for (int j = 0; j < n; j++) {
                ey[(size_t)i * n + j] -= 0.5 * (hz[(size_t)i * n + j] - hz[(size_t)(i - 1) * n + j]);
            }
        }
        for (int i = 0; i < n; i++) {
            for (int j = 1; j < n; j++) {
                ex[(size_t)i * n + j] -= 0.5 * (hz[(size_t)i * n + j] - hz[(size_t)i * n + (j - 1)]);
            }
        }
        for (int i = 0; i < n - 1; i++) {
            for (int j = 0; j < n - 1; j++) {
                hz[(size_t)i * n + j] -= 0.7 * (
                    ex[(size_t)i * n + (j + 1)] - ex[(size_t)i * n + j] +
                    ey[(size_t)(i + 1) * n + j] - ey[(size_t)i * n + j]
                );
            }
        }
    }
}
