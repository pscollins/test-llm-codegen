"""Compile and evaluate clang -O0/-O2/-O3 baselines for a benchmark kernel."""

from __future__ import annotations

import subprocess
import tempfile
from dataclasses import dataclass
from pathlib import Path

from tlc.harness_runner import BenchResult, FuzzResult, bench_so, fuzz_so
from tlc.paths import find_clang, find_riscv_gcc, load_kernel_spec


@dataclass
class BaselineEntry:
    opt_level: str
    so_path: str
    fuzz: FuzzResult
    bench: BenchResult | None = None


def compile_c_to_so(
    c_path: Path | str,
    out_so: Path | str,
    arch: str,
    opt_level: str = "-O3",
    extra_flags: list[str] | None = None,
) -> Path:
    """Compile a pure C kernel into a standalone zero-UND shared library (.so)."""
    out = Path(out_so)
    out.parent.mkdir(parents=True, exist_ok=True)
    flags = [
        opt_level,
        "-fPIC",
        "-ffreestanding",
        "-fno-builtin",
        "-fno-stack-protector",
        "-shared",
        "-nostdlib",
        *(extra_flags or []),
    ]

    if arch == "x86_64":
        clang = find_clang()
        if not clang:
            raise RuntimeError("clang not found on PATH.")
        cmd = [clang, "-march=native", *flags, str(c_path), "-o", str(out)]
    elif arch == "riscv64":
        clang = find_clang()
        rv_gcc = find_riscv_gcc()
        if clang and rv_gcc:
            # Compile object with clang (consistent LLVM codegen), link shared lib with riscv64-linux-gnu-gcc -nostdlib
            obj = out.with_suffix(".o")
            c_cmd = [
                clang,
                "--target=riscv64-linux-gnu",
                "-march=rv64gc",
                "-mabi=lp64d",
                opt_level,
                "-fPIC",
                "-ffreestanding",
                "-fno-builtin",
                "-fno-stack-protector",
                *(extra_flags or []),
                "-c",
                str(c_path),
                "-o",
                str(obj),
            ]
            p1 = subprocess.run(c_cmd, capture_output=True, text=True, check=False)
            if p1.returncode != 0:
                raise RuntimeError(f"clang riscv64 compile failed:\n{p1.stderr}")
            l_cmd = [rv_gcc, "-shared", "-nostdlib", str(obj), "-o", str(out)]
            p2 = subprocess.run(l_cmd, capture_output=True, text=True, check=False)
            obj.unlink(missing_ok=True)
            if p2.returncode != 0:
                raise RuntimeError(f"riscv64 link failed:\n{p2.stderr}")
            return out
        if rv_gcc:
            cmd = [rv_gcc, "-march=rv64gc", "-mabi=lp64d", *flags, str(c_path), "-o", str(out)]
        else:
            raise RuntimeError("Neither clang+riscv64-linux-gnu-gcc nor riscv64-linux-gnu-gcc found.")
    else:
        raise ValueError(f"Unsupported architecture: {arch}")

    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"Compile failed ({' '.join(cmd)}):\n{proc.stderr}")
    return out


def compile_asm_to_so(
    asm_path: Path | str,
    out_so: Path | str,
    arch: str,
) -> Path:
    """Assemble a .s file into a standalone zero-UND shared library (.so)."""
    out = Path(out_so)
    out.parent.mkdir(parents=True, exist_ok=True)
    obj = out.with_suffix(".o")

    if arch == "x86_64":
        clang = find_clang()
        if not clang:
            raise RuntimeError("clang not found on PATH.")
        p1 = subprocess.run([clang, "-c", str(asm_path), "-o", str(obj)], capture_output=True, text=True, check=False)
        if p1.returncode != 0:
            raise RuntimeError(f"x86_64 assembly failed:\n{p1.stderr}")
        p2 = subprocess.run([clang, "-shared", "-nostdlib", str(obj), "-o", str(out)], capture_output=True, text=True, check=False)
        obj.unlink(missing_ok=True)
        if p2.returncode != 0:
            raise RuntimeError(f"x86_64 link failed:\n{p2.stderr}")
        return out

    if arch == "riscv64":
        clang = find_clang()
        rv_gcc = find_riscv_gcc()
        if not rv_gcc:
            raise RuntimeError("riscv64-linux-gnu-gcc not found on PATH.")
        if clang:
            p1 = subprocess.run(
                [clang, "--target=riscv64-linux-gnu", "-march=rv64gc", "-mabi=lp64d", "-c", str(asm_path), "-o", str(obj)],
                capture_output=True,
                text=True,
                check=False,
            )
        else:
            p1 = subprocess.run(
                [rv_gcc, "-march=rv64gc", "-mabi=lp64d", "-c", str(asm_path), "-o", str(obj)],
                capture_output=True,
                text=True,
                check=False,
            )
        if p1.returncode != 0:
            raise RuntimeError(f"riscv64 assembly failed:\n{p1.stderr}")
        p2 = subprocess.run([rv_gcc, "-shared", "-nostdlib", str(obj), "-o", str(out)], capture_output=True, text=True, check=False)
        obj.unlink(missing_ok=True)
        if p2.returncode != 0:
            raise RuntimeError(f"riscv64 link failed:\n{p2.stderr}")
        return out

    raise ValueError(f"Unsupported architecture: {arch}")


def run_baselines(
    kernel: str,
    arch: str,
    opt_levels: list[str] | None = None,
    warmup: int = 3,
    trials: int = 11,
    core_id: int = -1,
    out_dir: Path | None = None,
    root: Path | None = None,
) -> list[BaselineEntry]:
    """Compile, fuzz-verify, and benchmark standard compiler baselines."""
    spec = load_kernel_spec(kernel, root=root)
    levels = opt_levels or ["-O0", "-O2", "-O3"]

    tmp_ctx = None
    if out_dir is None:
        tmp_ctx = tempfile.TemporaryDirectory(prefix=f"tlc_base_{kernel}_{arch}_")
        work_dir = Path(tmp_ctx.name)
    else:
        work_dir = Path(out_dir)
        work_dir.mkdir(parents=True, exist_ok=True)

    results: list[BaselineEntry] = []
    try:
        for lvl in levels:
            tag = lvl.lstrip("-")
            so_path = work_dir / f"{kernel}_{arch}_{tag}.so"
            compile_c_to_so(spec["ref_c_path"], so_path, arch=arch, opt_level=lvl)
            fres = fuzz_so(so_path, kernel=kernel, arch=arch, root=root)
            bres = None
            if fres.ok:
                bres = bench_so(
                    so_path,
                    kernel=kernel,
                    arch=arch,
                    warmup=warmup,
                    trials=trials,
                    core_id=core_id,
                    root=root,
                )
            results.append(BaselineEntry(opt_level=lvl, so_path=str(so_path), fuzz=fres, bench=bres))
    finally:
        if tmp_ctx is not None:
            tmp_ctx.cleanup()

    return results
