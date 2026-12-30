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
from tlc.eval.cross_eval import evaluate_cross_profile
from tlc.eval.heldout_verify import run_heldout_verification
from tlc.eval.report import aggregate_report, format_report_markdown
from tlc.eval.sweep import execute_sweep
from tlc.harness_runner import bench_so, fuzz_so
from tlc.paths import list_kernels, list_sim_profiles


def _cmd_doctor(args: argparse.Namespace) -> int:
    report = collect_doctor_report()
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(format_doctor_report(report))
    return 0


def _cmd_list(args: argparse.Namespace) -> int:
    data = {
        "kernels": list_kernels(),
        "backends": sorted(BACKEND_REGISTRY.keys()),
        "sim_profiles": list_sim_profiles(),
        "baseline_presets": list(BASELINE_PRESETS.keys()),
    }
    if args.json:
        print(json.dumps(data, indent=2))
    else:
        print(f"Kernels ({len(data['kernels'])}): {', '.join(data['kernels'])}")
        print(f"Backends: {', '.join(data['backends'])}")
        print(f"Sim Profiles: {', '.join(data['sim_profiles'])}")
    return 0


def _cmd_run(args: argparse.Namespace) -> int:
    client = create_llm_client(
        args.model,
        agy_sandbox=not args.agy_no_sandbox,
        agy_timeout=args.agy_timeout,
        agy_mode=args.agy_mode,
    )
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
        prompt_template=Path(args.prompt_template) if args.prompt_template else None,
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


def _cmd_verify(args: argparse.Namespace) -> int:
    res = run_heldout_verification(
        so_path=args.so,
        kernel=args.kernel,
        backend_name=args.backend,
        heldout_seed=args.seed,
        cliff_threshold=args.cliff_threshold,
    )
    print(json.dumps(dataclasses.asdict(res), indent=2))
    return 0 if res.ok else 1


def _cmd_cross_eval(args: argparse.Namespace) -> int:
    res = evaluate_cross_profile(
        cand_b_so=args.cand_b,
        cand_c_so=args.cand_c,
        kernel=args.kernel,
        profile_b=args.profile_b,
        profile_c=args.profile_c,
    )
    print(json.dumps(dataclasses.asdict(res), indent=2))
    return 0 if res.ok else 1


def _cmd_sweep(args: argparse.Namespace) -> int:
    res = execute_sweep(
        config_path=args.config,
        dry_run=args.dry_run,
        skip_existing=not args.no_resume,
        verify_heldout=not args.skip_heldout,
    )
    print(json.dumps(res, indent=2))
    return 0


def _cmd_report(args: argparse.Namespace) -> int:
    rep = aggregate_report(runs_dir=args.runs_dir, run_cross_eval=args.cross_eval)
    if args.json:
        print(json.dumps(rep, indent=2))
    else:
        print(format_report_markdown(rep))
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tlc",
        description="test-llm-codegen: self-contained LLM codegen benchmark harness",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_doc = sub.add_parser("doctor", help="Inspect desktop CPU, caches, 4-PMC PMU, LLVM/RISC-V toolchain, and simulator readiness")
    p_doc.add_argument("--json", action="store_true", help="Emit JSON output")
    p_doc.set_defaults(func=_cmd_doctor)

    p_list = sub.add_parser("list", help="List all vendored kernels, backends, and simulator profiles")
    p_list.add_argument("--json", action="store_true")
    p_list.set_defaults(func=_cmd_list)

    p_base = sub.add_parser("baseline", help="Compile, verify, and benchmark clang -O0/-O2/-O3/-O3_fast baselines")
    p_base.add_argument("--kernel", default="gemm", help="Benchmark kernel name")
    p_base.add_argument("--arch", choices=["x86_64", "riscv64"], default="x86_64")
    p_base.add_argument("--profile", default=None, help="RISC-V simulator hardware profile")
    p_base.add_argument("--presets", nargs="+", default=list(BASELINE_PRESETS.keys()))
    p_base.add_argument("--size", choices=["native", "sim"], default=None)
    p_base.add_argument("--warmup", type=int, default=5)
    p_base.add_argument("--trials", type=int, default=31)
    p_base.add_argument("--core", type=int, default=-1)
    p_base.add_argument("--json", action="store_true")
    p_base.set_defaults(func=_cmd_baseline)

    p_eval = sub.add_parser("eval-so", help="Run hygiene, out-of-process fuzzing, and benchmarking/simulation on a candidate .so")
    p_eval.add_argument("--kernel", required=True)
    p_eval.add_argument("--so", required=True)
    p_eval.add_argument("--arch", choices=["x86_64", "riscv64"], required=True)
    p_eval.add_argument("--profile", default=None)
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
    p_run.add_argument("--model", required=True)
    p_run.add_argument("--steps", type=int, default=15)
    p_run.add_argument("--seed", type=int, default=42)
    p_run.add_argument("--llvm-mode", choices=["interactive", "strict_pass_only"], default="interactive")
    p_run.add_argument("--temperature", type=float, default=0.2)
    p_run.add_argument("--warmup", type=int, default=5)
    p_run.add_argument("--trials", type=int, default=31)
    p_run.add_argument("--core", type=int, default=-1)
    p_run.add_argument("--output-dir", default=None)
    p_run.add_argument("--run-id", default=None)
    p_run.add_argument("--prompt-template", default=None, help="Path to a fixed white-box prompt template (e.g., configs/prompts/fixed_whitebox.md)")
    p_run.add_argument("--agy-no-sandbox", action="store_true", help="Disable --sandbox when using agy:<model> (not recommended)")
    p_run.add_argument("--agy-timeout", default="5m", help="Per-turn --print-timeout passed to agy CLI (default: 5m)")
    p_run.add_argument("--agy-mode", choices=["default", "auto"], default=None, help="Optional --mode override passed to agy CLI")
    p_run.set_defaults(func=_cmd_run)

    p_ver = sub.add_parser("verify", help="Run Tier 3 held-out fuzz verification and adjacent-size cliff check on a candidate .so")
    p_ver.add_argument("--kernel", required=True)
    p_ver.add_argument("--so", required=True)
    p_ver.add_argument("--backend", choices=sorted(BACKEND_REGISTRY.keys()), required=True)
    p_ver.add_argument("--seed", type=int, default=10007)
    p_ver.add_argument("--cliff-threshold", type=float, default=3.0)
    p_ver.set_defaults(func=_cmd_verify)

    p_ce = sub.add_parser("cross-eval", help="Compute B <-> C cross-profile adaptation gain between two riscv64 .so artifacts")
    p_ce.add_argument("--kernel", required=True)
    p_ce.add_argument("--cand-b", required=True, help="Best candidate .so from Backend B (normal)")
    p_ce.add_argument("--cand-c", required=True, help="Best candidate .so from Backend C (bizarre)")
    p_ce.add_argument("--profile-b", default="normal")
    p_ce.add_argument("--profile-c", default="combo_alien")
    p_ce.set_defaults(func=_cmd_cross_eval)

    p_sw = sub.add_parser("sweep", help="Plan (--dry-run) or execute a YAML experiment matrix config")
    p_sw.add_argument("--config", required=True)
    p_sw.add_argument("--dry-run", action="store_true")
    p_sw.add_argument("--no-resume", action="store_true")
    p_sw.add_argument("--skip-heldout", action="store_true")
    p_sw.set_defaults(func=_cmd_sweep)

    p_rep = sub.add_parser("report", help="Aggregate run bundles into geometric mean speedup, Pass@1/Pass@T, and cross-eval tables")
    p_rep.add_argument("--runs-dir", default="runs")
    p_rep.add_argument("--cross-eval", action="store_true")
    p_rep.add_argument("--json", action="store_true")
    p_rep.set_defaults(func=_cmd_report)

    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    sys.exit(main())
