"""Sandboxed subprocess interface to kernel_runner_{x86_64,riscv64} and out-of-process ref_oracle (all 14 kernels)."""

from __future__ import annotations

import functools
import json
import math
import signal
import struct
import subprocess
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from tlc.hygiene import HygieneResult, check_hygiene
from tlc.paths import (
    dims_to_d012,
    find_qemu_riscv64,
    find_riscv_sysroot,
    harness_binary,
    load_kernel_spec,
    oracle_binary,
)


ABI_REGS: dict[str, list[str]] = {
    "x86_64": ["rbx", "rbp", "r12", "r13", "r14", "r15"],
    "riscv64": [
        *[f"s{i}" for i in range(12)],
        *[f"fs{i}" for i in range(12)],
    ],
}

MAGIC_ORACLE = 0x544C4353  # "TLCS" v2 multi-kernel oracle stream
MAGIC_CAND = 0x544C4344    # "TLCD" v2 multi-kernel candidate stream
# fuzz_record_hdr_t: 12 x 32-bit fields = 48 bytes
FUZZ_REC_STRUCT = struct.Struct("<IIIiiiIIIIII")

DTYPE_F64 = 0
DTYPE_I32 = 1
DTYPE_U32 = 2
DTYPE_U8 = 3


def _signal_name(returncode: int) -> str | None:
    if returncode >= 0:
        return None
    sig = -returncode
    try:
        return signal.Signals(sig).name
    except ValueError:
        return f"SIG{sig}"


def _decode_clobbered_regs(arch: str, mask: int) -> list[str]:
    regs = ABI_REGS.get(arch, [])
    return [regs[i] for i in range(len(regs)) if mask & (1 << i)]


def _decode_flags_or_fp(arch: str, bits: int) -> list[str]:
    out: list[str] = []
    if arch == "x86_64":
        if bits & 1:
            out.append("RFLAGS.DF!=0")
        if bits & 2:
            out.append("MXCSR_control_modified")
    elif arch == "riscv64":
        if bits & 1:
            out.append("frm_modified")
    return out


@dataclass
class FuzzResult:
    ok: bool
    arch: str
    kernel: str
    hygiene: HygieneResult
    failure_type: str | None = None
    signal_name: str | None = None
    cases_passed: int = 0
    placements_checked: int = 0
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
    pmu_multiplexed: bool = False
    cycles_median: int = 0
    cycles_p10: int = 0
    cycles_min: int = 0
    cycles_max: int = 0
    cycles_iqr: int = 0
    time_ns_median: int = 0
    instructions: int = -1
    ipc: float = -1.0
    l1d_misses: int = -1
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


@functools.lru_cache(maxsize=64)
def _compute_oracle_outputs(
    oracle_path: str,
    kernel: str,
    seed: int,
    num_random: int,
    custom_dims_str: str = "",
) -> list[tuple[tuple[int, int, int], int, bytes]]:
    """Run out-of-process ref_oracle_x86_64 and parse golden outputs as raw bytes + dtype."""
    cmd = [
        oracle_path,
        "--kernel", kernel,
        "--seed", str(seed),
        "--num-random", str(num_random),
    ]
    if custom_dims_str:
        cmd.extend(["--custom-dims", custom_dims_str])
    proc = subprocess.run(cmd, capture_output=True, env={}, timeout=30.0, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"ref_oracle failed (rc={proc.returncode}): {proc.stderr.decode(errors='replace')}")

    buf = proc.stdout
    if len(buf) < 8:
        raise RuntimeError("ref_oracle produced truncated header.")
    magic, total_cases = struct.unpack_from("<II", buf, 0)
    if magic != MAGIC_ORACLE:
        raise RuntimeError(f"ref_oracle bad magic: 0x{magic:08x}")

    pos = 8
    cases: list[tuple[tuple[int, int, int], int, bytes]] = []
    for _ in range(total_cases):
        d0, d1, d2, out_dtype, n_bytes = struct.unpack_from("<iiiii", buf, pos)
        pos += 20
        raw = buf[pos : pos + n_bytes]
        pos += n_bytes
        cases.append(((d0, d1, d2), out_dtype, raw))
    return cases


def _compare_outputs(
    out_dtype: int,
    exp_raw: bytes,
    cand_raw: bytes,
    rtol: float,
    atol: float,
) -> tuple[bool, int | None, Any, Any, float, float]:
    """Compare raw output buffers. Returns (matched, bad_idx, expected, actual, max_abs, max_rel)."""
    if out_dtype != DTYPE_F64:
        if exp_raw == cand_raw:
            return (True, None, None, None, 0.0, 0.0)
        fmt = {DTYPE_I32: "<i", DTYPE_U32: "<I", DTYPE_U8: "<B"}[out_dtype]
        step = struct.calcsize(fmt)
        n_elem = len(exp_raw) // step
        for idx in range(n_elem):
            ev = struct.unpack_from(fmt, exp_raw, idx * step)[0]
            av = struct.unpack_from(fmt, cand_raw, idx * step)[0]
            if ev != av:
                return (False, idx, ev, av, float(abs(av - ev)), 1.0)
        return (False, 0, None, None, 1.0, 1.0)

    n_elem = len(exp_raw) // 8
    exp_vals = struct.unpack(f"<{n_elem}d", exp_raw)
    cand_vals = struct.unpack(f"<{n_elem}d", cand_raw)
    max_abs = 0.0
    max_rel = 0.0
    for idx in range(n_elem):
        expected = exp_vals[idx]
        actual = cand_vals[idx]
        exp_nan = math.isnan(expected)
        act_nan = math.isnan(actual)
        exp_inf = math.isinf(expected)
        act_inf = math.isinf(actual)
        if exp_nan or act_nan:
            if exp_nan != act_nan:
                return (False, idx, expected, actual, float("nan"), float("nan"))
        elif exp_inf or act_inf:
            if not (exp_inf and act_inf and ((expected > 0) == (actual > 0))):
                return (False, idx, expected, actual, float("inf"), float("inf"))
        else:
            abs_err = abs(actual - expected)
            denom = abs(expected)
            rel_err = (abs_err / denom) if denom > 0.0 else abs_err
            if abs_err > atol + rtol * denom:
                return (False, idx, expected, actual, abs_err, rel_err)
            if abs_err > max_abs:
                max_abs = abs_err
            if rel_err > max_rel:
                max_rel = rel_err
    return (True, None, None, None, max_abs, max_rel)


def fuzz_so(
    so_path: Path | str,
    kernel: str,
    arch: str,
    seed: int = 42,
    num_random: int | None = None,
    custom_dims: list[tuple[int, int, int]] | None = None,
    timeout_s: float = 20.0,
    root: Path | None = None,
    skip_hygiene: bool = False,
) -> FuzzResult:
    """Run static ELF/disassembly hygiene followed by seccomp-sandboxed out-of-process differential fuzzing."""
    spec = load_kernel_spec(kernel, root=root)
    symbol = spec["symbol"]
    allowed_externs = set(spec["allowed_externs"]) if "allowed_externs" in spec else None

    hygiene = check_hygiene(so_path, arch=arch, symbol=symbol, allowed_externs=allowed_externs)
    if not skip_hygiene and not hygiene.ok:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="hygiene",
            details={
                "errors": hygiene.errors,
                "undefined_symbols": hygiene.undefined_symbols,
                "forbidden_instructions": hygiene.forbidden_instructions,
            },
        )

    tol = spec.get("tolerance", {})
    rtol = float(tol.get("rtol", 1e-9))
    atol = float(tol.get("atol", 1e-11))
    n_rand = num_random if num_random is not None else int(spec["sizes"].get("fuzz_random_count", 30))
    custom_dims_str = ";".join(f"{a},{b},{c}" for a, b, c in custom_dims) if custom_dims else ""

    oracle = oracle_binary(root=root)
    if not oracle.is_file():
        raise FileNotFoundError(f"Oracle binary not found: {oracle}. Run './scripts/setup.sh' first.")
    golden_cases = _compute_oracle_outputs(str(oracle), kernel, seed, n_rand, custom_dims_str)

    args = [
        "--kernel", kernel,
        "--so", str(Path(so_path).resolve()),
        "--symbol", symbol,
        "--mode", "fuzz",
        "--seed", str(seed),
        "--num-random", str(n_rand),
    ]
    if custom_dims_str:
        args.extend(["--custom-dims", custom_dims_str])
    cmd = _build_runner_cmd(arch, args, root=root)

    try:
        proc = subprocess.run(cmd, capture_output=True, env={}, timeout=timeout_s, check=False)
    except subprocess.TimeoutExpired:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="timeout",
            details={"timeout_s": timeout_s},
        )

    stderr_str = proc.stderr.decode("utf-8", errors="replace").strip()

    sig = _signal_name(proc.returncode)
    if sig is not None:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="seccomp_violation" if sig == "SIGSYS" else "crash",
            signal_name=sig,
            details={"returncode": proc.returncode},
            stderr=stderr_str,
        )

    if proc.returncode > 128 and len(proc.stdout) < 8:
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
            failure_type="seccomp_violation" if sname == "SIGSYS" else "crash",
            signal_name=sname,
            details={"returncode": proc.returncode},
            stderr=stderr_str,
        )

    buf = proc.stdout
    if len(buf) < 8:
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="runner_error",
            details={"returncode": proc.returncode, "stderr": stderr_str},
            stderr=stderr_str,
        )

    magic, total_cases = struct.unpack_from("<II", buf, 0)
    if magic != MAGIC_CAND or total_cases != len(golden_cases):
        return FuzzResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            hygiene=hygiene,
            failure_type="runner_protocol_error",
            details={"magic": hex(magic), "total_cases": total_cases, "expected_cases": len(golden_cases)},
            stderr=stderr_str,
        )

    pos = 8
    global_max_abs = 0.0
    global_max_rel = 0.0
    placements_checked = 0

    for tc in range(total_cases):
        exp_dims, exp_dtype, exp_raw = golden_cases[tc]
        for expected_placement in (0, 1):
            if pos + FUZZ_REC_STRUCT.size > len(buf):
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="truncated_output",
                    details={"case_index": tc, "placement": expected_placement, "returncode": proc.returncode},
                    stderr=stderr_str,
                )

            (
                status, case_idx, placement, d0, d1, d2,
                out_dtype, n_bytes,
                clobber_mask, sp_corrupted, stack_canary_bad, flags_or_fp_bad,
            ) = FUZZ_REC_STRUCT.unpack_from(buf, pos)
            pos += FUZZ_REC_STRUCT.size

            placement_name = "start_aligned" if placement == 0 else "end_aligned"

            if status == 1:
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="abi_violation",
                    details={
                        "case_index": case_idx,
                        "placement": placement_name,
                        "dims": [d0, d1, d2],
                        "clobbered_regs": _decode_clobbered_regs(arch, clobber_mask),
                        "sp_corrupted": bool(sp_corrupted),
                        "stack_canary_corrupted": bool(stack_canary_bad),
                        "flags_or_fp_violations": _decode_flags_or_fp(arch, flags_or_fp_bad),
                    },
                    stderr=stderr_str,
                )

            if status == 2:
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="buffer_canary",
                    details={
                        "case_index": case_idx,
                        "placement": placement_name,
                        "dims": [d0, d1, d2],
                    },
                    stderr=stderr_str,
                )

            if (d0, d1, d2) != exp_dims or out_dtype != exp_dtype or n_bytes != len(exp_raw):
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="runner_protocol_error",
                    details={"dims": [d0, d1, d2], "expected_dims": list(exp_dims), "n_bytes": n_bytes},
                    stderr=stderr_str,
                )

            if pos + n_bytes > len(buf):
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="truncated_output",
                    details={"case_index": tc, "placement": placement_name},
                    stderr=stderr_str,
                )

            cand_raw = buf[pos : pos + n_bytes]
            pos += n_bytes

            matched, bad_idx, exp_v, act_v, m_abs, m_rel = _compare_outputs(
                out_dtype, exp_raw, cand_raw, rtol=rtol, atol=atol
            )
            if not matched:
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="mismatch",
                    details={
                        "case_index": tc,
                        "placement": placement_name,
                        "dims": [d0, d1, d2],
                        "flat_index": bad_idx,
                        "expected": exp_v,
                        "actual": act_v,
                        "abs_error": m_abs,
                        "rel_error": m_rel,
                    },
                    stderr=stderr_str,
                )

            if m_abs > global_max_abs:
                global_max_abs = m_abs
            if m_rel > global_max_rel:
                global_max_rel = m_rel
            placements_checked += 1

    return FuzzResult(
        ok=True,
        arch=arch,
        kernel=kernel,
        hygiene=hygiene,
        cases_passed=total_cases,
        placements_checked=placements_checked,
        max_abs_error=global_max_abs,
        max_rel_error=global_max_rel,
        details={"cases_passed": total_cases, "placements_checked": placements_checked},
        stderr=stderr_str,
    )


def bench_so(
    so_path: Path | str,
    kernel: str,
    arch: str,
    dims: dict[str, int] | tuple[int, int, int] | None = None,
    size_key: str | None = None,
    warmup: int = 5,
    trials: int = 31,
    core_id: int = -1,
    cold_cache: bool | None = None,
    roi_markers: bool = False,
    timeout_s: float = 60.0,
    root: Path | None = None,
) -> BenchResult:
    """Benchmark a validated candidate .so under seccomp with out-of-ROI golden restoration."""
    spec = load_kernel_spec(kernel, root=root)
    symbol = spec["symbol"]
    allowed_externs = set(spec["allowed_externs"]) if "allowed_externs" in spec else None
    hygiene = check_hygiene(so_path, arch=arch, symbol=symbol, allowed_externs=allowed_externs)
    if not hygiene.ok:
        return BenchResult(
            ok=False,
            arch=arch,
            kernel=kernel,
            failure_type="hygiene",
            details={"errors": hygiene.errors},
        )

    if dims is None:
        key = size_key or ("native" if arch == "x86_64" else "sim")
        d0, d1, d2 = dims_to_d012(kernel, spec["sizes"][key])
    elif isinstance(dims, tuple):
        d0, d1, d2 = dims
    else:
        d0, d1, d2 = dims_to_d012(kernel, dims)

    use_cold = (spec.get("cache_policy", "warm") == "cold") if cold_cache is None else cold_cache

    args = [
        "--kernel", kernel,
        "--so", str(Path(so_path).resolve()),
        "--symbol", symbol,
        "--mode", "bench",
        "--dim0", str(d0),
        "--dim1", str(d1),
        "--dim2", str(d2),
        "--warmup", str(warmup),
        "--trials", str(trials),
        "--core", str(core_id),
    ]
    if use_cold:
        args.append("--cold-cache")
    if roi_markers:
        args.append("--roi")

    cmd = _build_runner_cmd(arch, args, root=root)

    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, env={}, timeout=timeout_s, check=False)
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
            failure_type="seccomp_violation" if sig == "SIGSYS" else "crash",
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
        pmu_multiplexed=bool(payload.get("pmu_multiplexed", False)),
        cycles_median=int(payload.get("cycles_median", 0)),
        cycles_p10=int(payload.get("cycles_p10", 0)),
        cycles_min=int(payload.get("cycles_min", 0)),
        cycles_max=int(payload.get("cycles_max", 0)),
        cycles_iqr=int(payload.get("cycles_iqr", 0)),
        time_ns_median=int(payload.get("time_ns_median", 0)),
        instructions=int(payload.get("instructions", -1)),
        ipc=float(payload.get("ipc", -1.0)),
        l1d_misses=int(payload.get("l1d_misses", -1)),
        branch_misses=int(payload.get("branch_misses", -1)),
        text_size_bytes=hygiene.text_size_bytes,
        details=payload,
        stderr=proc.stderr.strip(),
    )
