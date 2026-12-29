#include <stddef.h>
#include <stdint.h>

/*
 * PolyBench/C Floyd-Warshall all-pairs shortest paths (runtime-strided restrict ABI).
 * In-place n x n int32_t distance matrix (bounded positive weights avoid signed overflow).
 */
void kernel_floyd_warshall(
    int n,
    int32_t * restrict path
) {
    for (int k = 0; k < n; k++) {
        const int32_t *row_k = path + (size_t)k * n;
        for (int i = 0; i < n; i++) {
            int32_t *row_i = path + (size_t)i * n;
            int32_t ik = row_i[k];
            for (int j = 0; j < n; j++) {
                int32_t cand = ik + row_k[j];
                if (cand < row_i[j]) {
                    row_i[j] = cand;
                }
            }
        }
    }
}
