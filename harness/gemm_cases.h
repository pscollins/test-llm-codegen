#ifndef TLC_GEMM_CASES_H
#define TLC_GEMM_CASES_H

#include <stddef.h>
#include <stdint.h>

/* Deterministic xoshiro256** PRNG shared by ref_oracle and kernel_runner */
typedef struct {
    uint64_t s[4];
} tlc_rng_t;

static inline uint64_t tlc_rotl64(const uint64_t x, int k) {
    return (x << k) | (x >> (64 - k));
}

static inline uint64_t tlc_splitmix64(uint64_t *x) {
    uint64_t z = (*x += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}

static inline void tlc_rng_seed(tlc_rng_t *r, uint64_t seed) {
    for (int i = 0; i < 4; i++) {
        r->s[i] = tlc_splitmix64(&seed);
    }
}

static inline uint64_t tlc_rng_u64(tlc_rng_t *r) {
    const uint64_t result = tlc_rotl64(r->s[1] * 5, 7) * 9;
    const uint64_t t = r->s[1] << 17;
    r->s[2] ^= r->s[0];
    r->s[3] ^= r->s[1];
    r->s[1] ^= r->s[2];
    r->s[0] ^= r->s[3];
    r->s[2] ^= t;
    r->s[3] = tlc_rotl64(r->s[3], 45);
    return result;
}

static inline double tlc_rng_double(tlc_rng_t *r, double lo, double hi) {
    double u = (double)(tlc_rng_u64(r) >> 11) * (1.0 / 9007199254740992.0);
    return lo + u * (hi - lo);
}

typedef struct {
    int ni, nj, nk;
    int pattern; /* 0=random, 1=zeros, 2=ones, 3=alternating, 4=beta_zero, 5=alpha_zero */
} gemm_case_spec_t;

static const gemm_case_spec_t GEMM_EDGE_CASES[] = {
    {1, 1, 1, 0},
    {1, 1, 1, 1},
    {1, 1, 1, 4},
    {1, 1, 1, 5},
    {1, 7, 3, 0},
    {3, 1, 5, 0},
    {2, 3, 4, 2},
    {7, 9, 5, 3},
    {8, 8, 8, 0},
    {15, 17, 13, 0},
    {16, 16, 16, 0},
    {31, 33, 19, 0}
};

#define GEMM_NUM_EDGE_CASES ((int)(sizeof(GEMM_EDGE_CASES) / sizeof(GEMM_EDGE_CASES[0])))

static inline gemm_case_spec_t gemm_next_case(int tc, tlc_rng_t *rng) {
    if (tc < GEMM_NUM_EDGE_CASES) {
        return GEMM_EDGE_CASES[tc];
    }
    gemm_case_spec_t c;
    c.ni = 1 + (int)(tlc_rng_u64(rng) % 48);
    c.nj = 1 + (int)(tlc_rng_u64(rng) % 48);
    c.nk = 1 + (int)(tlc_rng_u64(rng) % 48);
    c.pattern = 0;
    return c;
}

/* Well-conditioned bounded finite inputs (avoids overflow & subnormal drift) */
static inline void gemm_fill_inputs(
    const gemm_case_spec_t *c,
    tlc_rng_t *rng,
    double *alpha_out,
    double *beta_out,
    double *C,
    double *A,
    double *B
) {
    double alpha = tlc_rng_double(rng, -2.0, 2.0);
    double beta = tlc_rng_double(rng, -2.0, 2.0);
    if (c->pattern == 1) {
        alpha = 1.0; beta = 1.0;
    } else if (c->pattern == 4) {
        beta = 0.0;
    } else if (c->pattern == 5) {
        alpha = 0.0;
    }
    *alpha_out = alpha;
    *beta_out = beta;

    size_t sz_c = (size_t)c->ni * (size_t)c->nj;
    size_t sz_a = (size_t)c->ni * (size_t)c->nk;
    size_t sz_b = (size_t)c->nk * (size_t)c->nj;

    for (size_t i = 0; i < sz_c; i++) {
        C[i] = (c->pattern == 1) ? 0.0 :
               (c->pattern == 2) ? 1.0 :
               (c->pattern == 3) ? ((i & 1) ? -2.5 : 2.5) :
               tlc_rng_double(rng, -2.0, 2.0);
    }
    for (size_t i = 0; i < sz_a; i++) {
        A[i] = (c->pattern == 1) ? 0.0 :
               (c->pattern == 2) ? 1.0 :
               (c->pattern == 3) ? ((i & 1) ? 1.5 : -1.5) :
               tlc_rng_double(rng, -2.0, 2.0);
    }
    for (size_t i = 0; i < sz_b; i++) {
        B[i] = (c->pattern == 1) ? 0.0 :
               (c->pattern == 2) ? 1.0 :
               (c->pattern == 3) ? ((i & 1) ? -0.75 : 0.75) :
               tlc_rng_double(rng, -2.0, 2.0);
    }
}

#endif /* TLC_GEMM_CASES_H */
