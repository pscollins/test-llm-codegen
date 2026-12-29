"""Native x86_64 desktop backend evaluator."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from tlc.doctor import collect_doctor_report
from tlc.harness_runner import BenchResult, FuzzResult, bench_so, fuzz_so
from tlc.paths import load_kernel_spec


@dataclass
class NativeEvalResult:
    ok: bool
    stage: str  # "hygiene", "fuzz", "bench", "passed"
    fuzz: FuzzResult
    bench: BenchResult | None = None
    failure_type: str | None = None
    details: dict[str, Any] = field(default_factory=dict)


def detect_recommended_core(root: Path | None = None) -> int:
    report = collect_doctor_report(root=root)
    return int(report["cpu"].get("recommended_pin_core", -1))


def evaluate_native_x86(
    so_path: Path | str,
    kernel: str,
    size_key: str = "native",
    seed: int = 42,
    num_random: int | None = None,
    warmup: int = 5,
    trials: int = 31,
    core_id: int | None = None,
    cold_cache: bool | None = None,
    fuzz_timeout_s: float = 15.0,
    bench_timeout_s: float = 60.0,
    root: Path | None = None,
) -> NativeEvalResult:
    """Run hygiene + out-of-process fuzzing + bare-metal pinned benchmarking on x86_64."""
    fres = fuzz_so(
        so_path=so_path,
        kernel=kernel,
        arch="x86_64",
        seed=seed,
        num_random=num_random,
        timeout_s=fuzz_timeout_s,
        root=root,
    )
    if not fres.ok:
        stage = "hygiene" if fres.failure_type == "hygiene" else "fuzz"
        return NativeEvalResult(
            ok=False,
            stage=stage,
            fuzz=fres,
            failure_type=fres.failure_type,
            details=fres.details,
        )

    pin = detect_recommended_core(root=root) if core_id is None else core_id
    spec = load_kernel_spec(kernel, root=root)
    eff_cold = (spec.get("cache_policy", "warm") == "cold") if cold_cache is None else cold_cache

    bres = bench_so(
        so_path=so_path,
        kernel=kernel,
        arch="x86_64",
        size_key=size_key,
        warmup=warmup,
        trials=trials,
        core_id=pin,
        cold_cache=eff_cold,
        timeout_s=bench_timeout_s,
        root=root,
    )
    if not bres.ok:
        return NativeEvalResult(
            ok=False,
            stage="bench",
            fuzz=fres,
            bench=bres,
            failure_type=bres.failure_type,
            details=bres.details,
        )

    return NativeEvalResult(ok=True, stage="passed", fuzz=fres, bench=bres, details=bres.details)
