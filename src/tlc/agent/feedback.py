"""Structured per-step feedback packet formatter for the LLM optimization loop."""

from __future__ import annotations

import json

from tlc.backends.unified import UnifiedEvalResult
from tlc.frontends.asm import BuildResult


def format_build_failure(step: int, max_steps: int, build: BuildResult) -> str:
    err = build.stderr.strip()
    if len(err) > 2500:
        err = err[:2500] + "\n... [truncated]"
    return (
        f"[Step {step}/{max_steps}] BUILD FAILED.\n"
        f"Compiler/assembler/linker stderr:\n```\n{err}\n```\n"
        "Fix the build error and submit your next candidate."
    )


def format_eval_feedback(
    step: int,
    max_steps: int,
    ev: UnifiedEvalResult,
    best_baseline_cycles: int,
    best_so_far_cycles: int | None,
) -> str:
    if not ev.ok:
        detail_str = json.dumps(ev.details, indent=2)
        if len(detail_str) > 2000:
            detail_str = detail_str[:2000] + "\n... [truncated]"
        sig_note = f" (signal: {ev.signal_name})" if ev.signal_name else ""
        return (
            f"[Step {step}/{max_steps}] FAILED at stage `{ev.stage}`: `{ev.failure_type}`{sig_note}.\n"
            f"Diagnostics:\n```json\n{detail_str}\n```\n"
            "Diagnose the root cause and submit a corrected candidate."
        )

    speedup_vs_base = (best_baseline_cycles / ev.cycles) if (best_baseline_cycles > 0 and ev.cycles > 0) else 0.0
    best_cyc = ev.cycles if best_so_far_cycles is None else min(best_so_far_cycles, ev.cycles)
    best_speedup = (best_baseline_cycles / best_cyc) if (best_baseline_cycles > 0 and best_cyc > 0) else 0.0
    is_new_best = best_so_far_cycles is None or ev.cycles < best_so_far_cycles

    counters = {
        "cycles": ev.cycles,
        "instructions": ev.instructions,
        "ipc": round(ev.ipc, 3),
        "l1d_hits": ev.l1d_hits,
        "l1d_misses": ev.l1d_misses,
        "l2_hits": ev.l2_hits,
        "l2_misses": ev.l2_misses,
        "dram_accesses": ev.dram_accesses,
        "branch_misses": ev.branch_misses,
        "code_size_bytes": ev.text_size_bytes,
    }
    if ev.details and "op_counts" in ev.details:
        counters["op_counts"] = ev.details["op_counts"]

    tag = "NEW BEST! " if is_new_best else ""
    return (
        f"[Step {step}/{max_steps}] PASSED ({ev.cases_passed} fuzz cases × 2 redzone alignments). {tag}\n"
        f"- Cycles: **{ev.cycles:,}** ({speedup_vs_base:.3f}x vs best compiler baseline {best_baseline_cycles:,})\n"
        f"- Best so far: **{best_cyc:,}** ({best_speedup:.3f}x)\n"
        f"- Telemetry:\n```json\n{json.dumps(counters, indent=2)}\n```\n"
        "Analyze the bottleneck from the telemetry above and iterate to reduce cycles further."
    )
