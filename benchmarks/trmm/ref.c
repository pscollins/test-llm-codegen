#include <stddef.h>

/*
 * PolyBench/C TRMM (runtime-strided restrict ABI):
 *   B := alpha * A^T * B
 * where A is m x m unit-lower-triangular and B is m x n row-major.
 */
void kernel_trmm(
    int m,
    int n,
    double alpha,
    const double * restrict A,
    double * restrict B
) {
    for (int i = 0; i < m; i++) {
        for (int j = 0; j < n; j++) {
            double acc = B[(size_t)i * n + j];
            for (int k = i + 1; k < m; k++) {
                acc += A[(size_t)k * m + i] * B[(size_t)k * n + j];
            }
            B[(size_t)i * n + j] = alpha * acc;
        }
    }
}
