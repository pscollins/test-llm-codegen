#include <stddef.h>

/*
 * PolyBench/C 2MM (runtime-strided restrict ABI):
 *   tmp := alpha * A * B
 *   D   := beta * D + tmp * C
 * All matrices are n x n row-major doubles.
 */
void kernel_2mm(
    int n,
    double alpha,
    double beta,
    double * restrict tmp,
    double * restrict D,
    const double * restrict A,
    const double * restrict B,
    const double * restrict C
) {
    for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
            double s = 0.0;
            for (int k = 0; k < n; k++) {
                s += alpha * A[(size_t)i * n + k] * B[(size_t)k * n + j];
            }
            tmp[(size_t)i * n + j] = s;
        }
    }
    for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
            double s = D[(size_t)i * n + j] * beta;
            for (int k = 0; k < n; k++) {
                s += tmp[(size_t)i * n + k] * C[(size_t)k * n + j];
            }
            D[(size_t)i * n + j] = s;
        }
    }
}
