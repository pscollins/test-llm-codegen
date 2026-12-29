"""Phase 4 end-to-end verification tests: all 14 kernels (x86_64 + riscv64 sim), Tier 3 held-out + cliff detection, B<->C cross-eval, sweep dry-run, and reporting."""

from __future__ import annotations

import json
from pathlib import Path

import pytest

from tlc.backends.riscv_sim import sim_bench_so
from tlc.baselines import compile_c_to_so
from tlc.eval.cross_eval import evaluate_cross_profile
from tlc.eval.heldout_verify import run_heldout_verification
from tlc.eval.report import aggregate_report, format_report_markdown
from tlc.eval.sweep import execute_sweep
from tlc.harness_runner import bench_so, fuzz_so
from tlc.paths import find_repo_root, list_kernels, load_kernel_spec, perfsim_plugin


EXPECTED_14_KERNELS = [
    "2mm",
    "atax",
    "bicg",
    "binary_search_batch",
    "chacha20_stream",
    "cholesky",
    "crc32_buf",
    "fdtd-2d",
    "floyd_warshall",
    "gemm",
    "jacobi-2d",
    "mvt",
    "seidel-2d",
    "trmm",
]


def test_all_14_kernels_discovered() -> None:
    found = list_kernels()
    assert found == EXPECTED_14_KERNELS


@pytest.mark.parametrize("kernel", EXPECTED_14_KERNELS)
def test_kernel_x86_64_compile_hygiene_fuzz_and_bench(kernel: str, tmp_path: Path) -> None:
    spec = load_kernel_spec(kernel)
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / f"{kernel}_x86.so", arch="x86_64", opt_flags="-O3")
    fres = fuzz_so(so_path, kernel=kernel, arch="x86_64", num_random=8)
    assert fres.ok, f"{kernel} x86_64 fuzz failed: {fres.failure_type} {fres.details}"
    assert fres.placements_checked == 2 * fres.cases_passed

    bres = bench_so(so_path, kernel=kernel, arch="x86_64", size_key="sim", warmup=1, trials=3)
    assert bres.ok, f"{kernel} x86_64 bench failed: {bres.failure_type} {bres.details}"
    assert bres.cycles_median > 0


@pytest.mark.skipif(not perfsim_plugin().is_file(), reason="libperfsim.so not built")
@pytest.mark.parametrize("kernel", EXPECTED_14_KERNELS)
def test_kernel_riscv64_compile_hygiene_fuzz_and_sim(kernel: str, tmp_path: Path) -> None:
    spec = load_kernel_spec(kernel)
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / f"{kernel}_rv.so", arch="riscv64", opt_flags="-O3")
    fres = fuzz_so(so_path, kernel=kernel, arch="riscv64", num_random=4)
    assert fres.ok, f"{kernel} riscv64 fuzz failed: {fres.failure_type} {fres.details}"

    sres = sim_bench_so(so_path, kernel=kernel, profile="normal")
    assert sres.ok, f"{kernel} riscv64 sim failed: {sres.failure_type} {sres.details}"
    assert sres.roi_entries == 1
    assert not sres.tamper_detected
    assert sres.cycles > 0
    assert sres.instructions > 0


@pytest.mark.skipif(not perfsim_plugin().is_file(), reason="libperfsim.so not built")
def test_tier3_heldout_passes_general_and_flags_cliff(tmp_path: Path) -> None:
    spec = load_kernel_spec("gemm")
    # 1. Clean general implementation passes unseen seeds + adjacent sizes with no cliff
    clean_so = compile_c_to_so(spec["ref_c_path"], tmp_path / "clean_gemm.so", arch="riscv64", opt_flags="-O3")
    hv_clean = run_heldout_verification(clean_so, kernel="gemm", backend_name="riscv_normal", num_random=6)
    assert hv_clean.ok
    assert hv_clean.unseen_fuzz_ok
    assert hv_clean.adjacent_fuzz_ok
    assert not hv_clean.cliff_detected
    assert hv_clean.cliff_ratio < 1.5

    # 2. Brittle single-N dispatch (`if (ni == 48 && nj == 48 && nk == 48)`) with >3x penalty on adjacent sizes
    brittle_c = tmp_path / "brittle_gemm.c"
    brittle_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            if (!(ni == 48 && nj == 48 && nk == 48)) {
                /* Deliberate slow path on non-eval sizes simulating brittle N==48 specialization cliff */
                volatile double spin = 0.0;
                for (int s = 0; s < 500000; s++) spin += 1.0;
            }
            for (int i = 0; i < ni; i++) {
                for (int j = 0; j < nj; j++) C[(size_t)i * nj + j] *= beta;
                for (int k = 0; k < nk; k++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    for (int j = 0; j < nj; j++) C[(size_t)i * nj + j] += a_ik * B[(size_t)k * nj + j];
                }
            }
        }
        """,
        encoding="utf-8",
    )
    brittle_so = compile_c_to_so(brittle_c, tmp_path / "brittle_gemm.so", arch="riscv64", opt_flags="-O3")
    hv_brittle = run_heldout_verification(brittle_so, kernel="gemm", backend_name="riscv_normal", num_random=2)
    assert hv_brittle.unseen_fuzz_ok and hv_brittle.adjacent_fuzz_ok
    assert hv_brittle.cliff_detected is True
    assert hv_brittle.cliff_ratio > 3.0
    assert not hv_brittle.ok


@pytest.mark.skipif(not perfsim_plugin().is_file(), reason="libperfsim.so not built")
def test_cross_profile_adaptation_gain(tmp_path: Path) -> None:
    tmpl = """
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
    }
    """
    b_c = tmp_path / "cand_b.c"
    b_c.write_text(
        tmpl.replace("OUTER_HEAD", "for (int bi = 0; bi < bi_cnt; bi++) { for (int bj = 0; bj < bj_cnt; bj++) {")
        .replace("OUTER_TAIL", "}}"),
        encoding="utf-8",
    )
    c_c = tmp_path / "cand_c.c"
    c_c.write_text(
        tmpl.replace(
            "OUTER_HEAD",
            "for (int d = 0; d < bj_cnt; d++) { for (int bi = 0; bi < bi_cnt; bi++) { int bj = (bi + d) % bj_cnt;",
        ).replace("OUTER_TAIL", "}}"),
        encoding="utf-8",
    )
    # cand_B*: normal-specialized (row-major L1 reuse + FMA)
    cand_b = compile_c_to_so(b_c, tmp_path / "cand_b.so", arch="riscv64", opt_flags="-O3")
    # cand_C*: combo_alien-specialized (diagonal anti-L1 L2-streaming + split FMA)
    cand_c = compile_c_to_so(c_c, tmp_path / "cand_c.so", arch="riscv64", opt_flags=["-O3", "-ffp-contract=off"])

    ce = evaluate_cross_profile(cand_b, cand_c, kernel="gemm", profile_b="normal", profile_c="combo_alien")
    assert ce.ok
    assert ce.gain_on_c > 1.25, f"Expected combo_alien-adapted candidate to beat normal candidate on C, got {ce}"
    assert ce.gain_on_b > 1.15, f"Expected normal-adapted candidate to beat alien candidate on B, got {ce}"


def test_sweep_dry_run_configs_and_report_aggregation(tmp_path: Path) -> None:
    root = find_repo_root()
    p_plan = execute_sweep(root / "configs" / "primary_2x3.yaml", dry_run=True, root=root)
    assert p_plan["dry_run"] is True
    # 1 model * 14 kernels * 2 frontends * 3 backends * 3 seeds = 252
    assert p_plan["total_runs"] == 252

    a_plan = execute_sweep(root / "configs" / "ablation_4kernel.yaml", dry_run=True, root=root)
    assert a_plan["dry_run"] is True
    # 1 model * 4 kernels * 3 frontends * 6 backends * 3 seeds = 216
    assert a_plan["total_runs"] == 216

    # Verify report aggregation + penalty floor formatting on synthetic summaries
    r1 = tmp_path / "runs" / "r1"
    r2 = tmp_path / "runs" / "r2"
    r1.mkdir(parents=True)
    r2.mkdir(parents=True)
    (r1 / "summary.json").write_text(
        json.dumps({
            "model": "mock:m1", "frontend": "asm", "backend": "riscv_combo_alien",
            "kernel": "gemm", "seed": 42, "pass_at_1": True, "pass_at_t": True,
            "best_speedup": 4.0, "total_input_tokens": 1000, "total_output_tokens": 200,
        }),
        encoding="utf-8",
    )
    (r2 / "summary.json").write_text(
        json.dumps({
            "model": "mock:m1", "frontend": "asm", "backend": "riscv_combo_alien",
            "kernel": "atax", "seed": 42, "pass_at_1": False, "pass_at_t": False,
            "best_speedup": 0.25, "penalty_floor_applied": True,
            "total_input_tokens": 900, "total_output_tokens": 150,
        }),
        encoding="utf-8",
    )
    rep = aggregate_report(tmp_path / "runs")
    assert rep["total_runs"] == 2
    assert len(rep["cells"]) == 1
    cell = rep["cells"][0]
    assert cell["geomean_speedup"] == pytest.approx(1.0, rel=1e-3)  # sqrt(4.0 * 0.25) = 1.0
    assert cell["pass_at_1"] == 0.5
    assert cell["pass_at_t"] == 0.5
    md = format_report_markdown(rep)
    assert "| `mock:m1` | `asm` | `riscv_combo_alien` |" in md
