"""CLI entry point for test-llm-codegen (`tlc`)."""

from __future__ import annotations

import argparse
import dataclasses
import json
import sys

from tlc.baselines import run_baselines
from tlc.doctor import collect_doctor_report, format_doctor_report
from tlc.harness_runner import bench_so, fuzz_so


def _cmd_doctor(args: argparse.Namespace) -> int:
    report = collect_doctor_report()
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(format_doctor_report(report))
    return 0


def _cmd_baseline(args: argparse.Namespace) -> int:
    entries = run_baselines(
        kernel=args.kernel,
        arch=args.arch,
        opt_levels=args.opt_levels,
        warmup=args.warmup,
        trials=args.trials,
        core_id=args.core,
    )
    if args.json:
        print(json.dumps([dataclasses.asdict(e) for e in entries], indent=2))
        return 0 if all(e.fuzz.ok and e.bench and e.bench.ok for e in entries) else 1

    print(f"Baselines for kernel='{args.kernel}' arch='{args.arch}':")
    print(f"{'Opt':<6} {'Fuzz':<6} {'Code(B)':>8} {'Median Cyc/ns':>15} {'IQR':>10} {'Timer':<20}")
    print("-" * 72)
    base_cyc = None
    all_ok = True
    for e in entries:
        fuzz_s = "PASS" if e.fuzz.ok else f"FAIL({e.fuzz.failure_type})"
        if not e.fuzz.ok or not e.bench or not e.bench.ok:
            all_ok = False
            print(f"{e.opt_level:<6} {fuzz_s:<6} {e.fuzz.hygiene.text_size_bytes:>8} {'-':>15} {'-':>10} {'-':<20}")
            continue
        if base_cyc is None:
            base_cyc = e.bench.cycles_median
        speedup = (base_cyc / e.bench.cycles_median) if e.bench.cycles_median > 0 else 0.0
        print(
            f"{e.opt_level:<6} {fuzz_s:<6} {e.bench.text_size_bytes:>8} "
            f"{e.bench.cycles_median:>15,} {e.bench.cycles_iqr:>10,} "
            f"{e.bench.timer_source:<20} ({speedup:.2f}x vs {entries[0].opt_level})"
        )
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
    if fres.ok and not args.fuzz_only:
        bres = bench_so(
            so_path=args.so,
            kernel=args.kernel,
            arch=args.arch,
            warmup=args.warmup,
            trials=args.trials,
            core_id=args.core,
            cold_cache=args.cold_cache,
            roi_markers=args.roi,
        )
    payload = {
        "fuzz": dataclasses.asdict(fres),
        "bench": dataclasses.asdict(bres) if bres is not None else None,
    }
    print(json.dumps(payload, indent=2))
    return 0 if (fres.ok and (args.fuzz_only or (bres is not None and bres.ok))) else 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tlc",
        description="test-llm-codegen: self-contained LLM codegen benchmark harness",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_doc = sub.add_parser("doctor", help="Inspect desktop CPU, PMU, LLVM/RISC-V toolchain, and harness readiness")
    p_doc.add_argument("--json", action="store_true", help="Emit JSON output")
    p_doc.set_defaults(func=_cmd_doctor)

    p_base = sub.add_parser("baseline", help="Compile, verify, and benchmark clang -O0/-O2/-O3 baselines")
    p_base.add_argument("--kernel", default="gemm", help="Benchmark kernel name")
    p_base.add_argument("--arch", choices=["x86_64", "riscv64"], default="x86_64")
    p_base.add_argument("--opt-levels", nargs="+", default=["-O0", "-O2", "-O3"])
    p_base.add_argument("--warmup", type=int, default=3)
    p_base.add_argument("--trials", type=int, default=11)
    p_base.add_argument("--core", type=int, default=-1, help="Physical core ID to pin to (-1 = no pin)")
    p_base.add_argument("--json", action="store_true")
    p_base.set_defaults(func=_cmd_baseline)

    p_eval = sub.add_parser("eval-so", help="Run ELF hygiene, fuzzing, and optional benchmarking on a candidate .so")
    p_eval.add_argument("--kernel", required=True)
    p_eval.add_argument("--so", required=True)
    p_eval.add_argument("--arch", choices=["x86_64", "riscv64"], required=True)
    p_eval.add_argument("--seed", type=int, default=42)
    p_eval.add_argument("--timeout", type=float, default=15.0)
    p_eval.add_argument("--fuzz-only", action="store_true")
    p_eval.add_argument("--warmup", type=int, default=3)
    p_eval.add_argument("--trials", type=int, default=11)
    p_eval.add_argument("--core", type=int, default=-1)
    p_eval.add_argument("--cold-cache", action="store_true")
    p_eval.add_argument("--roi", action="store_true")
    p_eval.set_defaults(func=_cmd_eval_so)

    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    sys.exit(main())
