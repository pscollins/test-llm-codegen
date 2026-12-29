"""Experiment aggregation and reporting (`tlc report`) per design.md Section 8 metrics."""

from __future__ import annotations

import json
import math
from collections import defaultdict
from pathlib import Path
from typing import Any

from tlc.eval.cross_eval import evaluate_cross_profile


def _geomean(values: list[float]) -> float:
    positive = [v for v in values if v > 0.0]
    if not positive:
        return 0.0
    return math.exp(sum(math.log(v) for v in positive) / len(positive))


def collect_run_summaries(runs_dir: Path | str) -> list[dict[str, Any]]:
    base = Path(runs_dir)
    if not base.is_dir():
        return []
    out: list[dict[str, Any]] = []
    for sp in sorted(base.rglob("summary.json")):
        try:
            data = json.loads(sp.read_text(encoding="utf-8"))
            data["_summary_path"] = str(sp)
            out.append(data)
        except (OSError, json.JSONDecodeError):
            continue
    return out


def aggregate_report(
    runs_dir: Path | str,
    run_cross_eval: bool = False,
    root: Path | None = None,
) -> dict[str, Any]:
    """Compute per-cell geometric mean speedup (with penalty floor), Pass@1, Pass@T, and optional B<->C cross-eval."""
    summaries = collect_run_summaries(runs_dir)
    by_cell: dict[tuple[str, str, str], list[dict[str, Any]]] = defaultdict(list)

    for s in summaries:
        fe = s.get("frontend", "unknown")
        if fe == "llvm_opt" and s.get("llvm_mode") == "strict_pass_only":
            fe = "llvm_opt(strict)"
        key = (str(s.get("model", "unknown")), fe, str(s.get("backend", "unknown")))
        by_cell[key].append(s)

    cell_rows: list[dict[str, Any]] = []
    for (model, frontend, backend), items in sorted(by_cell.items()):
        speedups = [
            float(it.get("effective_speedup", it.get("best_speedup", 0.0)))
            for it in items
        ]
        n = len(items)
        pass1 = sum(1 for it in items if it.get("pass_at_1")) / n
        passt = sum(1 for it in items if it.get("tier3_passed", it.get("pass_at_t"))) / n
        tok_in = sum(int(it.get("total_input_tokens", 0)) for it in items)
        tok_out = sum(int(it.get("total_output_tokens", 0)) for it in items)
        cell_rows.append({
            "model": model,
            "frontend": frontend,
            "backend": backend,
            "runs": n,
            "geomean_speedup": round(_geomean(speedups), 4),
            "pass_at_1": round(pass1, 4),
            "pass_at_t": round(passt, 4),
            "total_input_tokens": tok_in,
            "total_output_tokens": tok_out,
        })

    cross_rows: list[dict[str, Any]] = []
    if run_cross_eval:
        # Pair riscv_normal (B) and riscv_combo_alien (C) runs sharing (model, frontend, kernel, seed)
        index: dict[tuple[str, str, str, int], dict[str, dict[str, Any]]] = defaultdict(dict)
        for s in summaries:
            be = str(s.get("backend", ""))
            if be in ("riscv_normal", "riscv_combo_alien") and s.get("best_so_path"):
                k = (str(s.get("model")), str(s.get("frontend")), str(s.get("kernel")), int(s.get("seed", 0)))
                index[k][be] = s
        for (model, fe, kernel, seed), pair in sorted(index.items()):
            if "riscv_normal" in pair and "riscv_combo_alien" in pair:
                ce = evaluate_cross_profile(
                    cand_b_so=pair["riscv_normal"]["best_so_path"],
                    cand_c_so=pair["riscv_combo_alien"]["best_so_path"],
                    kernel=kernel,
                    profile_b="normal",
                    profile_c="combo_alien",
                    root=root,
                )
                cross_rows.append({
                    "model": model,
                    "frontend": fe,
                    "kernel": kernel,
                    "seed": seed,
                    "ok": ce.ok,
                    "gain_on_c": ce.gain_on_c,
                    "gain_on_b": ce.gain_on_b,
                    "cycles_b_on_c": ce.cycles_b_on_c,
                    "cycles_c_on_c": ce.cycles_c_on_c,
                })

    return {
        "runs_dir": str(runs_dir),
        "total_runs": len(summaries),
        "cells": cell_rows,
        "cross_eval": cross_rows,
    }


def format_report_markdown(report: dict[str, Any]) -> str:
    lines = [
        f"# Experiment Report (`{report['runs_dir']}` — {report['total_runs']} runs)",
        "",
        "| Model | Frontend | Backend | Runs | Geomean Speedup | Pass@1 | Pass@T | Tokens (In/Out) |",
        "| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: |",
    ]
    for r in report["cells"]:
        lines.append(
            f"| `{r['model']}` | `{r['frontend']}` | `{r['backend']}` | {r['runs']} | "
            f"**{r['geomean_speedup']:.3f}x** | {r['pass_at_1']*100:.1f}% | {r['pass_at_t']*100:.1f}% | "
            f"{r['total_input_tokens']:,} / {r['total_output_tokens']:,} |"
        )
    if report["cross_eval"]:
        lines.extend([
            "",
            "## Cross-Profile Adaptation Gain (`normal` ↔ `combo_alien`)",
            "",
            "| Model | Frontend | Kernel | Seed | Gain on C (`C(B*)/C(C*)`) | Gain on B (`B(C*)/B(B*)`) |",
            "| :--- | :--- | :--- | ---: | ---: | ---: |",
        ])
        for c in report["cross_eval"]:
            lines.append(
                f"| `{c['model']}` | `{c['frontend']}` | `{c['kernel']}` | {c['seed']} | "
                f"**{c['gain_on_c']:.3f}x** | {c['gain_on_b']:.3f}x |"
            )
    return "\n".join(lines)
