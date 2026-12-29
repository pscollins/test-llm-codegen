"""RISC-V (rv64gc) performance model backend powered by repo-local qemu-riscv64 + libperfsim.so."""

from __future__ import annotations

import functools
import json
import re
import signal
import subprocess
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from tlc.hygiene import check_hygiene
from tlc.paths import (
    dims_to_d012,
    find_llvm_readelf,
    find_qemu_riscv64,
    find_riscv_sysroot,
    harness_binary,
    load_kernel_spec,
    perfsim_plugin,
    sim_profile_path,
)


@dataclass
class SimBenchResult:
    ok: bool
    kernel: str
    profile: str
    cycles: int = 0
    instructions: int = 0
    ipc: float = 0.0
    l1d_hits: int = 0
    l1d_misses: int = 0
    l2_hits: int = 0
    l2_misses: int = 0
    dram_accesses: int = 0
    sb_forwards: int = 0
    branches: int = 0
    branch_mispredicts: int = 0
    text_size_bytes: int = 0
    roi_entries: int = 0
    warmup_entries: int = 0
    tamper_detected: bool = False
    op_counts: dict[str, int] = field(default_factory=dict)
    failure_type: str | None = None
    signal_name: str | None = None
    details: dict[str, Any] = field(default_factory=dict)
    stderr: str = ""


@functools.lru_cache(maxsize=4)
def resolve_runner_roi_pcs(runner_path: str) -> dict[str, int]:
    """Resolve exact static virtual addresses of __tlc_{roi,warmup}_{enter,exit} from kernel_runner_riscv64."""
    tool = find_llvm_readelf()
    if not tool:
        raise RuntimeError("Neither llvm-readelf nor readelf found on PATH.")
    proc = subprocess.run(
        [tool, "-W", "--dyn-syms", runner_path],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"Failed reading symbols from {runner_path}: {proc.stderr.strip()}")

    want = {"__tlc_roi_enter", "__tlc_roi_exit", "__tlc_warmup_enter", "__tlc_warmup_exit"}
    found: dict[str, int] = {}
    for line in proc.stdout.splitlines():
        m = re.match(r"^\s*\d+:\s+([0-9a-fA-F]+)\s+\d+\s+\S+\s+\S+\s+\S+\s+\S+\s+(\S+)", line)
        if m:
            addr_hex, name = m.groups()
            clean = name.split("@")[0]
            if clean in want:
                found[clean] = int(addr_hex, 16)

    missing = want - set(found.keys())
    if missing:
        raise RuntimeError(f"Missing ROI symbols in {runner_path}: {sorted(missing)}")
    return found


def sim_bench_so(
    so_path: Path | str,
    kernel: str,
    profile: str = "normal",
    dims: dict[str, int] | tuple[int, int, int] | None = None,
    cold_cache: bool | None = None,
    timeout_s: float = 60.0,
    root: Path | None = None,
    skip_hygiene: bool = False,
) -> SimBenchResult:
    """Run deterministic cycle & cache timing simulation on a riscv64 candidate .so."""
    spec = load_kernel_spec(kernel, root=root)
    symbol = spec["symbol"]
    allowed_externs = set(spec["allowed_externs"]) if "allowed_externs" in spec else None

    hygiene = check_hygiene(so_path, arch="riscv64", symbol=symbol, allowed_externs=allowed_externs)
    if not skip_hygiene and not hygiene.ok:
        return SimBenchResult(
            ok=False,
            kernel=kernel,
            profile=profile,
            failure_type="hygiene",
            details={"errors": hygiene.errors},
        )

    runner = harness_binary("riscv64", root=root)
    if not runner.is_file():
        raise FileNotFoundError(f"RISC-V runner not found: {runner}. Run './scripts/setup.sh'.")
    plugin = perfsim_plugin(root=root)
    if not plugin.is_file():
        raise FileNotFoundError(f"libperfsim.so not found: {plugin}. Run './scripts/setup.sh'.")
    qemu = find_qemu_riscv64(root=root)
    if not qemu:
        raise RuntimeError("qemu-riscv64 not found. Run './scripts/setup.sh'.")
    prof_path = sim_profile_path(profile, root=root)
    roi_pcs = resolve_runner_roi_pcs(str(runner))

    if dims is None:
        d0, d1, d2 = dims_to_d012(kernel, spec["sizes"]["sim"])
    elif isinstance(dims, tuple):
        d0, d1, d2 = dims
    else:
        d0, d1, d2 = dims_to_d012(kernel, dims)

    use_cold = (spec.get("cache_policy", "warm") == "cold") if cold_cache is None else cold_cache
    warmup_iters = 0 if use_cold else 1

    with tempfile.TemporaryDirectory(prefix="tlc_sim_") as tmp:
        out_json = Path(tmp) / "sim_stats.json"
        plugin_arg = (
            f"{plugin},"
            f"profile={prof_path},"
            f"out={out_json},"
            f"roi_enter_pc=0x{roi_pcs['__tlc_roi_enter']:x},"
            f"roi_exit_pc=0x{roi_pcs['__tlc_roi_exit']:x},"
            f"warmup_enter_pc=0x{roi_pcs['__tlc_warmup_enter']:x},"
            f"warmup_exit_pc=0x{roi_pcs['__tlc_warmup_exit']:x},"
            f"cold_cache={'1' if use_cold else '0'}"
        )

        cmd = [qemu]
        sysroot = find_riscv_sysroot()
        if sysroot:
            cmd.extend(["-L", sysroot])
        cmd.extend([
            "-plugin", plugin_arg,
            str(runner),
            "--kernel", kernel,
            "--so", str(Path(so_path).resolve()),
            "--symbol", symbol,
            "--mode", "bench",
            "--dim0", str(d0),
            "--dim1", str(d1),
            "--dim2", str(d2),
            "--warmup", str(warmup_iters),
            "--trials", "1",
            "--roi",
        ])

        try:
            proc = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                env={},
                timeout=timeout_s,
                check=False,
            )
        except subprocess.TimeoutExpired:
            return SimBenchResult(
                ok=False,
                kernel=kernel,
                profile=profile,
                failure_type="timeout",
                details={"timeout_s": timeout_s},
            )

        if proc.returncode < 0:
            sig = -proc.returncode
            try:
                sname = signal.Signals(sig).name
            except ValueError:
                sname = f"SIG{sig}"
            return SimBenchResult(
                ok=False,
                kernel=kernel,
                profile=profile,
                failure_type="crash",
                signal_name=sname,
                stderr=proc.stderr.strip(),
            )

        if not out_json.is_file():
            return SimBenchResult(
                ok=False,
                kernel=kernel,
                profile=profile,
                failure_type="sim_no_output",
                details={"returncode": proc.returncode, "stdout": proc.stdout.strip()},
                stderr=proc.stderr.strip(),
            )

        stats = json.loads(out_json.read_text(encoding="utf-8"))

    if stats.get("tamper_detected"):
        return SimBenchResult(
            ok=False,
            kernel=kernel,
            profile=str(stats.get("profile", profile)),
            tamper_detected=True,
            failure_type="tamper",
            details=stats,
            stderr=proc.stderr.strip(),
        )

    if not stats.get("ok") or proc.returncode != 0:
        return SimBenchResult(
            ok=False,
            kernel=kernel,
            profile=str(stats.get("profile", profile)),
            failure_type="sim_failed",
            details=stats,
            stderr=proc.stderr.strip(),
        )

    return SimBenchResult(
        ok=True,
        kernel=kernel,
        profile=str(stats.get("profile", profile)),
        cycles=int(stats["cycles"]),
        instructions=int(stats["instructions"]),
        ipc=float(stats["ipc"]),
        l1d_hits=int(stats["l1d_hits"]),
        l1d_misses=int(stats["l1d_misses"]),
        l2_hits=int(stats["l2_hits"]),
        l2_misses=int(stats["l2_misses"]),
        dram_accesses=int(stats["dram_accesses"]),
        sb_forwards=int(stats["sb_forwards"]),
        branches=int(stats["branches"]),
        branch_mispredicts=int(stats["branch_mispredicts"]),
        text_size_bytes=hygiene.text_size_bytes,
        roi_entries=int(stats["roi_entries"]),
        warmup_entries=int(stats["warmup_entries"]),
        tamper_detected=False,
        op_counts={k: int(v) for k, v in stats.get("op_counts", {}).items()},
        details=stats,
        stderr=proc.stderr.strip(),
    )
