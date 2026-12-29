#include <stddef.h>
#include <stdint.h>

/*
 * Standard IEEE 802.3 CRC-32 (polynomial 0xEDB88320, reflected) over `len` bytes.
 * Writes final CRC value into *out_crc.
 */
void kernel_crc32_buf(
    int len,
    const uint8_t * restrict buf,
    uint32_t init_crc,
    uint32_t * restrict out_crc
) {
    uint32_t crc = ~init_crc;
    for (int i = 0; i < len; i++) {
        crc ^= (uint32_t)buf[i];
        for (int b = 0; b < 8; b++) {
            uint32_t mask = -(crc & 1U);
            crc = (crc >> 1) ^ (0xEDB88320U & mask);
        }
    }
    *out_crc = ~crc;
}
