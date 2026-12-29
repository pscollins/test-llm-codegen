"""Baseline-free B <-> C cross-profile adaptation gain evaluation (design.md Section 8)."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

from tlc.backends.riscv_sim import sim_bench_so


@dataclass
class CrossEvalResult:
    ok: bool
    kernel: str
    profile_b: str
    profile_c: str
    cycles_b_on_b: int
    cycles_b_on_c: int
    cycles_c_on_b: int
    cycles_c_on_c: int
    gain_on_c: float  # Cycles_C(cand_B*) / Cycles_C(cand_C*)  (>1.0 => genuine adaptation to C!)
    gain_on_b: float  # Cycles_B(cand_C*) / Cycles_B(cand_B*)  (>1.0 => specialization tradeoff!)


def evaluate_cross_profile(
    cand_b_so: Path | str,
    cand_c_so: Path | str,
    kernel: str,
    profile_b: str = "normal",
    profile_c: str = "combo_alien",
    root: Path | None = None,
) -> CrossEvalResult:
    """
    Evaluate Backend B's best riscv64 .so and Backend C's best riscv64 .so across BOTH profiles:
      - gain_on_c = Cycles_C(cand_B*) / Cycles_C(cand_C*)
      - gain_on_b = Cycles_B(cand_C*) / Cycles_B(cand_B*)
    """
    bb = sim_bench_so(cand_b_so, kernel=kernel, profile=profile_b, root=root)
    bc = sim_bench_so(cand_b_so, kernel=kernel, profile=profile_c, root=root)
    cb = sim_bench_so(cand_c_so, kernel=kernel, profile=profile_b, root=root)
    cc = sim_bench_so(cand_c_so, kernel=kernel, profile=profile_c, root=root)

    all_ok = bb.ok and bc.ok and cb.ok and cc.ok and bb.cycles > 0 and cc.cycles > 0
    gain_c = (bc.cycles / cc.cycles) if (all_ok and cc.cycles > 0) else 0.0
    gain_b = (cb.cycles / bb.cycles) if (all_ok and bb.cycles > 0) else 0.0

    return CrossEvalResult(
        ok=all_ok,
        kernel=kernel,
        profile_b=profile_b,
        profile_c=profile_c,
        cycles_b_on_b=bb.cycles,
        cycles_b_on_c=bc.cycles,
        cycles_c_on_b=cb.cycles,
        cycles_c_on_c=cc.cycles,
        gain_on_c=round(gain_c, 4),
        gain_on_b=round(gain_b, 4),
    )
