#include <stddef.h>

/*
 * PolyBench/C MVT (runtime-strided restrict ABI):
 *   x1 += A * y1
 *   x2 += A^T * y2
 */
void kernel_mvt(
    int n,
    double * restrict x1,
    double * restrict x2,
    const double * restrict y1,
    const double * restrict y2,
    const double * restrict A
) {
    for (int i = 0; i < n; i++) {
        double acc = x1[i];
        const double * restrict row = A + (size_t)i * n;
        for (int j = 0; j < n; j++) {
            acc += row[j] * y1[j];
        }
        x1[i] = acc;
    }
    for (int i = 0; i < n; i++) {
        double acc = x2[i];
        for (int j = 0; j < n; j++) {
            acc += A[(size_t)j * n + i] * y2[j];
        }
        x2[i] = acc;
    }
}
