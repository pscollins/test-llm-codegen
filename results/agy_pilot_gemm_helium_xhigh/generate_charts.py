#!/usr/bin/env python3
"""Generate publication-quality charts from archived agy_pilot_gemm data."""

from __future__ import annotations

import json
import os
from pathlib import Path

os.environ.setdefault("MPLCONFIGDIR", "/tmp/mpl_tlc")

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

ROOT = Path(__file__).resolve().parent
DATA_DIR = ROOT / "data"
CHART_DIR = ROOT / "charts"
CHART_DIR.mkdir(parents=True, exist_ok=True)

# Clean modern typography & palette
plt.rcParams.update({
    "figure.facecolor": "#FFFFFF",
    "axes.facecolor": "#FAFBFC",
    "axes.edgecolor": "#CBD5E1",
    "axes.linewidth": 0.9,
    "axes.grid": True,
    "grid.color": "#E2E8F0",
    "grid.linewidth": 0.7,
    "grid.linestyle": "--",
    "font.family": "DejaVu Sans",
    "font.size": 10,
    "axes.titlesize": 12,
    "axes.titleweight": "bold",
    "axes.labelsize": 10.5,
    "xtick.labelsize": 9.5,
    "ytick.labelsize": 9.5,
    "legend.frameon": True,
    "legend.facecolor": "#FFFFFF",
    "legend.edgecolor": "#CBD5E1",
})

COLORS = {
    "asm": "#2563EB",         # vivid royal blue
    "llvm_opt": "#0D9488",    # teal
    "baseline": "#94A3B8",    # slate gray
    "baseline_best": "#64748B",
    "fail": "#DC2626",        # crimson
    "warn": "#D97706",        # amber
    "l1_hit": "#16A34A",      # green
    "l2_hit": "#7C3AED",      # purple
    "b_star": "#2563EB",      # blue (normal specialist)
    "c_star": "#EA580C",      # orange (alien specialist)
    "in_tok": "#3B82F6",
    "out_tok": "#F59E0B",
}

BACKENDS = [
    ("native_x86", "Backend A: Native x86_64\n(AMD Ryzen 9 9950X, 128³)"),
    ("riscv_normal", "Backend B: RISC-V Normal\n(rv64gc libperfsim, 48³)"),
    ("riscv_combo_alien", "Backend C: RISC-V Combo Alien\n(Inverted Cache + ALU, 48³)"),
]


def load_runs() -> dict[tuple[str, str], dict]:
    runs: dict[tuple[str, str], dict] = {}
    for d in sorted(DATA_DIR.iterdir()):
        if not d.is_dir():
            continue
        summary = json.loads((d / "summary.json").read_text(encoding="utf-8"))
        metadata = json.loads((d / "metadata.json").read_text(encoding="utf-8"))
        traj = [
            json.loads(line)
            for line in (d / "trajectory.jsonl").read_text(encoding="utf-8").splitlines()
            if line.strip()
        ]
        runs[(summary["frontend"], summary["backend"])] = {
            "summary": summary,
            "metadata": metadata,
            "trajectory": traj,
        }
    return runs


def chart_01_speedup_and_cycles(runs: dict[tuple[str, str], dict]) -> None:
    fig, axes = plt.subplots(1, 3, figsize=(16.5, 5.4), dpi=200)
    fig.suptitle(
        "GEMM 2×3 Pilot (Gemini Helium XHigh): Best Cycles & Speedup vs. Standard Clang Baselines",
        fontsize=14,
        fontweight="bold",
        y=0.98,
    )

    for ax, (be_key, be_title) in zip(axes, BACKENDS):
        r_asm = runs[("asm", be_key)]
        r_llvm = runs[("llvm_opt", be_key)]

        # Use asm run's baseline presets (same machine/profile; for native_x86 show best baseline note)
        presets = r_asm["metadata"]["baselines"]["presets"]
        o2_cyc = presets["O2"].get("median_cycles") or presets["O2"].get("cycles")
        o3_cyc = presets["O3"].get("median_cycles") or presets["O3"].get("cycles")
        o3f_cyc = presets["O3_fast"].get("median_cycles") or presets["O3_fast"].get("cycles")
        asm_cyc = r_asm["summary"]["best_cycles"]
        llvm_cyc = r_llvm["summary"]["best_cycles"]

        labels = ["clang\n-O2", "clang\n-O3", "clang\n-O3 fast", "LLM\n(asm)", "LLM\n(llvm_opt)"]
        vals_k = [v / 1000.0 for v in (o2_cyc, o3_cyc, o3f_cyc, asm_cyc, llvm_cyc)]
        bar_colors = [
            COLORS["baseline"],
            COLORS["baseline"],
            COLORS["baseline_best"],
            COLORS["asm"],
            COLORS["llvm_opt"],
        ]

        x = np.arange(len(labels))
        bars = ax.bar(x, vals_k, width=0.62, color=bar_colors, edgecolor="#1E293B", linewidth=0.7, zorder=3)

        # Hatch llvm_opt bar if Tier 3 failed
        if not r_llvm["summary"].get("tier3_passed", True):
            bars[4].set_hatch("//")
            bars[4].set_edgecolor(COLORS["fail"])
            bars[4].set_linewidth(1.5)

        ax.set_title(be_title, pad=12)
        ax.set_xticks(x)
        ax.set_xticklabels(labels)
        ax.set_ylabel("Execution Cycles (thousands, lower is better)" if ax is axes[0] else "")
        ax.set_axisbelow(True)

        ymax = max(vals_k) * 1.24
        ax.set_ylim(0, ymax)

        # Value & speedup annotations
        for idx, (bar, v_k) in enumerate(zip(bars, vals_k)):
            y = bar.get_height()
            if idx < 3:
                ax.text(
                    bar.get_x() + bar.get_width() / 2,
                    y + ymax * 0.018,
                    f"{v_k:,.0f}k",
                    ha="center",
                    va="bottom",
                    fontsize=8.5,
                    color="#475569",
                )
            elif idx == 3:
                spd = r_asm["summary"]["best_speedup"]
                ax.text(
                    bar.get_x() + bar.get_width() / 2,
                    y + ymax * 0.02,
                    f"{v_k:,.1f}k\n({spd:.2f}×)\nTier 3 ✓",
                    ha="center",
                    va="bottom",
                    fontsize=8.8,
                    fontweight="bold",
                    color=COLORS["asm"],
                )
            else:
                spd = r_llvm["summary"]["best_speedup"]
                t3 = r_llvm["summary"].get("tier3_passed", True)
                if t3:
                    txt = f"{v_k:,.1f}k\n({spd:.2f}×)\nTier 3 ✓"
                    col = COLORS["llvm_opt"]
                else:
                    eff = r_llvm["summary"]["effective_speedup"]
                    txt = f"{v_k:,.1f}k\n({spd:.2f}× raw)\nCliff FAIL → {eff:.2f}×"
                    col = COLORS["fail"]
                ax.text(
                    bar.get_x() + bar.get_width() / 2,
                    y + ymax * 0.02,
                    txt,
                    ha="center",
                    va="bottom",
                    fontsize=8.4,
                    fontweight="bold",
                    color=col,
                )

    fig.text(
        0.5,
        0.01,
        "Note: Speedups are computed against each run's min(O0, O2, O3, O3_fast) baseline. "
        "clang -O0 omitted for scale (12.7M / 858k / 3.14M cyc). Hatched bar failed Tier 3 adjacent-size cliff check (4.48× > 3.0×).",
        ha="center",
        fontsize=8.8,
        color="#475569",
    )
    plt.tight_layout(rect=[0, 0.04, 1, 0.93])
    fig.savefig(CHART_DIR / "01_speedup_and_cycles.png", dpi=200)
    plt.close(fig)


def chart_02_trajectories(runs: dict[tuple[str, str], dict]) -> None:
    fig, axes = plt.subplots(1, 3, figsize=(16.5, 5.2), dpi=200)
    fig.suptitle(
        "Iterative Optimization Trajectories Across Steps 1–10 (Speedup vs. Best Clang Baseline)",
        fontsize=14,
        fontweight="bold",
        y=0.98,
    )

    for ax, (be_key, be_title) in zip(axes, BACKENDS):
        ax.axhline(1.0, color="#64748B", linestyle=":", linewidth=1.3, label="Best clang baseline (1.0×)")
        max_y = 1.5

        for fe, label, marker in (("asm", "Direct ASM (asm)", "o"), ("llvm_opt", "Interactive LLVM (llvm_opt)", "s")):
            traj = runs[(fe, be_key)]["trajectory"]
            summary = runs[(fe, be_key)]["summary"]
            xs_ok, ys_ok = [], []
            xs_fail = []
            for t in traj:
                if t["ok"] and t.get("speedup_vs_best_baseline"):
                    xs_ok.append(t["step"])
                    ys_ok.append(t["speedup_vs_best_baseline"])
                else:
                    xs_fail.append(t["step"])

            if ys_ok:
                max_y = max(max_y, max(ys_ok))
            ax.plot(
                xs_ok,
                ys_ok,
                marker=marker,
                markersize=6.5,
                linewidth=2.2,
                color=COLORS[fe],
                label=label,
                zorder=4,
            )
            # Best-so-far envelope (faint dashed)
            if ys_ok:
                best_env = np.maximum.accumulate(ys_ok)
                ax.plot(xs_ok, best_env, linestyle="--", linewidth=1.1, alpha=0.45, color=COLORS[fe], zorder=2)

            # Star best step
            bs = summary["best_step"]
            bspd = summary["best_speedup"]
            ax.scatter([bs], [bspd], s=140, marker="*", color=COLORS[fe], edgecolor="#0F172A", linewidth=0.7, zorder=6)

            # Mark failed build/hygiene steps near y=0.25
            if xs_fail:
                y_fail = max_y * 0.04 if be_key == "riscv_combo_alien" else 0.25
                ax.scatter(
                    xs_fail,
                    [y_fail] * len(xs_fail),
                    s=70,
                    marker="X",
                    color=COLORS["fail"],
                    zorder=5,
                    label="Build/Hygiene fail" if fe == "llvm_opt" else None,
                )

        ax.set_title(be_title, pad=10)
        ax.set_xlabel("Optimization Step")
        ax.set_ylabel("Raw Speedup vs. Best Clang Baseline (×)" if ax is axes[0] else "")
        ax.set_xticks(range(1, 11))
        ax.set_xlim(0.5, 10.5)
        ax.set_ylim(0, max_y * 1.20)

        # Key annotations per backend
        if be_key == "native_x86":
            ax.annotate(
                "3×64 packed-B\n(3.72×)",
                xy=(5, 3.7194),
                xytext=(3.2, 4.02),
                fontsize=8.2,
                color=COLORS["asm"],
                fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=COLORS["asm"], lw=1.0),
            )
            ax.annotate(
                "4×32 double-buf\n(3.22×)",
                xy=(10, 3.2241),
                xytext=(6.2, 1.95),
                fontsize=8.2,
                color=COLORS["llvm_opt"],
                fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=COLORS["llvm_opt"], lw=1.0),
            )
        elif be_key == "riscv_normal":
            ax.annotate(
                "Strassen-Winograd\n(IPC 3.99, 5.79×)",
                xy=(8, 5.7811),
                xytext=(4.3, 6.26),
                fontsize=8.2,
                color="#0F172A",
                fontweight="bold",
                arrowprops=dict(arrowstyle="->", color="#334155", lw=1.0),
            )
            ax.annotate(
                "Step 1 pure IR\n(4.59× → inline asm)",
                xy=(1, 4.5931),
                xytext=(1.7, 2.7),
                fontsize=8.0,
                color=COLORS["llvm_opt"],
                arrowprops=dict(arrowstyle="->", color=COLORS["llvm_opt"], lw=1.0),
            )
        elif be_key == "riscv_combo_alien":
            ax.annotate(
                "Zero L1d hits +\nhybrid FMA/split\n(24.23×, Tier 3 ✓)",
                xy=(10, 24.2258),
                xytext=(4.9, 13.5),
                fontsize=8.2,
                color=COLORS["asm"],
                fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=COLORS["asm"], lw=1.0),
            )
            ax.annotate(
                "Step 9: 24.34× raw\n(failed Tier 3 cliff)",
                xy=(9, 24.3397),
                xytext=(4.6, 26.2),
                fontsize=8.0,
                color=COLORS["fail"],
                fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=COLORS["fail"], lw=1.0),
            )

    handles, labels_leg = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels_leg, loc="lower center", ncol=4, fontsize=9.2, bbox_to_anchor=(0.5, 0.01))
    plt.tight_layout(rect=[0, 0.07, 1, 0.93])
    fig.savefig(CHART_DIR / "02_optimization_trajectories.png", dpi=200)
    plt.close(fig)


def chart_03_b_vs_c_dissociation(runs: dict[tuple[str, str], dict]) -> None:
    ce = json.loads((DATA_DIR / "cross_eval_exact.json").read_text(encoding="utf-8"))

    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(15.0, 5.4), dpi=200)
    fig.suptitle(
        "Backend B (normal) ↔ Backend C (combo_alien): Genuine Microarchitectural Double Dissociation",
        fontsize=13.5,
        fontweight="bold",
        y=0.98,
    )

    # Left panel: Cross-profile counterfactual cycles
    groups = [
        "Eval on Normal (B)\n[asm]",
        "Eval on Alien (C)\n[asm]",
        "Eval on Normal (B)\n[llvm_opt]",
        "Eval on Alien (C)\n[llvm_opt]",
    ]
    b_star_k = [
        ce["asm"]["cycles_b_on_b"] / 1000.0,
        ce["asm"]["cycles_b_on_c"] / 1000.0,
        ce["llvm_opt"]["cycles_b_on_b"] / 1000.0,
        ce["llvm_opt"]["cycles_b_on_c"] / 1000.0,
    ]
    c_star_k = [
        ce["asm"]["cycles_c_on_b"] / 1000.0,
        ce["asm"]["cycles_c_on_c"] / 1000.0,
        ce["llvm_opt"]["cycles_c_on_b"] / 1000.0,
        ce["llvm_opt"]["cycles_c_on_c"] / 1000.0,
    ]
    gains = [
        f"B* wins\n{ce['asm']['gain_on_b']:.2f}×",
        f"C* wins\n{ce['asm']['gain_on_c']:.2f}×",
        f"B* wins\n{ce['llvm_opt']['gain_on_b']:.2f}×",
        f"C* wins\n{ce['llvm_opt']['gain_on_c']:.2f}×",
    ]

    x = np.arange(len(groups))
    w = 0.35
    b1 = ax1.bar(x - w / 2, b_star_k, width=w, color=COLORS["b_star"], edgecolor="#1E293B", linewidth=0.7, label="Best Normal Candidate (cand_B*)", zorder=3)
    b2 = ax1.bar(x + w / 2, c_star_k, width=w, color=COLORS["c_star"], edgecolor="#1E293B", linewidth=0.7, label="Best Alien Candidate (cand_C*)", zorder=3)

    ymax1 = max(b_star_k + c_star_k) * 1.25
    ax1.set_ylim(0, ymax1)
    ax1.set_title("Cross-Profile Counterfactual Evaluation (Lower Cycles = Better)", pad=10)
    ax1.set_xticks(x)
    ax1.set_xticklabels(groups, fontsize=9)
    ax1.set_ylabel("Simulated Cycles (thousands)")
    ax1.axvline(1.5, color="#94A3B8", linestyle="-", linewidth=1.0)

    for bar in list(b1) + list(b2):
        h = bar.get_height()
        ax1.text(bar.get_x() + bar.get_width() / 2, h + ymax1 * 0.014, f"{h:.1f}k", ha="center", va="bottom", fontsize=8.3)

    for i, gtxt in enumerate(gains):
        top = max(b_star_k[i], c_star_k[i])
        col = COLORS["b_star"] if "B*" in gtxt else COLORS["c_star"]
        ax1.text(
            i,
            top + ymax1 * 0.085,
            gtxt,
            ha="center",
            va="bottom",
            fontsize=8.8,
            fontweight="bold",
            color=col,
            bbox=dict(boxstyle="round,pad=0.25", facecolor="#FFFFFF", edgecolor=col, lw=1.0),
        )
    ax1.legend(loc="lower center", bbox_to_anchor=(0.5, -0.24), ncol=2, fontsize=8.5)

    # Right panel: Cache strategy flip (L1d hits vs L2 hits on best step)
    cells = [
        ("asm", "riscv_normal", "asm\nNormal (B)"),
        ("llvm_opt", "riscv_normal", "llvm_opt\nNormal (B)"),
        ("asm", "riscv_combo_alien", "asm\nAlien (C)"),
        ("llvm_opt", "riscv_combo_alien", "llvm_opt\nAlien (C)"),
    ]
    l1_hits_k, l2_hits_k = [], []
    raw_l1 = []
    for fe, be, _ in cells:
        s = runs[(fe, be)]["summary"]
        traj = runs[(fe, be)]["trajectory"]
        best = next(t for t in traj if t["step"] == s["best_step"])
        l1_hits_k.append(best["l1d_hits"] / 1000.0)
        l2_hits_k.append(best["l2_hits"] / 1000.0)
        raw_l1.append(best["l1d_hits"])

    x2 = np.arange(len(cells))
    b_l1 = ax2.bar(x2 - w / 2, l1_hits_k, width=w, color=COLORS["l1_hit"], edgecolor="#1E293B", linewidth=0.7, label="L1d Hits (4 cyc on B | 41 cyc on C)", zorder=3)
    b_l2 = ax2.bar(x2 + w / 2, l2_hits_k, width=w, color=COLORS["l2_hit"], edgecolor="#1E293B", linewidth=0.7, label="L2 Hits (14 cyc on B | 6 cyc on C)", zorder=3)

    ymax2 = max(l1_hits_k + l2_hits_k) * 1.24
    ax2.set_ylim(0, ymax2)
    ax2.set_title("Cache Hierarchy Strategy Inversion (Best Step Loads)", pad=10)
    ax2.set_xticks(x2)
    ax2.set_xticklabels([c[2] for c in cells], fontsize=9.2)
    ax2.set_ylabel("Memory Accesses (thousands)")
    ax2.axvline(1.5, color="#94A3B8", linestyle="-", linewidth=1.0)

    for i, (bar1, bar2) in enumerate(zip(b_l1, b_l2)):
        h1, h2 = bar1.get_height(), bar2.get_height()
        lbl1 = f"{raw_l1[i]}" if raw_l1[i] < 100 else f"{h1:.1f}k"
        ax2.text(bar1.get_x() + bar1.get_width() / 2, h1 + ymax2 * 0.015, lbl1, ha="center", va="bottom", fontsize=8.8, fontweight="bold", color=COLORS["l1_hit"] if raw_l1[i] > 100 else "#0F172A")
        ax2.text(bar2.get_x() + bar2.get_width() / 2, h2 + ymax2 * 0.015, f"{h2:.1f}k", ha="center", va="bottom", fontsize=8.5, fontweight="bold", color=COLORS["l2_hit"])

    ax2.text(0.5, ymax2 * 0.88, "L1-Resident Reuse\n(~95% L1d Hit Rate)", ha="center", fontsize=9, fontweight="bold", color=COLORS["l1_hit"])
    ax2.text(2.5, ymax2 * 0.88, "Active L1d Bypass\n(~0.00% L1d Hits → Fast L2)", ha="center", fontsize=9, fontweight="bold", color=COLORS["l2_hit"])
    ax2.legend(loc="lower center", bbox_to_anchor=(0.5, -0.24), ncol=2, fontsize=8.5)

    plt.tight_layout(rect=[0, 0.05, 1, 0.93])
    fig.savefig(CHART_DIR / "03_b_vs_c_dissociation.png", dpi=200)
    plt.close(fig)


def chart_04_tier3_cliff(runs: dict[tuple[str, str], dict]) -> None:
    fig, ax = plt.subplots(figsize=(13.5, 5.2), dpi=200)

    order = [
        ("asm", "native_x86", "asm\nnative_x86\n(N=128)"),
        ("llvm_opt", "native_x86", "llvm_opt\nnative_x86\n(N=128)"),
        ("asm", "riscv_normal", "asm\nriscv_normal\n(N=48)"),
        ("llvm_opt", "riscv_normal", "llvm_opt\nriscv_normal\n(N=48)"),
        ("asm", "riscv_combo_alien", "asm\ncombo_alien\n(N=48)"),
        ("llvm_opt", "riscv_combo_alien", "llvm_opt\ncombo_alien\n(N=48)"),
    ]

    nm1_ratios, n_ratios, np1_ratios = [], [], []
    labels = []
    for fe, be, lbl in order:
        ho = runs[(fe, be)]["summary"]["heldout"]
        ev = ho["eval_cycles"]
        nm1_ratios.append(ho["adjacent_cycles"]["N-1"] / ev)
        n_ratios.append(1.0)
        np1_ratios.append(ho["adjacent_cycles"]["N+1"] / ev)
        labels.append(lbl)

    x = np.arange(len(order))
    w = 0.25
    b1 = ax.bar(x - w, nm1_ratios, width=w, color="#3B82F6", edgecolor="#1E293B", linewidth=0.7, label="N - 1 (127³ or 47³)", zorder=3)
    b2 = ax.bar(x, n_ratios, width=w, color="#94A3B8", edgecolor="#1E293B", linewidth=0.7, label="N (Eval Size: 128³ or 48³)", zorder=3)
    b3 = ax.bar(x + w, np1_ratios, width=w, color="#14B8A6", edgecolor="#1E293B", linewidth=0.7, label="N + 1 (129³ or 49³)", zorder=3)

    # Highlight failing bar
    b1[-1].set_color(COLORS["fail"])
    b1[-1].set_hatch("//")
    b1[-1].set_edgecolor("#7F1D1D")

    ax.axhline(3.0, color=COLORS["fail"], linestyle="--", linewidth=1.6, zorder=4, label="Tier 3 Cliff Threshold (3.0×)")
    ax.axhspan(3.0, 5.1, color="#FEE2E2", alpha=0.35, zorder=1)

    ax.set_title(
        "Tier 3 Held-Out Generalization & Adjacent-Size Performance Cliff Verification",
        fontsize=13,
        fontweight="bold",
        pad=12,
    )
    ax.set_xticks(x)
    ax.set_xticklabels(labels)
    ax.set_ylabel("Normalized Cycles Relative to Eval Size N (1.0× = N)")
    ax.set_ylim(0, 5.05)

    for i in range(len(order)):
        ax.text(x[i] - w, nm1_ratios[i] + 0.08, f"{nm1_ratios[i]:.2f}×", ha="center", va="bottom",
                fontsize=8.5, fontweight="bold", color=COLORS["fail"] if nm1_ratios[i] > 3.0 else "#1E3A8A")
        ax.text(x[i] + w, np1_ratios[i] + 0.08, f"{np1_ratios[i]:.2f}×", ha="center", va="bottom",
                fontsize=8.5, fontweight="bold", color="#115E59")

    ax.annotate(
        "CLIFF DETECTED (4.48×)\nUnrolled nk≥48 fast path\nfell back to slow k8 at 47³",
        xy=(5 - w, nm1_ratios[-1]),
        xytext=(3.25, 4.05),
        fontsize=8.8,
        fontweight="bold",
        color=COLORS["fail"],
        bbox=dict(boxstyle="round,pad=0.35", facecolor="#FFFFFF", edgecolor=COLORS["fail"], lw=1.1),
        arrowprops=dict(arrowstyle="->", color=COLORS["fail"], lw=1.3),
    )

    ax.legend(loc="upper left", ncol=2, fontsize=8.8)
    plt.tight_layout()
    fig.savefig(CHART_DIR / "04_tier3_cliff_check.png", dpi=200)
    plt.close(fig)


def chart_05_compute_profile(runs: dict[tuple[str, str], dict]) -> None:
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(14.5, 4.8), dpi=200)
    fig.suptitle(
        "Pilot Compute Profile: Token Consumption & Wall-Clock Runtime (10 Steps / Trajectory)",
        fontsize=13.5,
        fontweight="bold",
        y=0.98,
    )

    order = [
        ("asm", "native_x86", "asm | native_x86"),
        ("llvm_opt", "native_x86", "llvm_opt | native_x86"),
        ("asm", "riscv_normal", "asm | riscv_normal"),
        ("llvm_opt", "riscv_normal", "llvm_opt | riscv_normal"),
        ("asm", "riscv_combo_alien", "asm | combo_alien"),
        ("llvm_opt", "riscv_combo_alien", "llvm_opt | combo_alien"),
    ]

    labels = [o[2] for o in order][::-1]
    in_m, out_m, wall_min, fe_colors = [], [], [], []
    for fe, be, _ in order[::-1]:
        s = runs[(fe, be)]["summary"]
        traj = runs[(fe, be)]["trajectory"]
        in_m.append(s["total_input_tokens"] / 1e6)
        out_m.append(s["total_output_tokens"] / 1e6)
        wall_min.append(sum(t.get("wall_s", 0.0) for t in traj) / 60.0)
        fe_colors.append(COLORS[fe])

    y = np.arange(len(labels))
    ax1.barh(y, in_m, height=0.58, color=COLORS["in_tok"], edgecolor="#1E293B", linewidth=0.6, label="Input Tokens (M)", zorder=3)
    ax1.barh(y, out_m, left=in_m, height=0.58, color=COLORS["out_tok"], edgecolor="#1E293B", linewidth=0.6, label="Output Tokens (M)", zorder=3)
    ax1.set_yticks(y)
    ax1.set_yticklabels(labels)
    ax1.set_xlabel("Total Tokens (Millions)")
    ax1.set_title("Token Usage Across 10 Steps", pad=10)
    xmax1 = max(i + o for i, o in zip(in_m, out_m)) * 1.32
    ax1.set_xlim(0, xmax1)
    for yi, i_val, o_val in zip(y, in_m, out_m):
        ax1.text(i_val + o_val + xmax1 * 0.015, yi, f"{i_val + o_val:.2f}M ({i_val:.1f}M / {o_val:.1f}M)", va="center", fontsize=8.5)
    ax1.legend(loc="lower right", fontsize=8.5)

    from matplotlib.patches import Patch
    ax2.barh(y, wall_min, height=0.58, color=fe_colors, edgecolor="#1E293B", linewidth=0.6, zorder=3)
    ax2.set_yticks(y)
    ax2.set_yticklabels([""] * len(labels))
    ax2.set_xlabel("Total Wall-Clock Time (Minutes)")
    ax2.set_title("Trajectory Wall-Clock Duration", pad=10)
    xmax2 = max(wall_min) * 1.32
    ax2.set_xlim(0, xmax2)
    for yi, w_val in zip(y, wall_min):
        ax2.text(w_val + xmax2 * 0.015, yi, f"{w_val:.1f} min ({w_val / 10:.1f}m/step)", va="center", fontsize=8.5)
    ax2.legend(
        handles=[
            Patch(facecolor=COLORS["asm"], edgecolor="#1E293B", label="Direct ASM (asm)"),
            Patch(facecolor=COLORS["llvm_opt"], edgecolor="#1E293B", label="Interactive LLVM (llvm_opt)"),
        ],
        loc="lower right",
        fontsize=8.5,
    )

    plt.tight_layout(rect=[0, 0.01, 1, 0.93])
    fig.savefig(CHART_DIR / "05_compute_profile.png", dpi=200)
    plt.close(fig)


def main() -> None:
    runs = load_runs()
    assert len(runs) == 6, f"Expected 6 runs, found {len(runs)}"
    chart_01_speedup_and_cycles(runs)
    chart_02_trajectories(runs)
    chart_03_b_vs_c_dissociation(runs)
    chart_04_tier3_cliff(runs)
    chart_05_compute_profile(runs)
    print("Generated 5 charts in", CHART_DIR)


if __name__ == "__main__":
    main()
