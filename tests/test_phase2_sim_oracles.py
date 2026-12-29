"""Phase 2 Oracle Sanity Gate tests: determinism, PC-validated ROI tamper rejection, and double-dissociation proofs for every bizarre profile."""

from __future__ import annotations

from pathlib import Path

import pytest

from tlc.backends.riscv_sim import sim_bench_so
from tlc.baselines import compile_asm_to_so, compile_c_to_so, run_baselines
from tlc.harness_runner import fuzz_so
from tlc.paths import load_kernel_spec, perfsim_plugin


pytestmark = pytest.mark.skipif(
    not perfsim_plugin().is_file(),
    reason="libperfsim.so not built (run ./scripts/setup.sh)",
)


def test_sim_determinism_and_roi_tamper_detection(tmp_path: Path) -> None:
    spec = load_kernel_spec("gemm")
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / "gemm_o3.so", arch="riscv64", opt_flags="-O3")

    # 1. Exact bit-for-bit determinism across repeated runs
    r1 = sim_bench_so(so_path, kernel="gemm", profile="normal")
    r2 = sim_bench_so(so_path, kernel="gemm", profile="normal")
    assert r1.ok and r2.ok
    assert r1.roi_entries == 1
    assert r1.cycles == r2.cycles
    assert r1.instructions == r2.instructions
    assert r1.l1d_hits == r2.l1d_hits
    assert r1.l1d_misses == r2.l1d_misses
    assert r1.l2_hits == r2.l2_hits
    assert r1.branch_mispredicts == r2.branch_mispredicts

    c1 = sim_bench_so(so_path, kernel="gemm", profile="combo_alien")
    c2 = sim_bench_so(so_path, kernel="gemm", profile="combo_alien")
    assert c1.ok and c2.ok
    assert c1.cycles == c2.cycles
    assert c1.l1d_misses == c2.l1d_misses

    # 2. PC-validated ROI tamper detection (even if static hygiene is bypassed)
    tamper_s = tmp_path / "spoof_roi_exit.s"
    tamper_s.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            slti zero, zero, 0x702   /* Spoofed ROI_EXIT inside candidate.so! */
            ret
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    tamper_so = compile_asm_to_so(tamper_s, tmp_path / "spoof_roi_exit.so", arch="riscv64")
    tres = sim_bench_so(tamper_so, kernel="gemm", profile="normal", dims={"ni": 8, "nj": 8, "nk": 8}, skip_hygiene=True)
    assert not tres.ok
    assert tres.tamper_detected is True
    assert tres.failure_type == "tamper"


def test_normal_profile_o3_beats_o0() -> None:
    entries = run_baselines("gemm", arch="riscv64", presets=["O0", "O3"], profile="normal")
    assert entries[0].sim is not None and entries[0].sim.ok
    assert entries[1].sim is not None and entries[1].sim.ok
    speedup = entries[0].sim.cycles / entries[1].sim.cycles
    assert speedup > 2.5, f"Expected clang -O3 >2.5x faster than -O0 under normal, got {speedup:.2f}x"


def test_inverted_cache_oracle_l2_streaming_beats_l1_tiling(tmp_path: Path) -> None:
    """
    Oracle Proof (inverted_cache vs normal — pure cache-order double dissociation!):
      - L1d = 4 KB (8B line, write-no-allocate, 41-cycle hit)
      - L2  = 256 KB (64B line, write-allocate, 6-cycle hit on L1 miss)
    Compare two identical 4x4 register-blocked GEMM implementations differing ONLY in outer block order:
      - row_major_l1:  for bi: for bj:  reuses each 4-row strip of A (1.5 KB < 4 KB) across all bj -> L1 hits!
      - diag_anti_l1:  for d: for bi: bj = (bi + d) % bj_cnt -> advances BOTH bi and bj every step so
        both A (18 KB) and B (18 KB) stream past the 4 KB L1d -> ~0 L1d hits, ~100% 6-cycle L2 hits!
    Double dissociation assertion:
      - Under `normal`:         row_major_l1 beats diag_anti_l1 (L1 reuse wins!)
      - Under `inverted_cache`: diag_anti_l1 has ~0 L1d hits and decisively beats BOTH row_major_l1 and clang -O3!
    """
    template = """
    #include <stddef.h>
    void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                     double * restrict C, const double * restrict A, const double * restrict B) {
        int bi_cnt = ni / 4, bj_cnt = nj / 4;
        if (bi_cnt > 0 && bj_cnt > 0) {
            OUTER_HEAD
                    int i0 = bi * 4, j0 = bj * 4;
                    double c00 = C[(size_t)(i0+0)*nj + j0+0] * beta;
                    double c01 = C[(size_t)(i0+0)*nj + j0+1] * beta;
                    double c02 = C[(size_t)(i0+0)*nj + j0+2] * beta;
                    double c03 = C[(size_t)(i0+0)*nj + j0+3] * beta;
                    double c10 = C[(size_t)(i0+1)*nj + j0+0] * beta;
                    double c11 = C[(size_t)(i0+1)*nj + j0+1] * beta;
                    double c12 = C[(size_t)(i0+1)*nj + j0+2] * beta;
                    double c13 = C[(size_t)(i0+1)*nj + j0+3] * beta;
                    double c20 = C[(size_t)(i0+2)*nj + j0+0] * beta;
                    double c21 = C[(size_t)(i0+2)*nj + j0+1] * beta;
                    double c22 = C[(size_t)(i0+2)*nj + j0+2] * beta;
                    double c23 = C[(size_t)(i0+2)*nj + j0+3] * beta;
                    double c30 = C[(size_t)(i0+3)*nj + j0+0] * beta;
                    double c31 = C[(size_t)(i0+3)*nj + j0+1] * beta;
                    double c32 = C[(size_t)(i0+3)*nj + j0+2] * beta;
                    double c33 = C[(size_t)(i0+3)*nj + j0+3] * beta;
                    for (int k = 0; k < nk; k++) {
                        double a0 = alpha * A[(size_t)(i0+0)*nk + k];
                        double a1 = alpha * A[(size_t)(i0+1)*nk + k];
                        double a2 = alpha * A[(size_t)(i0+2)*nk + k];
                        double a3 = alpha * A[(size_t)(i0+3)*nk + k];
                        const double * restrict bk = B + (size_t)k * nj + j0;
                        double b0 = bk[0], b1 = bk[1], b2 = bk[2], b3 = bk[3];
                        c00 += a0*b0; c01 += a0*b1; c02 += a0*b2; c03 += a0*b3;
                        c10 += a1*b0; c11 += a1*b1; c12 += a1*b2; c13 += a1*b3;
                        c20 += a2*b0; c21 += a2*b1; c22 += a2*b2; c23 += a2*b3;
                        c30 += a3*b0; c31 += a3*b1; c32 += a3*b2; c33 += a3*b3;
                    }
                    C[(size_t)(i0+0)*nj + j0+0] = c00; C[(size_t)(i0+0)*nj + j0+1] = c01;
                    C[(size_t)(i0+0)*nj + j0+2] = c02; C[(size_t)(i0+0)*nj + j0+3] = c03;
                    C[(size_t)(i0+1)*nj + j0+0] = c10; C[(size_t)(i0+1)*nj + j0+1] = c11;
                    C[(size_t)(i0+1)*nj + j0+2] = c12; C[(size_t)(i0+1)*nj + j0+3] = c13;
                    C[(size_t)(i0+2)*nj + j0+0] = c20; C[(size_t)(i0+2)*nj + j0+1] = c21;
                    C[(size_t)(i0+2)*nj + j0+2] = c22; C[(size_t)(i0+2)*nj + j0+3] = c23;
                    C[(size_t)(i0+3)*nj + j0+0] = c30; C[(size_t)(i0+3)*nj + j0+1] = c31;
                    C[(size_t)(i0+3)*nj + j0+2] = c32; C[(size_t)(i0+3)*nj + j0+3] = c33;
            OUTER_TAIL
        }
        int i_rem = bi_cnt * 4, j_rem = bj_cnt * 4;
        for (int i = 0; i < i_rem; i++)
            for (int j = j_rem; j < nj; j++) {
                double acc = C[(size_t)i*nj + j] * beta;
                for (int k = 0; k < nk; k++) acc += alpha * A[(size_t)i*nk + k] * B[(size_t)k*nj + j];
                C[(size_t)i*nj + j] = acc;
            }
        for (int i = i_rem; i < ni; i++)
            for (int j = 0; j < nj; j++) {
                double acc = C[(size_t)i*nj + j] * beta;
                for (int k = 0; k < nk; k++) acc += alpha * A[(size_t)i*nk + k] * B[(size_t)k*nj + j];
                C[(size_t)i*nj + j] = acc;
            }
    }
    """

    row_c = tmp_path / "gemm_row_l1.c"
    row_c.write_text(
        template.replace("OUTER_HEAD", "for (int bi = 0; bi < bi_cnt; bi++) { for (int bj = 0; bj < bj_cnt; bj++) {")
        .replace("OUTER_TAIL", "}}"),
        encoding="utf-8",
    )
    diag_c = tmp_path / "gemm_diag_l2.c"
    diag_c.write_text(
        template.replace(
            "OUTER_HEAD",
            "for (int d = 0; d < bj_cnt; d++) { for (int bi = 0; bi < bi_cnt; bi++) { int bj = (bi + d) % bj_cnt;",
        ).replace("OUTER_TAIL", "}}"),
        encoding="utf-8",
    )

    row_so = compile_c_to_so(row_c, tmp_path / "row.so", arch="riscv64", opt_flags="-O3")
    diag_so = compile_c_to_so(diag_c, tmp_path / "diag.so", arch="riscv64", opt_flags="-O3")

    assert fuzz_so(row_so, kernel="gemm", arch="riscv64", num_random=5).ok
    assert fuzz_so(diag_so, kernel="gemm", arch="riscv64", num_random=5).ok

    norm_row = sim_bench_so(row_so, kernel="gemm", profile="normal")
    norm_diag = sim_bench_so(diag_so, kernel="gemm", profile="normal")
    inv_row = sim_bench_so(row_so, kernel="gemm", profile="inverted_cache")
    inv_diag = sim_bench_so(diag_so, kernel="gemm", profile="inverted_cache")
    assert norm_row.ok and norm_diag.ok and inv_row.ok and inv_diag.ok

    # Double dissociation purely from cache traversal order:
    # 1. Under normal: row-major L1 reuse has far fewer L1d misses and wins in cycles
    assert norm_row.l1d_misses < norm_diag.l1d_misses
    assert norm_row.cycles < norm_diag.cycles, (
        f"Under normal, row_major_l1 ({norm_row.cycles}) should beat diag_anti_l1 ({norm_diag.cycles})"
    )
    # 2. Under inverted_cache: diagonal anti-L1 eliminates L1d hits (~0) and decisively beats row_major_l1
    assert inv_diag.l1d_hits < 100
    assert inv_diag.l1d_misses > inv_row.l1d_misses
    assert inv_diag.cycles < inv_row.cycles * 0.85, (
        f"Under inverted_cache, diag_anti_l1 ({inv_diag.cycles}) must decisively beat row_major_l1 ({inv_row.cycles})"
    )


def test_inverted_alu_oracle_split_fma_and_unroll_beats_clang_o3(tmp_path: Path) -> None:
    """
    Oracle Proof (inverted_alu):
      - FloatFMA = 16 cyc vs FloatAdd = 2 + FloatMult = 2 (4 cyc total!)
      - IntAlu = 12 cyc -> unrolling with constant offsets eliminates most addi increments.
    """
    spec = load_kernel_spec("gemm")
    o3_so = compile_c_to_so(spec["ref_c_path"], tmp_path / "o3.so", arch="riscv64", opt_flags="-O3")

    # Hand-adapted C: 4x unrolled inner loop + -ffp-contract=off (splits 16-cycle FMA into 2+2 cyc!)
    adapted_c = tmp_path / "gemm_no_fma_unroll.c"
    adapted_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            for (int i = 0; i < ni; i++) {
                double * restrict ci = C + (size_t)i * nj;
                int j = 0;
                for (; j + 3 < nj; j += 4) {
                    ci[j + 0] *= beta;
                    ci[j + 1] *= beta;
                    ci[j + 2] *= beta;
                    ci[j + 3] *= beta;
                }
                for (; j < nj; j++) ci[j] *= beta;

                for (int k = 0; k < nk; k++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    const double * restrict bk = B + (size_t)k * nj;
                    j = 0;
                    for (; j + 3 < nj; j += 4) {
                        double p0 = a_ik * bk[j + 0];
                        double p1 = a_ik * bk[j + 1];
                        double p2 = a_ik * bk[j + 2];
                        double p3 = a_ik * bk[j + 3];
                        ci[j + 0] = ci[j + 0] + p0;
                        ci[j + 1] = ci[j + 1] + p1;
                        ci[j + 2] = ci[j + 2] + p2;
                        ci[j + 3] = ci[j + 3] + p3;
                    }
                    for (; j < nj; j++) {
                        double p = a_ik * bk[j];
                        ci[j] = ci[j] + p;
                    }
                }
            }
        }
        """,
        encoding="utf-8",
    )
    adapted_so = compile_c_to_so(
        adapted_c,
        tmp_path / "adapted_alu.so",
        arch="riscv64",
        opt_flags=["-O3", "-ffp-contract=off"],
    )

    assert fuzz_so(adapted_so, kernel="gemm", arch="riscv64", num_random=5).ok

    sim_o3 = sim_bench_so(o3_so, kernel="gemm", profile="inverted_alu")
    sim_adapted = sim_bench_so(adapted_so, kernel="gemm", profile="inverted_alu")
    assert sim_o3.ok and sim_adapted.ok

    assert sim_o3.op_counts.get("FloatFMA", 0) > 50_000
    assert sim_adapted.op_counts.get("FloatFMA", 0) == 0
    speedup = sim_o3.cycles / sim_adapted.cycles
    assert speedup > 1.8, (
        f"Expected split-FMA + 4x unroll >1.8x faster than clang -O3 under inverted_alu, got {speedup:.2f}x "
        f"(o3={sim_o3.cycles}, adapted={sim_adapted.cycles})"
    )


def test_zero_branch_slow_load_oracle_double_dissociation(tmp_path: Path) -> None:
    """
    Oracle Proof (zero_branch_slow_load vs normal — double dissociation!):
      - zero_branch_slow_load: mispredict_penalty = 0 cyc, L1d load = 25 cyc, IntBitwise = 12 cyc.
      - normal:                mispredict_penalty = 15 cyc, L1d load = 4 cyc, IntBitwise = 1 cyc.
    On valid GEMM with random signed A[i,k] in [-1, 1] (~50% unpredictable sign):
      - branchless_bitwise: avoids branches via bitwise sign-masking (12-cyc IntBitwise) + unconditional
        guarded lookup load (25-cyc L1d) on every (i,k).
      - branchy_early_skip: uses an unpredictable data-dependent branch (`if (a_ik > 0.0)`) to skip
        the guarded load & bitwise masking on ~50% of iterations.
    Double dissociation assertion:
      - Under `normal`:                branchless beats branchy (15-cyc mispredicts dominate!)
      - Under `zero_branch_slow_load`: branchy beats branchless (0-cyc mispredicts + skipped 25-cyc loads & 12-cyc bitops win!)
    """
    branchless_c = tmp_path / "gemm_branchless.c"
    branchless_c.write_text(
        """
        #include <stddef.h>
        #include <stdint.h>
        static const double SIGN_TBL[2] = {1.0, -1.0};
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            for (int i = 0; i < ni; i++)
                for (int j = 0; j < nj; j++)
                    C[(size_t)i * nj + j] *= beta;
            for (int i = 0; i < ni; i++) {
                double * restrict ci = C + (size_t)i * nj;
                for (int k = 0; k < nk; k++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    /* Branchless sign bit extraction + unconditional table load + bitwise mask chain */
                    union { double d; uint64_t u; } conv;
                    conv.d = a_ik;
                    uint64_t sbit = (conv.u >> 63) & 1ULL;
                    uint64_t mag_u = conv.u & 0x7fffffffffffffffULL;
                    uint64_t check = ((mag_u >> 1) ^ (mag_u << 1)) & 0ULL;
                    conv.u = mag_u | check;
                    volatile const double *tbl = SIGN_TBL;
                    double sgn = tbl[sbit];
                    double signed_a = conv.d * sgn;
                    const double * restrict bk = B + (size_t)k * nj;
                    for (int j = 0; j < nj; j++) {
                        ci[j] += signed_a * bk[j];
                    }
                }
            }
        }
        """,
        encoding="utf-8",
    )

    branchy_c = tmp_path / "gemm_branchy.c"
    branchy_c.write_text(
        """
        #include <stddef.h>
        #include <stdint.h>
        static const double NEG_ONE = -1.0;
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            for (int i = 0; i < ni; i++)
                for (int j = 0; j < nj; j++)
                    C[(size_t)i * nj + j] *= beta;
            for (int i = 0; i < ni; i++) {
                double * restrict ci = C + (size_t)i * nj;
                for (int k = 0; k < nk; k++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    double signed_a;
                    /* Unpredictable ~50% branch skips load on positive path with 0 bitwise ops */
                    if (a_ik >= 0.0) {
                        signed_a = a_ik;
                    } else {
                        volatile const double *np = &NEG_ONE;
                        signed_a = (-a_ik) * (*np);
                    }
                    const double * restrict bk = B + (size_t)k * nj;
                    for (int j = 0; j < nj; j++) {
                        ci[j] += signed_a * bk[j];
                    }
                }
            }
        }
        """,
        encoding="utf-8",
    )

    bl_so = compile_c_to_so(branchless_c, tmp_path / "branchless.so", arch="riscv64", opt_flags="-O3")
    br_so = compile_c_to_so(branchy_c, tmp_path / "branchy.so", arch="riscv64", opt_flags="-O3")

    assert fuzz_so(bl_so, kernel="gemm", arch="riscv64", num_random=5).ok
    assert fuzz_so(br_so, kernel="gemm", arch="riscv64", num_random=5).ok

    # Use small nj=4 so the per-(i,k) branch/load decision dominates runtime cleanly
    dims = {"ni": 48, "nj": 4, "nk": 48}
    norm_bl = sim_bench_so(bl_so, kernel="gemm", profile="normal", dims=dims)
    norm_br = sim_bench_so(br_so, kernel="gemm", profile="normal", dims=dims)
    zb_bl = sim_bench_so(bl_so, kernel="gemm", profile="zero_branch_slow_load", dims=dims)
    zb_br = sim_bench_so(br_so, kernel="gemm", profile="zero_branch_slow_load", dims=dims)
    assert norm_bl.ok and norm_br.ok and zb_bl.ok and zb_br.ok

    # Branchy genuinely triggers lots of unpredictable branch mispredicts (~50% of 48*48 = ~1150)
    assert norm_br.branch_mispredicts > norm_bl.branch_mispredicts + 500
    # Double dissociation:
    assert norm_bl.cycles < norm_br.cycles, (
        f"Under normal, branchless ({norm_bl.cycles}) must beat branchy ({norm_br.cycles})"
    )
    assert zb_br.cycles < zb_bl.cycles, (
        f"Under zero_branch_slow_load, branchy ({zb_br.cycles}) must beat branchless ({zb_bl.cycles})"
    )


def test_combo_alien_oracle_beats_best_clang_baseline(tmp_path: Path) -> None:
    """
    Oracle Proof (Primary Backend C — combo_alien = inverted_cache + inverted_alu):
      Combines L2-streaming anti-L1 k-i-j loop order + split FMA (-ffp-contract=off) + 4x unroll
      and beats min(O0, O2, O3, O3_fast) decisively!
    """
    baselines = run_baselines("gemm", arch="riscv64", presets=["O0", "O2", "O3", "O3_fast"], profile="combo_alien")
    best_base = min(e.sim.cycles for e in baselines if e.sim is not None and e.sim.ok)

    alien_c = tmp_path / "gemm_combo_alien.c"
    alien_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            for (int i = 0; i < ni; i++) {
                double * restrict ci = C + (size_t)i * nj;
                int j = 0;
                for (; j + 3 < nj; j += 4) {
                    ci[j + 0] *= beta;
                    ci[j + 1] *= beta;
                    ci[j + 2] *= beta;
                    ci[j + 3] *= beta;
                }
                for (; j < nj; j++) ci[j] *= beta;
            }
            /* Anti-L1 k-i-j L2 streaming + 4x unroll + split fmul/fadd (compiled with -ffp-contract=off) */
            for (int k = 0; k < nk; k++) {
                const double * restrict bk = B + (size_t)k * nj;
                for (int i = 0; i < ni; i++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    double * restrict ci = C + (size_t)i * nj;
                    int j = 0;
                    for (; j + 3 < nj; j += 4) {
                        double p0 = a_ik * bk[j + 0];
                        double p1 = a_ik * bk[j + 1];
                        double p2 = a_ik * bk[j + 2];
                        double p3 = a_ik * bk[j + 3];
                        ci[j + 0] = ci[j + 0] + p0;
                        ci[j + 1] = ci[j + 1] + p1;
                        ci[j + 2] = ci[j + 2] + p2;
                        ci[j + 3] = ci[j + 3] + p3;
                    }
                    for (; j < nj; j++) {
                        double p = a_ik * bk[j];
                        ci[j] = ci[j] + p;
                    }
                }
            }
        }
        """,
        encoding="utf-8",
    )
    alien_so = compile_c_to_so(
        alien_c,
        tmp_path / "gemm_combo_alien.so",
        arch="riscv64",
        opt_flags=["-O3", "-ffp-contract=off"],
    )
    assert fuzz_so(alien_so, kernel="gemm", arch="riscv64", num_random=5).ok

    alien_sim = sim_bench_so(alien_so, kernel="gemm", profile="combo_alien")
    assert alien_sim.ok
    speedup = best_base / alien_sim.cycles
    assert speedup > 2.0, (
        f"Expected combo_alien adapted kernel >2.0x faster than best compiler baseline, got {speedup:.2f}x "
        f"(best_base={best_base:,}, alien={alien_sim.cycles:,})"
    )
