"""Frontend 2: LLVM IR + opt/llc toolchain (Interactive IR+opt and Strict Pass-Only modes)."""

from __future__ import annotations

import re
import subprocess
from dataclasses import dataclass
from pathlib import Path

from tlc.baselines import _link_object_to_so
from tlc.frontends.asm import BuildResult, extract_code_block
from tlc.paths import find_clang, find_llc, find_opt


# Strict flag allowlists to prevent plugin loading, file writes, or arbitrary shell injection
ALLOWED_OPT_FLAG_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r"^-O[0123sz]$"),
    re.compile(r"^-unroll-count=\d+$"),
    re.compile(r"^-unroll-threshold=\d+$"),
    re.compile(r"^-unroll-allow-partial$"),
    re.compile(r"^-unroll-runtime$"),
    re.compile(r"^-force-vector-width=\d+$"),
    re.compile(r"^-force-vector-interleave=\d+$"),
    re.compile(r"^-vectorize-loops(?:=(?:true|false))?$"),
    re.compile(r"^-vectorize-slp(?:=(?:true|false))?$"),
    re.compile(r"^-slp-threshold=-?\d+$"),
    re.compile(r"^-licm-versioning(?:=(?:true|false))?$"),
    re.compile(r"^-enable-loop-distribute(?:=(?:true|false))?$"),
    re.compile(r"^-enable-loopinterchange(?:=(?:true|false))?$"),
    re.compile(r"^-fp-contract=(?:off|on|fast)$"),
    re.compile(r"^-pass-remarks=[a-zA-Z0-9_.*-]+$"),
    re.compile(r"^-pass-remarks-missed=[a-zA-Z0-9_.*-]+$"),
)

ALLOWED_LLC_FLAG_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r"^-O[0123]$"),
    re.compile(r"^-fp-contract=(?:off|on|fast)$"),
    re.compile(r"^-regalloc=(?:basic|fast|greedy|pbqp)$"),
    re.compile(r"^-enable-misched(?:=(?:true|false))?$"),
    re.compile(r"^-enable-post-misched(?:=(?:true|false))?$"),
    re.compile(r"^-enable-unsafe-fp-math$"),
    re.compile(r"^-enable-no-infs-fp-math$"),
    re.compile(r"^-enable-no-nans-fp-math$"),
    re.compile(r"^-enable-no-signed-zeros-fp-math$"),
    re.compile(r"^-tailcallopt$"),
    re.compile(r"^-align-all-loops=\d+$"),
    re.compile(r"^-align-all-blocks=\d+$"),
)

PASS_PIPELINE_PATTERN = re.compile(r"^[a-zA-Z0-9_<>,()./:=+-]+$")


@dataclass
class OptToolResult:
    ok: bool
    ir_text: str = ""
    remarks: str = ""
    stderr: str = ""


def validate_flags(flags: list[str] | None, patterns: tuple[re.Pattern[str], ...], tool_name: str) -> list[str]:
    clean: list[str] = []
    for f in flags or []:
        tok = f.strip()
        if not tok:
            continue
        if not any(p.match(tok) for p in patterns):
            raise ValueError(f"Disallowed {tool_name} flag: '{tok}'")
        clean.append(tok)
    return clean


def validate_passes(passes: str | None) -> str:
    if not passes or not passes.strip():
        return ""
    p = passes.strip()
    if len(p) > 2048 or not PASS_PIPELINE_PATTERN.match(p):
        raise ValueError(f"Invalid -passes pipeline string: '{p[:120]}'")
    return p


def generate_base_ir(c_path: Path | str, arch: str, out_ll: Path | str | None = None) -> str:
    """
    Generate canonical unoptimized LLVM IR from ref.c WITHOUT stripping !tbaa,
    noalias (restrict), or target ISA attributes:
      clang -O3 -Xclang -disable-llvm-passes -fno-math-errno ... -emit-llvm -S
    """
    clang = find_clang()
    if not clang:
        raise RuntimeError("clang not found on PATH.")

    cmd = [
        clang,
        "-O3",
        "-Xclang",
        "-disable-llvm-passes",
        "-fno-math-errno",
        "-fPIC",
        "-fno-stack-protector",
        "-emit-llvm",
        "-S",
    ]
    if arch == "x86_64":
        cmd.append("-march=native")
    elif arch == "riscv64":
        cmd.extend(["--target=riscv64-linux-gnu", "-march=rv64gc", "-mabi=lp64d"])
    else:
        raise ValueError(f"Unsupported architecture: {arch}")

    cmd.extend([str(c_path), "-o", "-"])
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"Failed generating base LLVM IR:\n{proc.stderr}")

    ir_text = proc.stdout
    if out_ll is not None:
        out_p = Path(out_ll)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(ir_text, encoding="utf-8")
    return ir_text


def run_opt_tool(
    ir_text: str,
    passes: str = "",
    opt_flags: list[str] | None = None,
    timeout_s: float = 15.0,
) -> OptToolResult:
    """Run LLVM opt on IR text and return transformed textual IR + remarks/stderr."""
    opt_bin = find_opt()
    if not opt_bin:
        return OptToolResult(ok=False, stderr="llvm opt not found on PATH.")

    try:
        clean_passes = validate_passes(passes)
        clean_flags = validate_flags(opt_flags, ALLOWED_OPT_FLAG_PATTERNS, "opt")
    except ValueError as exc:
        return OptToolResult(ok=False, stderr=str(exc))

    cmd = [opt_bin, "-S"]
    if clean_passes:
        cmd.append(f"-passes={clean_passes}")
    cmd.extend(clean_flags)
    cmd.extend(["-", "-o", "-"])

    try:
        proc = subprocess.run(
            cmd,
            input=ir_text,
            capture_output=True,
            text=True,
            timeout=timeout_s,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return OptToolResult(ok=False, stderr=f"opt timed out after {timeout_s}s")

    if proc.returncode != 0:
        return OptToolResult(ok=False, stderr=proc.stderr.strip())
    return OptToolResult(ok=True, ir_text=proc.stdout, remarks=proc.stderr.strip())


def build_llvm_candidate(
    base_ir: str,
    arch: str,
    out_dir: Path | str,
    mode: str = "interactive",
    ir_override: str | None = None,
    passes: str = "",
    opt_flags: list[str] | None = None,
    llc_flags: list[str] | None = None,
    stem: str = "candidate",
    timeout_s: float = 20.0,
) -> BuildResult:
    """
    Build candidate.so from LLVM IR + opt + llc.

    Modes:
      - interactive: LLM may edit IR (ir_override), run opt passes, and tune safe opt/llc flags.
      - strict_pass_only: rejects ir_override; applies passes + safe opt/llc flags to unmodified base_ir.
    """
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    if mode not in ("interactive", "strict_pass_only"):
        return BuildResult(ok=False, stderr=f"Invalid llvm_opt mode: {mode}")

    if mode == "strict_pass_only" and ir_override is not None:
        return BuildResult(
            ok=False,
            stderr="strict_pass_only mode forbids manual IR edits (ir_override must be omitted).",
        )

    src_ir = base_ir if ir_override is None else extract_code_block(ir_override, preferred_langs=("llvm", "ll", "ir"))

    try:
        clean_passes = validate_passes(passes)
        clean_opt_flags = validate_flags(opt_flags, ALLOWED_OPT_FLAG_PATTERNS, "opt")
        clean_llc_flags = validate_flags(llc_flags, ALLOWED_LLC_FLAG_PATTERNS, "llc")
    except ValueError as exc:
        return BuildResult(ok=False, stderr=str(exc))

    in_ll_path = out / f"{stem}_in.ll"
    in_ll_path.write_text(src_ir, encoding="utf-8")

    # 1. Run opt (if passes or opt_flags specified; otherwise verify IR via opt -passes=verify)
    opt_res = run_opt_tool(
        src_ir,
        passes=clean_passes or "verify",
        opt_flags=clean_opt_flags,
        timeout_s=timeout_s,
    )
    if not opt_res.ok:
        return BuildResult(ok=False, source_path=in_ll_path, stderr=f"opt failed:\n{opt_res.stderr}")

    opt_ll_path = out / f"{stem}.ll"
    opt_ll_path.write_text(opt_res.ir_text, encoding="utf-8")

    # 2. Lower to object file via llc
    llc_bin = find_llc()
    if not llc_bin:
        return BuildResult(ok=False, source_path=opt_ll_path, stderr="llvm llc not found on PATH.")

    obj_path = out / f"{stem}.o"
    so_path = out / f"{stem}.so"

    llc_cmd = [llc_bin, "-relocation-model=pic", "-filetype=obj"]
    if arch == "x86_64":
        llc_cmd.extend(["-mtriple=x86_64-unknown-linux-gnu", "-mcpu=native"])
    elif arch == "riscv64":
        llc_cmd.extend(["-mtriple=riscv64-unknown-linux-gnu", "-mattr=+m,+a,+f,+d,+c"])
    else:
        return BuildResult(ok=False, source_path=opt_ll_path, stderr=f"Unsupported arch: {arch}")

    # Default -O2 unless user explicitly specifies -O0..-O3
    if not any(f.startswith("-O") for f in clean_llc_flags):
        llc_cmd.append("-O2")
    llc_cmd.extend(clean_llc_flags)
    llc_cmd.extend([str(opt_ll_path), "-o", str(obj_path)])

    try:
        p_llc = subprocess.run(llc_cmd, capture_output=True, text=True, timeout=timeout_s, check=False)
    except subprocess.TimeoutExpired:
        return BuildResult(ok=False, source_path=opt_ll_path, stderr=f"llc timed out after {timeout_s}s")

    if p_llc.returncode != 0:
        obj_path.unlink(missing_ok=True)
        return BuildResult(ok=False, source_path=opt_ll_path, stderr=f"llc failed:\n{p_llc.stderr.strip()}")

    # 3. Link into hardened shared library
    try:
        _link_object_to_so(obj_path, so_path, arch=arch)
    except RuntimeError as exc:
        return BuildResult(ok=False, source_path=opt_ll_path, stderr=str(exc))
    finally:
        obj_path.unlink(missing_ok=True)

    return BuildResult(
        ok=True,
        so_path=so_path,
        source_path=opt_ll_path,
        stderr=opt_res.remarks,
        details={
            "passes": clean_passes,
            "opt_flags": clean_opt_flags,
            "llc_flags": clean_llc_flags,
            "mode": mode,
        },
    )
