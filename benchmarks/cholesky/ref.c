#include <math.h>
#include <stddef.h>

/*
 * PolyBench/C Cholesky decomposition (in-place lower triangle L of SPD n x n A):
 *   A = L * L^T
 */
void kernel_cholesky(
    int n,
    double * restrict A
) {
    for (int i = 0; i < n; i++) {
        for (int j = 0; j < i; j++) {
            double s = A[(size_t)i * n + j];
            for (int k = 0; k < j; k++) {
                s -= A[(size_t)i * n + k] * A[(size_t)j * n + k];
            }
            A[(size_t)i * n + j] = s / A[(size_t)j * n + j];
        }
        double d = A[(size_t)i * n + i];
        for (int k = 0; k < i; k++) {
            double v = A[(size_t)i * n + k];
            d -= v * v;
        }
        A[(size_t)i * n + i] = sqrt(d);
    }
}
