"""Sandboxed subprocess interface to kernel_runner_{x86_64,riscv64}."""

from __future__ import annotations

import json
import signal
import subprocess
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from tlc.elf_hygiene import ElfHygieneResult, check_elf_hygiene
from tlc.paths import (
    find_qemu_riscv64,
    find_riscv_sysroot,
    harness_binary,
    load_kernel_spec,
)


def _signal_name(returncode: int) -> str | None:
    if returncode >= 0:
        return None
    sig = -returncode
    try:
        return signal.Signals(sig).name
    except ValueError:
        return f"SIG{sig}"


@dataclass
class FuzzResult:
    ok: bool
    arch: str
    kernel: str
    hygiene: ElfHygieneResult
    failure_type: str | None = None
    signal_name: str | None = None
    cases_passed: int = 0
    max_abs_error: float | None = None
    max_rel_error: float | None = None
    details: dict[str, Any] = field(default_factory=dict)
    stderr: str = ""


@dataclass
class BenchResult:
    ok: bool
    arch: str
    kernel: str
    timer_source: str = ""
    cycles_median: int = 0
    cycles_p10: int = 0
    cycles_min: int = 0
    cycles_max: int = 0
    cycles_iqr: int = 0
    time_ns_median: int = 0
    instructions: int = -1
    ipc: float = -1.0
    l1d_loads: int = -1
    l1d_misses: int = -1
    llc_misses: int = -1
    branch_misses: int = -1
    text_size_bytes: int = 0
    failure_type: str | None = None
    signal_name: str | None = None
    details: dict[str, Any] = field(default_factory=dict)
    stderr: str = ""


def _build_runner_cmd(arch: str, runner_args: list[str], root: Path | None = None) -> list[str]:
    runner = harness_binary(arch, root=root)
    if not runner.is_file():
        raise FileNotFoundError(
            f"Harness binary not found: {runner}. Run './scripts/setup.sh' first."
        )
    if arch == "x86_64":
        return [str(runner), *runner_args]
    if arch == "riscv64":
        qemu = find_qemu_riscv64(root=root)
        if not qemu:
            raise RuntimeError("qemu-riscv64 not found. Install qemu-user or run ./scripts/setup.sh.")
        sysroot = find_riscv_sysroot()
        cmd = [qemu]
        if sysroot:
            cmd.extend(["-L", sysroot])
        cmd.append(str(runner))
        cmd.extend(runner_args)
        return cmd
    raise ValueError(f"Unsupported arch: {arch}")


def fuzz_so(
    so_path: Path | str,
    kernel: str,
    arch: str,
    seed: int = 42,
    num_random: int | None = None,
    timeout_s: float = 15.0,
    root: Path | None = None,
) -> FuzzResult:
    """Run static ELF hygiene followed by isolated differential fuzzing + ABI canary check."""
    spec = load_kernel_spec(kernel, root=root)
    symbol = spec["symbol"]
    hygiene = check_elf_hygiene(so_path, arch=arch, symbol=symbol)
    if not hygiene.ok:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="elf_hygiene",
            details={"errors": hygiene.errors, "undefined_symbols": hygiene.undefined_symbols},
        )

    tol = spec.get("tolerance", {})
    n_rand = num_random if num_random is not None else int(spec["sizes"].get("fuzz_random_count", 40))

    args = [
        "--kernel", kernel,
        "--so", str(Path(so_path).resolve()),
        "--symbol", symbol,
        "--mode", "fuzz",
        "--seed", str(seed),
        "--num-random", str(n_rand),
        "--rtol", str(tol.get("rtol", 1e-9)),
        "--atol", str(tol.get("atol", 1e-11)),
    ]
    cmd = _build_runner_cmd(arch, args, root=root)

    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout_s,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="timeout",
            details={"timeout_s": timeout_s},
        )

    sig = _signal_name(proc.returncode)
    if sig is not None:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="crash",
            signal_name=sig,
            details={"returncode": proc.returncode},
            stderr=proc.stderr.strip(),
        )

    # Also detect qemu-user translating guest fatal signals into 128 + signo
    if proc.returncode > 128 and not proc.stdout.strip():
        sig_num = proc.returncode - 128
        try:
            sname = signal.Signals(sig_num).name
        except ValueError:
            sname = f"SIG{sig_num}"
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="crash",
            signal_name=sname,
            details={"returncode": proc.returncode},
            stderr=proc.stderr.strip(),
        )

    stdout = proc.stdout.strip()
    try:
        payload = json.loads(stdout.splitlines()[-1]) if stdout else {}
    except json.JSONDecodeError:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="runner_protocol_error",
            details={"returncode": proc.returncode, "stdout": stdout},
            stderr=proc.stderr.strip(),
        )

    if payload.get("ok"):
        return FuzzResult(
            ok=True,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            cases_passed=int(payload.get("cases_passed", 0)),
            max_abs_error=payload.get("max_abs_error"),
            max_rel_error=payload.get("max_rel_error"),
            details=payload,
            stderr=proc.stderr.strip(),
        )

    return FuzzResult(
        ok=False,
        arch=arch,
        kernel=kernel,
        hygiene=hygiene,
        failure_type=payload.get("failure_type", "unknown"),
        details=payload,
        stderr=proc.stderr.strip(),
    )


def bench_so(
    so_path: Path | str,
    kernel: str,
    arch: str,
    dims: dict[str, int] | None = None,
    warmup: int = 5,
    trials: int = 21,
    core_id: int = -1,
    cold_cache: bool = False,
    roi_markers: bool = False,
    timeout_s: float = 60.0,
    root: Path | None = None,
) -> BenchResult:
    """Benchmark a validated candidate .so on native x86_64 or qemu-riscv64."""
    spec = load_kernel_spec(kernel, root=root)
    symbol = spec["symbol"]
    hygiene = check_elf_hygiene(so_path, arch=arch, symbol=symbol)
    if not hygiene.ok:
        return BenchResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            failure_type="elf_hygiene",
            details={"errors": hygiene.errors},
        )

    if dims is None:
        size_key = "native" if arch == "x86_64" else "sim"
        dims = spec["sizes"][size_key]

    args = [
        "--kernel", kernel,
        "--so", str(Path(so_path).resolve()),
        "--symbol", symbol,
        "--mode", "bench",
        "--ni", str(dims["ni"]),
        "--nj", str(dims["nj"]),
        "--nk", str(dims["nk"]),
        "--warmup", str(warmup),
        "--trials", str(trials),
        "--core", str(core_id),
    ]
    if cold_cache:
        args.append("--cold-cache")
    if roi_markers:
        args.append("--roi")

    cmd = _build_runner_cmd(arch, args, root=root)

    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout_s,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return BenchResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            failure_type="timeout",
            details={"timeout_s": timeout_s},
        )

    sig = _signal_name(proc.returncode)
    if sig is not None:
        return BenchResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            failure_type="crash",
            signal_name=sig,
            stderr=proc.stderr.strip(),
        )

    stdout = proc.stdout.strip()
    try:
        payload = json.loads(stdout.splitlines()[-1]) if stdout else {}
    except json.JSONDecodeError:
        return BenchResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            failure_type="runner_protocol_error",
            details={"returncode": proc.returncode, "stdout": stdout},
            stderr=proc.stderr.strip(),
        )

    if not payload.get("ok"):
        return BenchResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            failure_type=payload.get("failure_type", "bench_failed"),
            details=payload,
            stderr=proc.stderr.strip(),
        )

    return BenchResult(
        ok=True,
        arch=arch,
        kernel=kernel,
        timer_source=str(payload.get("timer_source", "")),
        cycles_median=int(payload.get("cycles_median", 0)),
        cycles_p10=int(payload.get("cycles_p10", 0)),
        cycles_min=int(payload.get("cycles_min", 0)),
        cycles_max=int(payload.get("cycles_max", 0)),
        cycles_iqr=int(payload.get("cycles_iqr", 0)),
        time_ns_median=int(payload.get("time_ns_median", 0)),
        instructions=int(payload.get("instructions", -1)),
        ipc=float(payload.get("ipc", -1.0)),
        l1d_loads=int(payload.get("l1d_loads", -1)),
        l1d_misses=int(payload.get("l1d_misses", -1)),
        llc_misses=int(payload.get("llc_misses", -1)),
        branch_misses=int(payload.get("branch_misses", -1)),
        text_size_bytes=hygiene.text_size_bytes,
        details=payload,
        stderr=proc.stderr.strip(),
    )
