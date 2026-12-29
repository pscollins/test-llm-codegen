"""Compile and evaluate clang -O0/-O2/-O3/-O3-ffast-math baselines for a benchmark kernel."""

from __future__ import annotations

import subprocess
import tempfile
from dataclasses import dataclass
from pathlib import Path

from tlc.backends.riscv_sim import SimBenchResult, sim_bench_so
from tlc.harness_runner import BenchResult, FuzzResult, bench_so, fuzz_so
from tlc.paths import find_clang, find_lld, find_riscv_gcc, load_kernel_spec, perfsim_plugin


BASELINE_PRESETS: dict[str, list[str]] = {
    "O0": ["-O0"],
    "O2": ["-O2"],
    "O3": ["-O3"],
    "O3_fast": [
        "-O3",
        "-ffp-contract=fast",
        "-fno-math-errno",
        "-fassociative-math",
        "-fno-signed-zeros",
        "-fno-trapping-math",
    ],
}

SHARED_LINK_FLAGS = [
    "-shared",
    "-nostartfiles",
    "-nodefaultlibs",
    "-Wl,-z,noexecstack",
    "-Wl,-Bsymbolic",
]


@dataclass
class BaselineEntry:
    label: str
    flags: list[str]
    so_path: str
    fuzz: FuzzResult
    bench: BenchResult | None = None
    sim: SimBenchResult | None = None


def _link_object_to_so(obj: Path, out: Path, arch: str) -> Path:
    if arch == "x86_64":
        clang = find_clang()
        if not clang:
            raise RuntimeError("clang not found on PATH.")
        cmd = [clang, *SHARED_LINK_FLAGS, str(obj), "-o", str(out)]
    elif arch == "riscv64":
        clang = find_clang()
        lld = find_lld()
        rv_gcc = find_riscv_gcc()
        if clang and lld:
            cmd = [
                clang,
                "--target=riscv64-linux-gnu",
                "-march=rv64gc",
                "-mabi=lp64d",
                f"-fuse-ld={lld}",
                *SHARED_LINK_FLAGS,
                str(obj),
                "-o",
                str(out),
            ]
        elif rv_gcc:
            cmd = [rv_gcc, *SHARED_LINK_FLAGS, str(obj), "-o", str(out)]
        else:
            raise RuntimeError("Need either clang+ld.lld or riscv64-linux-gnu-gcc to link riscv64 .so.")
    else:
        raise ValueError(f"Unsupported architecture: {arch}")

    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"Link failed ({' '.join(cmd)}):\n{proc.stderr}")
    return out


def compile_c_to_so(
    c_path: Path | str,
    out_so: Path | str,
    arch: str,
    opt_flags: list[str] | str = "-O3",
    extra_flags: list[str] | None = None,
) -> Path:
    """Compile a pure C kernel into a standalone hardened shared library (.so)."""
    out = Path(out_so)
    out.parent.mkdir(parents=True, exist_ok=True)
    obj = out.with_suffix(".o")
    oflags = [opt_flags] if isinstance(opt_flags, str) else list(opt_flags)
    common_compile = [
        *oflags,
        "-fPIC",
        "-fno-stack-protector",
        *(extra_flags or []),
        "-c",
        str(c_path),
        "-o",
        str(obj),
    ]

    clang = find_clang()
    if arch == "x86_64":
        if not clang:
            raise RuntimeError("clang not found on PATH.")
        cmd = [clang, "-march=native", *common_compile]
    elif arch == "riscv64":
        if clang:
            cmd = [
                clang,
                "--target=riscv64-linux-gnu",
                "-march=rv64gc",
                "-mabi=lp64d",
                *common_compile,
            ]
        else:
            rv_gcc = find_riscv_gcc()
            if not rv_gcc:
                raise RuntimeError("Neither clang nor riscv64-linux-gnu-gcc found.")
            cmd = [rv_gcc, "-march=rv64gc", "-mabi=lp64d", *common_compile]
    else:
        raise ValueError(f"Unsupported architecture: {arch}")

    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        obj.unlink(missing_ok=True)
        raise RuntimeError(f"Compile failed ({' '.join(cmd)}):\n{proc.stderr}")

    try:
        return _link_object_to_so(obj, out, arch=arch)
    finally:
        obj.unlink(missing_ok=True)


def compile_asm_to_so(
    asm_path: Path | str,
    out_so: Path | str,
    arch: str,
) -> Path:
    """Assemble a .s file into a standalone hardened shared library (.so)."""
    out = Path(out_so)
    out.parent.mkdir(parents=True, exist_ok=True)
    obj = out.with_suffix(".o")

    clang = find_clang()
    if arch == "x86_64":
        if not clang:
            raise RuntimeError("clang not found on PATH.")
        cmd = [clang, "-c", str(asm_path), "-o", str(obj)]
    elif arch == "riscv64":
        if clang:
            cmd = [
                clang,
                "--target=riscv64-linux-gnu",
                "-march=rv64gc",
                "-mabi=lp64d",
                "-c",
                str(asm_path),
                "-o",
                str(obj),
            ]
        else:
            rv_gcc = find_riscv_gcc()
            if not rv_gcc:
                raise RuntimeError("Neither clang nor riscv64-linux-gnu-gcc found.")
            cmd = [rv_gcc, "-march=rv64gc", "-mabi=lp64d", "-c", str(asm_path), "-o", str(obj)]
    else:
        raise ValueError(f"Unsupported architecture: {arch}")

    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        obj.unlink(missing_ok=True)
        raise RuntimeError(f"Assembly failed ({' '.join(cmd)}):\n{proc.stderr}")

    try:
        return _link_object_to_so(obj, out, arch=arch)
    finally:
        obj.unlink(missing_ok=True)


def run_baselines(
    kernel: str,
    arch: str,
    presets: list[str] | None = None,
    size_key: str | None = None,
    profile: str | None = None,
    warmup: int = 5,
    trials: int = 31,
    core_id: int = -1,
    out_dir: Path | None = None,
    root: Path | None = None,
) -> list[BaselineEntry]:
    """Compile, fuzz-verify, and benchmark standard compiler baselines (-O0/-O2/-O3/-O3_fast)."""
    spec = load_kernel_spec(kernel, root=root)
    preset_names = presets or ["O0", "O2", "O3", "O3_fast"]
    use_sim = (arch == "riscv64") and (profile is not None or perfsim_plugin(root=root).is_file())
    sim_profile = profile or "normal"

    tmp_ctx = None
    if out_dir is None:
        tmp_ctx = tempfile.TemporaryDirectory(prefix=f"tlc_base_{kernel}_{arch}_")
        work_dir = Path(tmp_ctx.name)
    else:
        work_dir = Path(out_dir)
        work_dir.mkdir(parents=True, exist_ok=True)

    results: list[BaselineEntry] = []
    try:
        for name in preset_names:
            flags = BASELINE_PRESETS[name] if name in BASELINE_PRESETS else [name]
            tag = name.lstrip("-")
            so_path = work_dir / f"{kernel}_{arch}_{tag}.so"
            compile_c_to_so(spec["ref_c_path"], so_path, arch=arch, opt_flags=flags)
            fres = fuzz_so(so_path, kernel=kernel, arch=arch, root=root)
            bres = None
            sres = None
            if fres.ok:
                if use_sim:
                    sres = sim_bench_so(so_path, kernel=kernel, profile=sim_profile, root=root)
                else:
                    bres = bench_so(
                        so_path,
                        kernel=kernel,
                        arch=arch,
                        size_key=size_key,
                        warmup=warmup,
                        trials=trials,
                        core_id=core_id,
                        root=root,
                    )
            results.append(BaselineEntry(label=name, flags=flags, so_path=str(so_path), fuzz=fres, bench=bres, sim=sres))
    finally:
        if tmp_ctx is not None:
            tmp_ctx.cleanup()

    return results
