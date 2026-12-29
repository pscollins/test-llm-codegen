#include <stddef.h>
#include <stdint.h>

/*
 * Batch binary search over a strictly increasing int64_t array arr[n_arr].
 * For each queries[q], writes the matching index into out[q], or -1 if absent.
 */
void kernel_binary_search_batch(
    int n_arr,
    int n_queries,
    const int64_t * restrict arr,
    const int64_t * restrict queries,
    int32_t * restrict out
) {
    for (int q = 0; q < n_queries; q++) {
        int64_t target = queries[q];
        int lo = 0;
        int hi = n_arr - 1;
        int found = -1;
        while (lo <= hi) {
            int mid = lo + ((hi - lo) >> 1);
            int64_t v = arr[mid];
            if (v == target) {
                found = mid;
                break;
            } else if (v < target) {
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        out[q] = found;
    }
}
