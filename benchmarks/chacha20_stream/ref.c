#include <stddef.h>
#include <stdint.h>

static inline uint32_t rotl32(uint32_t v, int n) {
    return (v << n) | (v >> (32 - n));
}

#define QR(a, b, c, d) do { \
    a += b; d ^= a; d = rotl32(d, 16); \
    c += d; b ^= c; b = rotl32(b, 12); \
    a += b; d ^= a; d = rotl32(d, 8);  \
    c += d; b ^= c; b = rotl32(b, 7);  \
} while (0)

/*
 * RFC 7539 ChaCha20 stream cipher XOR over `len` bytes (runtime-strided restrict ABI).
 *   key:   8 x uint32_t (256-bit key, little-endian words)
 *   nonce: 3 x uint32_t (96-bit nonce)
 *   in:    len bytes plaintext
 *   out:   len bytes ciphertext
 */
void kernel_chacha20_stream(
    int len,
    uint32_t counter,
    const uint32_t * restrict key,
    const uint32_t * restrict nonce,
    const uint8_t * restrict in,
    uint8_t * restrict out
) {
    int offset = 0;
    uint32_t ctr = counter;
    while (offset < len) {
        uint32_t state[16] = {
            0x61707865U, 0x3320646eU, 0x79622d32U, 0x6b206574U,
            key[0], key[1], key[2], key[3],
            key[4], key[5], key[6], key[7],
            ctr, nonce[0], nonce[1], nonce[2]
        };
        uint32_t x[16];
        for (int i = 0; i < 16; i++) x[i] = state[i];

        for (int r = 0; r < 10; r++) {
            QR(x[0], x[4], x[8],  x[12]);
            QR(x[1], x[5], x[9],  x[13]);
            QR(x[2], x[6], x[10], x[14]);
            QR(x[3], x[7], x[11], x[15]);
            QR(x[0], x[5], x[10], x[15]);
            QR(x[1], x[6], x[11], x[12]);
            QR(x[2], x[7], x[8],  x[13]);
            QR(x[3], x[4], x[9],  x[14]);
        }

        uint8_t block[64];
        for (int i = 0; i < 16; i++) {
            uint32_t w = x[i] + state[i];
            block[4 * i + 0] = (uint8_t)(w & 0xffU);
            block[4 * i + 1] = (uint8_t)((w >> 8) & 0xffU);
            block[4 * i + 2] = (uint8_t)((w >> 16) & 0xffU);
            block[4 * i + 3] = (uint8_t)((w >> 24) & 0xffU);
        }

        int n = len - offset;
        if (n > 64) n = 64;
        for (int i = 0; i < n; i++) {
            out[offset + i] = in[offset + i] ^ block[i];
        }
        offset += n;
        ctr++;
    }
}
