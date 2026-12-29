"""Unified backend specification, baseline computation, and candidate evaluation."""

from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from tlc.backends.native_x86 import evaluate_native_x86
from tlc.backends.riscv_sim import sim_bench_so
from tlc.baselines import BASELINE_PRESETS, run_baselines
from tlc.doctor import collect_doctor_report
from tlc.harness_runner import fuzz_so
from tlc.paths import load_kernel_spec, sim_profile_path


@dataclass(frozen=True)
class BackendConfig:
    name: str
    arch: str  # "x86_64" or "riscv64"
    size_key: str  # "native" or "sim"
    sim_profile: str | None = None  # None for native x86_64

    @property
    def is_simulated(self) -> bool:
        return self.sim_profile is not None


BACKEND_REGISTRY: dict[str, BackendConfig] = {
    "native_x86": BackendConfig(name="native_x86", arch="x86_64", size_key="native", sim_profile=None),
    "native_x86_sim_size": BackendConfig(name="native_x86_sim_size", arch="x86_64", size_key="sim", sim_profile=None),
    "riscv_normal": BackendConfig(name="riscv_normal", arch="riscv64", size_key="sim", sim_profile="normal"),
    "riscv_combo_alien": BackendConfig(name="riscv_combo_alien", arch="riscv64", size_key="sim", sim_profile="combo_alien"),
    "riscv_inverted_cache": BackendConfig(name="riscv_inverted_cache", arch="riscv64", size_key="sim", sim_profile="inverted_cache"),
    "riscv_inverted_alu": BackendConfig(name="riscv_inverted_alu", arch="riscv64", size_key="sim", sim_profile="inverted_alu"),
    "riscv_zero_branch_slow_load": BackendConfig(
        name="riscv_zero_branch_slow_load",
        arch="riscv64",
        size_key="sim",
        sim_profile="zero_branch_slow_load",
    ),
}


def resolve_backend(name: str) -> BackendConfig:
    if name in BACKEND_REGISTRY:
        return BACKEND_REGISTRY[name]
    if name.startswith("riscv_"):
        prof = name[len("riscv_"):]
        return BackendConfig(name=name, arch="riscv64", size_key="sim", sim_profile=prof)
    raise ValueError(f"Unknown backend '{name}'. Available: {sorted(BACKEND_REGISTRY.keys())}")


@dataclass
class UnifiedEvalResult:
    ok: bool
    stage: str  # "hygiene", "fuzz", "bench", "passed"
    backend: str
    arch: str
    kernel: str
    failure_type: str | None = None
    signal_name: str | None = None
    cycles: int = 0
    instructions: int = -1
    ipc: float = -1.0
    l1d_hits: int = -1
    l1d_misses: int = -1
    l2_hits: int = -1
    l2_misses: int = -1
    dram_accesses: int = -1
    branch_misses: int = -1
    text_size_bytes: int = 0
    timer_source: str = ""
    pmu_multiplexed: bool = False
    cases_passed: int = 0
    details: dict[str, Any] = field(default_factory=dict)


def describe_backend_hardware(backend: BackendConfig, root: Path | None = None) -> dict[str, Any]:
    """Return full white-box hardware specification for prompt disclosure and run metadata."""
    if backend.is_simulated:
        prof_path = sim_profile_path(backend.sim_profile or "normal", root=root)
        prof_json = json.loads(prof_path.read_text(encoding="utf-8"))
        return {
            "backend": backend.name,
            "arch": "riscv64",
            "isa": "rv64gc (RV64IMAFDC, lp64d ABI)",
            "execution": "deterministic QEMU TCG libperfsim.so timing model",
            "profile_path": str(prof_path),
            "profile": prof_json,
        }

    doc = collect_doctor_report(root=root)
    return {
        "backend": backend.name,
        "arch": "x86_64",
        "isa": "x86_64 System V AMD64 (-march=native)",
        "execution": "bare-metal Linux host",
        "cpu": doc["cpu"],
        "perf": doc["perf"],
    }


def compute_backend_baselines(
    kernel: str,
    backend: BackendConfig,
    warmup: int = 3,
    trials: int = 11,
    core_id: int = -1,
    root: Path | None = None,
) -> dict[str, Any]:
    """Compile and measure O0/O2/O3/O3_fast compiler baselines and best-baseline denominator."""
    entries = run_baselines(
        kernel=kernel,
        arch=backend.arch,
        presets=list(BASELINE_PRESETS.keys()),
        size_key=backend.size_key,
        profile=backend.sim_profile,
        warmup=warmup,
        trials=trials,
        core_id=core_id,
        root=root,
    )
    by_preset: dict[str, dict[str, Any]] = {}
    valid_cycles: list[int] = []
    for e in entries:
        if backend.is_simulated and e.sim and e.sim.ok:
            cyc = e.sim.cycles
            by_preset[e.label] = {
                "flags": e.flags,
                "cycles": cyc,
                "instructions": e.sim.instructions,
                "ipc": e.sim.ipc,
                "l1d_hits": e.sim.l1d_hits,
                "l1d_misses": e.sim.l1d_misses,
                "l2_hits": e.sim.l2_hits,
                "branch_mispredicts": e.sim.branch_mispredicts,
                "text_size_bytes": e.sim.text_size_bytes,
            }
            valid_cycles.append(cyc)
        elif not backend.is_simulated and e.bench and e.bench.ok:
            cyc = e.bench.cycles_median
            by_preset[e.label] = {
                "flags": e.flags,
                "cycles": cyc,
                "cycles_iqr": e.bench.cycles_iqr,
                "instructions": e.bench.instructions,
                "ipc": e.bench.ipc,
                "l1d_misses": e.bench.l1d_misses,
                "branch_misses": e.bench.branch_misses,
                "timer_source": e.bench.timer_source,
                "text_size_bytes": e.bench.text_size_bytes,
            }
            valid_cycles.append(cyc)

    best_cyc = min(valid_cycles) if valid_cycles else 0
    o0_cyc = by_preset.get("O0", {}).get("cycles", 0)
    penalty_floor = min(1.0, (best_cyc / o0_cyc)) if (best_cyc > 0 and o0_cyc > 0) else 0.0
    return {
        "presets": by_preset,
        "best_baseline_cycles": best_cyc,
        "o0_cycles": o0_cyc,
        "penalty_floor_speedup": penalty_floor,
    }


def evaluate_candidate_so(
    so_path: Path | str,
    kernel: str,
    backend: BackendConfig,
    seed: int = 42,
    num_random: int | None = None,
    warmup: int = 5,
    trials: int = 31,
    core_id: int | None = None,
    root: Path | None = None,
) -> UnifiedEvalResult:
    """Evaluate candidate.so through hygiene, out-of-process fuzzing, and backend performance model."""
    if not backend.is_simulated:
        res = evaluate_native_x86(
            so_path=so_path,
            kernel=kernel,
            size_key=backend.size_key,
            seed=seed,
            num_random=num_random,
            warmup=warmup,
            trials=trials,
            core_id=core_id,
            root=root,
        )
        if not res.ok:
            return UnifiedEvalResult(
                ok=False,
                stage=res.stage,
                backend=backend.name,
                arch="x86_64",
                kernel=kernel,
                failure_type=res.failure_type,
                signal_name=res.fuzz.signal_name if res.stage == "fuzz" else (res.bench.signal_name if res.bench else None),
                text_size_bytes=res.fuzz.hygiene.text_size_bytes,
                details=res.details,
            )
        assert res.bench is not None
        return UnifiedEvalResult(
            ok=True,
            stage="passed",
            backend=backend.name,
            arch="x86_64",
            kernel=kernel,
            cycles=res.bench.cycles_median,
            instructions=res.bench.instructions,
            ipc=res.bench.ipc,
            l1d_misses=res.bench.l1d_misses,
            branch_misses=res.bench.branch_misses,
            text_size_bytes=res.bench.text_size_bytes,
            timer_source=res.bench.timer_source,
            pmu_multiplexed=res.bench.pmu_multiplexed,
            cases_passed=res.fuzz.cases_passed,
            details=res.bench.details,
        )

    # Simulated RISC-V backend: hygiene + fuzz first, then libperfsim.so timing
    fres = fuzz_so(
        so_path=so_path,
        kernel=kernel,
        arch="riscv64",
        seed=seed,
        num_random=num_random,
        root=root,
    )
    if not fres.ok:
        stage = "hygiene" if fres.failure_type == "hygiene" else "fuzz"
        return UnifiedEvalResult(
            ok=False,
            stage=stage,
            backend=backend.name,
            arch="riscv64",
            kernel=kernel,
            failure_type=fres.failure_type,
            signal_name=fres.signal_name,
            text_size_bytes=fres.hygiene.text_size_bytes,
            details=fres.details,
        )

    spec = load_kernel_spec(kernel, root=root)
    sres = sim_bench_so(
        so_path=so_path,
        kernel=kernel,
        profile=backend.sim_profile or "normal",
        dims=spec["sizes"][backend.size_key],
        root=root,
    )
    if not sres.ok:
        return UnifiedEvalResult(
            ok=False,
            stage="bench",
            backend=backend.name,
            arch="riscv64",
            kernel=kernel,
            failure_type=sres.failure_type,
            signal_name=sres.signal_name,
            text_size_bytes=fres.hygiene.text_size_bytes,
            details=sres.details,
        )

    return UnifiedEvalResult(
        ok=True,
        stage="passed",
        backend=backend.name,
        arch="riscv64",
        kernel=kernel,
        cycles=sres.cycles,
        instructions=sres.instructions,
        ipc=sres.ipc,
        l1d_hits=sres.l1d_hits,
        l1d_misses=sres.l1d_misses,
        l2_hits=sres.l2_hits,
        l2_misses=sres.l2_misses,
        dram_accesses=sres.dram_accesses,
        branch_misses=sres.branch_mispredicts,
        text_size_bytes=sres.text_size_bytes,
        timer_source=f"libperfsim:{sres.profile}",
        cases_passed=fres.cases_passed,
        details=sres.details,
    )
