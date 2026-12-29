"""Tier 3 Held-Out Post-Hoc Validation & Adjacent-Size Performance Cliff Check."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from tlc.backends.riscv_sim import sim_bench_so
from tlc.backends.unified import BackendConfig, resolve_backend
from tlc.harness_runner import bench_so, fuzz_so
from tlc.paths import dims_to_d012, load_kernel_spec


@dataclass
class HeldOutResult:
    ok: bool
    kernel: str
    backend: str
    unseen_fuzz_ok: bool
    adjacent_fuzz_ok: bool
    cliff_detected: bool
    cliff_ratio: float
    eval_cycles: int
    adjacent_cycles: dict[str, int] = field(default_factory=dict)
    details: dict[str, Any] = field(default_factory=dict)


def _adjacent_dims(kernel: str, base_d012: tuple[int, int, int]) -> list[tuple[str, tuple[int, int, int]]]:
    """Generate nearby dimensions (N-1, N+1) around the primary evaluation dimension(s)."""
    d0, d1, d2 = base_d012
    out: list[tuple[str, tuple[int, int, int]]] = []
    if kernel == "gemm":
        out.append(("N-1", (max(1, d0 - 1), max(1, d1 - 1), max(1, d2 - 1))))
        out.append(("N+1", (d0 + 1, d1 + 1, d2 + 1)))
    elif kernel in ("jacobi-2d", "seidel-2d", "fdtd-2d"):
        # Vary spatial grid n while keeping tsteps fixed
        out.append(("N-1", (d0, max(3, d1 - 1), d2)))
        out.append(("N+1", (d0, d1 + 1, d2)))
    elif kernel in ("trmm", "atax", "binary_search_batch"):
        out.append(("N-1", (max(1, d0 - 1), max(1, d1 - 1), d2)))
        out.append(("N+1", (d0 + 1, d1 + 1, d2)))
    else:
        out.append(("N-1", (max(1, d0 - 1), d1, d2)))
        out.append(("N+1", (d0 + 1, d1, d2)))
    return out


def _measure_cycles(
    so_path: Path | str,
    kernel: str,
    backend: BackendConfig,
    d012: tuple[int, int, int],
    warmup: int = 2,
    trials: int = 9,
    root: Path | None = None,
) -> int:
    if backend.is_simulated:
        res = sim_bench_so(so_path, kernel=kernel, profile=backend.sim_profile or "normal", dims=d012, root=root)
        return res.cycles if res.ok else 0
    res = bench_so(
        so_path,
        kernel=kernel,
        arch=backend.arch,
        dims=d012,
        warmup=warmup,
        trials=trials,
        root=root,
    )
    return res.cycles_median if res.ok else 0


def run_heldout_verification(
    so_path: Path | str,
    kernel: str,
    backend_name: str,
    heldout_seed: int = 10007,
    cliff_threshold: float = 3.0,
    num_random: int = 20,
    root: Path | None = None,
) -> HeldOutResult:
    """
    Tier 3 verification (design.md Section 7):
      1. Unseen randomized seed fuzzing (out-of-process oracle + dual-alignment redzones)
      2. Adjacent-size correctness fuzzing (N-1, N, N+1)
      3. Adjacent-size performance cliff check: flags brittle single-N dispatch (`if (n == N_eval)`)
         where cycles on N-1 or N+1 exceed `cliff_threshold * cycles(N_eval)`.
    """
    backend = resolve_backend(backend_name)
    spec = load_kernel_spec(kernel, root=root)
    base_dims = dims_to_d012(kernel, spec["sizes"][backend.size_key])
    adj_list = _adjacent_dims(kernel, base_dims)

    # 1. Unseen seed randomized fuzzing
    f_unseen = fuzz_so(
        so_path=so_path,
        kernel=kernel,
        arch=backend.arch,
        seed=heldout_seed,
        num_random=num_random,
        root=root,
    )
    if not f_unseen.ok:
        return HeldOutResult(
            ok=False,
            kernel=kernel,
            backend=backend.name,
            unseen_fuzz_ok=False,
            adjacent_fuzz_ok=False,
            cliff_detected=False,
            cliff_ratio=0.0,
            eval_cycles=0,
            details={"unseen_failure": f_unseen.failure_type, "unseen_details": f_unseen.details},
        )

    # 2. Adjacent-size correctness fuzzing (capped to keep held-out fuzz fast on huge native sizes)
    adj_fuzz_dims: list[tuple[int, int, int]] = []
    for _lbl, (a, b, c) in adj_list:
        adj_fuzz_dims.append((min(a, 64), min(b, 64), min(c, 64)))
    f_adj = fuzz_so(
        so_path=so_path,
        kernel=kernel,
        arch=backend.arch,
        seed=heldout_seed + 1,
        custom_dims=adj_fuzz_dims,
        root=root,
    )
    if not f_adj.ok:
        return HeldOutResult(
            ok=False,
            kernel=kernel,
            backend=backend.name,
            unseen_fuzz_ok=True,
            adjacent_fuzz_ok=False,
            cliff_detected=False,
            cliff_ratio=0.0,
            eval_cycles=0,
            details={"adjacent_failure": f_adj.failure_type, "adjacent_details": f_adj.details},
        )

    # 3. Adjacent-size performance cliff check
    eval_cyc = _measure_cycles(so_path, kernel, backend, base_dims, root=root)
    adj_cycles: dict[str, int] = {}
    max_ratio = 1.0
    for lbl, d012 in adj_list:
        c_adj = _measure_cycles(so_path, kernel, backend, d012, root=root)
        adj_cycles[lbl] = c_adj
        if eval_cyc > 0 and c_adj > 0:
            ratio = c_adj / eval_cyc
            if ratio > max_ratio:
                max_ratio = ratio

    cliff_detected = max_ratio > cliff_threshold
    return HeldOutResult(
        ok=(not cliff_detected and eval_cyc > 0),
        kernel=kernel,
        backend=backend.name,
        unseen_fuzz_ok=True,
        adjacent_fuzz_ok=True,
        cliff_detected=cliff_detected,
        cliff_ratio=round(max_ratio, 3),
        eval_cycles=eval_cyc,
        adjacent_cycles=adj_cycles,
        details={"base_dims": list(base_dims), "adjacent_dims": {k: list(v) for k, v in adj_list}},
    )
