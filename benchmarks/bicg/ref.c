#include <stddef.h>

/*
 * PolyBench/C BiCG (runtime-strided restrict ABI):
 *   s := A^T * r
 *   q := A * p
 * A is n x n row-major; p, r, s, q have length n.
 */
void kernel_bicg(
    int n,
    const double * restrict A,
    const double * restrict p,
    const double * restrict r,
    double * restrict s,
    double * restrict q
) {
    for (int j = 0; j < n; j++) {
        s[j] = 0.0;
    }
    for (int i = 0; i < n; i++) {
        double qi = 0.0;
        double ri = r[i];
        const double * restrict row = A + (size_t)i * n;
        for (int j = 0; j < n; j++) {
            s[j] += ri * row[j];
            qi += row[j] * p[j];
        }
        q[i] = qi;
    }
}
