"""CLI entry point for test-llm-codegen (`tlc`)."""

from __future__ import annotations

import argparse
import dataclasses
import json
import sys

from pathlib import Path

from tlc.agent.llm_client import create_llm_client
from tlc.agent.runner import RunConfig, run_optimization_trajectory
from tlc.backends.riscv_sim import sim_bench_so
from tlc.backends.unified import BACKEND_REGISTRY
from tlc.baselines import BASELINE_PRESETS, run_baselines
from tlc.doctor import collect_doctor_report, format_doctor_report
from tlc.harness_runner import bench_so, fuzz_so


def _cmd_doctor(args: argparse.Namespace) -> int:
    report = collect_doctor_report()
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(format_doctor_report(report))
    return 0


def _cmd_run(args: argparse.Namespace) -> int:
    client = create_llm_client(args.model)
    cfg = RunConfig(
        kernel=args.kernel,
        frontend=args.frontend,
        backend=args.backend,
        model=args.model,
        max_steps=args.steps,
        seed=args.seed,
        llvm_mode=args.llvm_mode,
        temperature=args.temperature,
        warmup=args.warmup,
        trials=args.trials,
        core_id=args.core if args.core >= 0 else None,
        output_dir=Path(args.output_dir) if args.output_dir else None,
        run_id=args.run_id,
    )
    summary = run_optimization_trajectory(cfg, client=client)
    print(json.dumps(summary, indent=2))
    return 0 if summary.get("pass_at_t") else 1


def _cmd_baseline(args: argparse.Namespace) -> int:
    entries = run_baselines(
        kernel=args.kernel,
        arch=args.arch,
        presets=args.presets,
        size_key=args.size,
        profile=args.profile,
        warmup=args.warmup,
        trials=args.trials,
        core_id=args.core,
    )
    use_sim = any(e.sim is not None for e in entries)

    if use_sim:
        valid_cyc = [e.sim.cycles for e in entries if e.fuzz.ok and e.sim and e.sim.ok and e.sim.cycles > 0]
    else:
        valid_cyc = [e.bench.cycles_median for e in entries if e.fuzz.ok and e.bench and e.bench.ok and e.bench.cycles_median > 0]
    best_cyc = min(valid_cyc) if valid_cyc else None

    if args.json:
        print(json.dumps({
            "kernel": args.kernel,
            "arch": args.arch,
            "profile": args.profile or ("normal" if use_sim else "native"),
            "size_key": args.size or ("native" if args.arch == "x86_64" else "sim"),
            "best_baseline_cycles": best_cyc,
            "entries": [dataclasses.asdict(e) for e in entries],
        }, indent=2))
        ok_all = all(e.fuzz.ok and ((e.sim and e.sim.ok) if use_sim else (e.bench and e.bench.ok)) for e in entries)
        return 0 if ok_all else 1

    eff_size = args.size or ("native" if args.arch == "x86_64" else "sim")
    if use_sim:
        prof_name = entries[0].sim.profile if entries and entries[0].sim else (args.profile or "normal")
        print(f"Simulated RISC-V baselines for kernel='{args.kernel}' profile='{prof_name}' size='{eff_size}':")
        print(
            f"{'Preset':<9} {'Fuzz':<6} {'Code(B)':>7} {'Cycles':>12} {'Insts':>12} "
            f"{'IPC':>6} {'L1m':>8} {'L2h':>8} {'BrM':>6} {'vs Best':>8}"
        )
        print("-" * 92)
        all_ok = True
        for e in entries:
            fuzz_s = "PASS" if e.fuzz.ok else f"FAIL({e.fuzz.failure_type})"
            if not e.fuzz.ok or not e.sim or not e.sim.ok:
                all_ok = False
                print(f"{e.label:<9} {fuzz_s:<6} {e.fuzz.hygiene.text_size_bytes:>7} {'-':>12}")
                continue
            s = e.sim
            ratio = (best_cyc / s.cycles) if (best_cyc and s.cycles > 0) else 0.0
            print(
                f"{e.label:<9} {fuzz_s:<6} {s.text_size_bytes:>7} {s.cycles:>12,} {s.instructions:>12,} "
                f"{s.ipc:>6.2f} {s.l1d_misses:>8,} {s.l2_hits:>8,} {s.branch_mispredicts:>6,} {ratio:>7.2f}x"
            )
        if best_cyc is not None:
            print(f"\nBest standard baseline denominator: {best_cyc:,} cycles")
        return 0 if all_ok else 1

    print(f"Baselines for kernel='{args.kernel}' arch='{args.arch}' size='{eff_size}':")
    print(f"{'Preset':<9} {'Fuzz':<6} {'Code(B)':>8} {'Median Cyc/ns':>15} {'IQR':>10} {'Timer':<20} {'vs Best':>8}")
    print("-" * 82)
    all_ok = True
    for e in entries:
        fuzz_s = "PASS" if e.fuzz.ok else f"FAIL({e.fuzz.failure_type})"
        if not e.fuzz.ok or not e.bench or not e.bench.ok:
            all_ok = False
            print(f"{e.label:<9} {fuzz_s:<6} {e.fuzz.hygiene.text_size_bytes:>8} {'-':>15} {'-':>10} {'-':<20} {'-':>8}")
            continue
        ratio = (best_cyc / e.bench.cycles_median) if (best_cyc and e.bench.cycles_median > 0) else 0.0
        print(
            f"{e.label:<9} {fuzz_s:<6} {e.bench.text_size_bytes:>8} "
            f"{e.bench.cycles_median:>15,} {e.bench.cycles_iqr:>10,} "
            f"{e.bench.timer_source:<20} {ratio:>7.2f}x"
        )
    if best_cyc is not None:
        print(f"\nBest standard baseline denominator: {best_cyc:,}")
    return 0 if all_ok else 1


def _cmd_eval_so(args: argparse.Namespace) -> int:
    fres = fuzz_so(
        so_path=args.so,
        kernel=args.kernel,
        arch=args.arch,
        seed=args.seed,
        timeout_s=args.timeout,
    )
    bres = None
    sres = None
    if fres.ok and not args.fuzz_only:
        if args.arch == "riscv64" and args.profile:
            sres = sim_bench_so(
                so_path=args.so,
                kernel=args.kernel,
                profile=args.profile,
                cold_cache=True if args.cold_cache else None,
            )
        else:
            bres = bench_so(
                so_path=args.so,
                kernel=args.kernel,
                arch=args.arch,
                size_key=args.size,
                warmup=args.warmup,
                trials=args.trials,
                core_id=args.core,
                cold_cache=True if args.cold_cache else None,
                roi_markers=args.roi,
            )
    payload = {
        "fuzz": dataclasses.asdict(fres),
        "bench": dataclasses.asdict(bres) if bres is not None else None,
        "sim": dataclasses.asdict(sres) if sres is not None else None,
    }
    print(json.dumps(payload, indent=2))
    perf_ok = True if args.fuzz_only else (bool(sres and sres.ok) if sres is not None else bool(bres and bres.ok))
    return 0 if (fres.ok and perf_ok) else 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tlc",
        description="test-llm-codegen: self-contained LLM codegen benchmark harness",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_doc = sub.add_parser("doctor", help="Inspect desktop CPU, caches, 4-PMC PMU, LLVM/RISC-V toolchain, and simulator readiness")
    p_doc.add_argument("--json", action="store_true", help="Emit JSON output")
    p_doc.set_defaults(func=_cmd_doctor)

    p_base = sub.add_parser("baseline", help="Compile, verify, and benchmark clang -O0/-O2/-O3/-O3_fast baselines")
    p_base.add_argument("--kernel", default="gemm", help="Benchmark kernel name")
    p_base.add_argument("--arch", choices=["x86_64", "riscv64"], default="x86_64")
    p_base.add_argument("--profile", default=None, help="RISC-V simulator hardware profile (e.g., normal, combo_alien, inverted_cache, inverted_alu, zero_branch_slow_load)")
    p_base.add_argument("--presets", nargs="+", default=list(BASELINE_PRESETS.keys()))
    p_base.add_argument("--size", choices=["native", "sim"], default=None, help="Override size preset (e.g. sim on x86_64 for matched-scale control)")
    p_base.add_argument("--warmup", type=int, default=5)
    p_base.add_argument("--trials", type=int, default=31)
    p_base.add_argument("--core", type=int, default=-1, help="Physical core ID to pin to (-1 = no pin)")
    p_base.add_argument("--json", action="store_true")
    p_base.set_defaults(func=_cmd_baseline)

    p_eval = sub.add_parser("eval-so", help="Run hygiene, out-of-process fuzzing, and optional benchmarking/simulation on a candidate .so")
    p_eval.add_argument("--kernel", required=True)
    p_eval.add_argument("--so", required=True)
    p_eval.add_argument("--arch", choices=["x86_64", "riscv64"], required=True)
    p_eval.add_argument("--profile", default=None, help="RISC-V simulator profile name or JSON path")
    p_eval.add_argument("--size", choices=["native", "sim"], default=None)
    p_eval.add_argument("--seed", type=int, default=42)
    p_eval.add_argument("--timeout", type=float, default=15.0)
    p_eval.add_argument("--fuzz-only", action="store_true")
    p_eval.add_argument("--warmup", type=int, default=5)
    p_eval.add_argument("--trials", type=int, default=31)
    p_eval.add_argument("--core", type=int, default=-1)
    p_eval.add_argument("--cold-cache", action="store_true")
    p_eval.add_argument("--roi", action="store_true")
    p_eval.set_defaults(func=_cmd_eval_so)

    p_run = sub.add_parser("run", help="Run a single white-box LLM optimization trajectory")
    p_run.add_argument("--kernel", default="gemm")
    p_run.add_argument("--frontend", choices=["asm", "llvm_opt"], required=True)
    p_run.add_argument("--backend", choices=sorted(BACKEND_REGISTRY.keys()), required=True)
    p_run.add_argument("--model", required=True, help="Provider model spec, e.g. anthropic:claude-sonnet-4-5, openai:gpt-4.1, local:qwen, gemini:gemini-2.5-pro")
    p_run.add_argument("--steps", type=int, default=15)
    p_run.add_argument("--seed", type=int, default=42)
    p_run.add_argument("--llvm-mode", choices=["interactive", "strict_pass_only"], default="interactive")
    p_run.add_argument("--temperature", type=float, default=0.2)
    p_run.add_argument("--warmup", type=int, default=5)
    p_run.add_argument("--trials", type=int, default=31)
    p_run.add_argument("--core", type=int, default=-1)
    p_run.add_argument("--output-dir", default=None)
    p_run.add_argument("--run-id", default=None)
    p_run.set_defaults(func=_cmd_run)

    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    sys.exit(main())
