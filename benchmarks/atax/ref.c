#include <stddef.h>

/*
 * PolyBench/C ATAX (runtime-strided restrict ABI):
 *   tmp := A * x   (length m)
 *   y   := A^T * tmp (length n)
 */
void kernel_atax(
    int m,
    int n,
    const double * restrict A,
    const double * restrict x,
    double * restrict y,
    double * restrict tmp
) {
    for (int j = 0; j < n; j++) {
        y[j] = 0.0;
    }
    for (int i = 0; i < m; i++) {
        double t = 0.0;
        const double * restrict row = A + (size_t)i * n;
        for (int j = 0; j < n; j++) {
            t += row[j] * x[j];
        }
        tmp[i] = t;
        for (int j = 0; j < n; j++) {
            y[j] += row[j] * t;
        }
    }
}
