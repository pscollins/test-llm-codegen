"""Sandboxed subprocess interface to kernel_runner_{x86_64,riscv64} and out-of-process ref_oracle."""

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

MAGIC_ORACLE = 0x544C4352  # "TLCR"
MAGIC_CAND = 0x544C4343    # "TLCC"
# fuzz_record_hdr_t: 10 x 32-bit fields = 40 bytes
FUZZ_REC_STRUCT = struct.Struct("<IIIiiiIIII")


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


@functools.lru_cache(maxsize=16)
def _compute_oracle_outputs(
    oracle_path: str,
    kernel: str,
    seed: int,
    num_random: int,
) -> list[tuple[tuple[int, int, int], tuple[float, ...]]]:
    """Run out-of-process ref_oracle_x86_64 and parse golden outputs."""
    proc = subprocess.run(
        [
            oracle_path,
            "--kernel", kernel,
            "--seed", str(seed),
            "--num-random", str(num_random),
        ],
        capture_output=True,
        env={},
        timeout=30.0,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"ref_oracle failed (rc={proc.returncode}): {proc.stderr.decode(errors='replace')}")

    buf = proc.stdout
    if len(buf) < 8:
        raise RuntimeError("ref_oracle produced truncated header.")
    magic, total_cases = struct.unpack_from("<II", buf, 0)
    if magic != MAGIC_ORACLE:
        raise RuntimeError(f"ref_oracle bad magic: 0x{magic:08x}")

    pos = 8
    cases: list[tuple[tuple[int, int, int], tuple[float, ...]]] = []
    for _ in range(total_cases):
        ni, nj, nk = struct.unpack_from("<iii", buf, pos)
        pos += 12
        n_elem = ni * nj
        vals = struct.unpack_from(f"<{n_elem}d", buf, pos)
        pos += n_elem * 8
        cases.append(((ni, nj, nk), vals))
    return cases


def fuzz_so(
    so_path: Path | str,
    kernel: str,
    arch: str,
    seed: int = 42,
    num_random: int | None = None,
    timeout_s: float = 15.0,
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
    n_rand = num_random if num_random is not None else int(spec["sizes"].get("fuzz_random_count", 40))

    oracle = oracle_binary(root=root)
    if not oracle.is_file():
        raise FileNotFoundError(f"Oracle binary not found: {oracle}. Run './scripts/setup.sh' first.")
    golden_cases = _compute_oracle_outputs(str(oracle), kernel, seed, n_rand)

    args = [
        "--kernel", kernel,
        "--so", str(Path(so_path).resolve()),
        "--symbol", symbol,
        "--mode", "fuzz",
        "--seed", str(seed),
        "--num-random", str(n_rand),
    ]
    cmd = _build_runner_cmd(arch, args, root=root)

    try:
        # Always scrub env={} so .env API keys are never exposed to candidate code
        proc = subprocess.run(
            cmd,
            capture_output=True,
            env={},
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

    # qemu-user translates guest fatal signals to 128 + signo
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
        exp_dims, exp_vals = golden_cases[tc]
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
                status, case_idx, placement, ni, nj, nk,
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
                        "dims": [ni, nj, nk],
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
                        "dims": [ni, nj, nk],
                        "buffer": "C",
                    },
                    stderr=stderr_str,
                )

            if (ni, nj, nk) != exp_dims:
                return FuzzResult(
                    ok=False,
                    arch=arch,
                    kernel=kernel,
                    hygiene=hygiene,
                    failure_type="runner_protocol_error",
                    details={"dims": [ni, nj, nk], "expected_dims": list(exp_dims)},
                    stderr=stderr_str,
                )

            n_elem = ni * nj
            n_bytes = n_elem * 8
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

            cand_vals = struct.unpack_from(f"<{n_elem}d", buf, pos)
            pos += n_bytes

            for idx in range(n_elem):
                expected = exp_vals[idx]
                actual = cand_vals[idx]
                exp_nan = math.isnan(expected)
                act_nan = math.isnan(actual)
                exp_inf = math.isinf(expected)
                act_inf = math.isinf(actual)

                mismatch = False
                abs_err = 0.0
                rel_err = 0.0
                if exp_nan or act_nan:
                    mismatch = exp_nan != act_nan
                elif exp_inf or act_inf:
                    mismatch = not (exp_inf and act_inf and ((expected > 0) == (actual > 0)))
                else:
                    abs_err = abs(actual - expected)
                    denom = abs(expected)
                    rel_err = (abs_err / denom) if denom > 0.0 else abs_err
                    if abs_err > atol + rtol * denom:
                        mismatch = True
                    if abs_err > global_max_abs:
                        global_max_abs = abs_err
                    if rel_err > global_max_rel:
                        global_max_rel = rel_err

                if mismatch:
                    return FuzzResult(
                        ok=False,
                        arch=arch,
                        kernel=kernel,
                        hygiene=hygiene,
                        failure_type="mismatch",
                        details={
                            "case_index": tc,
                            "placement": placement_name,
                            "dims": [ni, nj, nk],
                            "flat_index": idx,
                            "row": idx // nj,
                            "col": idx % nj,
                            "expected": expected,
                            "actual": actual,
                            "abs_error": abs_err,
                            "rel_error": rel_err,
                        },
                        stderr=stderr_str,
                    )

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
    dims: dict[str, int] | None = None,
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
        dims = spec["sizes"][key]

    use_cold = (spec.get("cache_policy", "warm") == "cold") if cold_cache is None else cold_cache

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
    if use_cold:
        args.append("--cold-cache")
    if roi_markers:
        args.append("--roi")

    cmd = _build_runner_cmd(arch, args, root=root)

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
