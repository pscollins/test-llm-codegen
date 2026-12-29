"""Repo-local path and toolchain discovery (zero hardcoded host paths)."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from pathlib import Path
from typing import Any


def find_repo_root(start: Path | None = None) -> Path:
    """Locate the repository root by walking upward for pyproject.toml + benchmarks/."""
    env_root = os.environ.get("TLC_ROOT")
    if env_root:
        p = Path(env_root).resolve()
        if (p / "benchmarks").is_dir():
            return p

    cur = (start or Path(__file__).resolve()).resolve()
    if cur.is_file():
        cur = cur.parent
    for candidate in [cur, *cur.parents]:
        if (candidate / "pyproject.toml").is_file() and (candidate / "benchmarks").is_dir():
            return candidate
    raise RuntimeError("Could not locate test-llm-codegen repository root.")


def toolchain_dir(root: Path | None = None) -> Path:
    return (root or find_repo_root()) / ".toolchain"


def harness_binary(arch: str, root: Path | None = None) -> Path:
    if arch not in ("x86_64", "riscv64"):
        raise ValueError(f"Unsupported architecture: {arch}")
    return toolchain_dir(root) / "bin" / f"kernel_runner_{arch}"


def oracle_binary(root: Path | None = None) -> Path:
    return toolchain_dir(root) / "bin" / "ref_oracle_x86_64"


def perfsim_plugin(root: Path | None = None) -> Path:
    return toolchain_dir(root) / "lib" / "libperfsim.so"


def sim_profile_path(profile: str, root: Path | None = None) -> Path:
    p = Path(profile)
    if p.is_file():
        return p.resolve()
    r = root or find_repo_root()
    cand = r / "sim" / "profiles" / (profile if profile.endswith(".json") else f"{profile}.json")
    if not cand.is_file():
        raise FileNotFoundError(f"Simulator hardware profile not found: {cand}")
    return cand


def list_sim_profiles(root: Path | None = None) -> list[str]:
    pdir = (root or find_repo_root()) / "sim" / "profiles"
    if not pdir.is_dir():
        return []
    return sorted(p.stem for p in pdir.glob("*.json"))


def find_tool(names: list[str], prefer_toolchain: bool = True, root: Path | None = None) -> str | None:
    """Find the first available executable among candidate names."""
    if prefer_toolchain:
        tbin = toolchain_dir(root) / "bin"
        for name in names:
            local = tbin / name
            if local.is_file() and os.access(local, os.X_OK):
                return str(local)
    for name in names:
        found = shutil.which(name)
        if found:
            return found
    return None


def find_clang() -> str | None:
    return find_tool(["clang", "clang-21", "clang-20", "clang-19", "clang-18", "clang-17"], prefer_toolchain=False)


def find_opt() -> str | None:
    return find_tool(["opt", "opt-21", "opt-20", "opt-19", "opt-18", "opt-17"], prefer_toolchain=False)


def find_llc() -> str | None:
    return find_tool(["llc", "llc-21", "llc-20", "llc-19", "llc-18", "llc-17"], prefer_toolchain=False)


def find_lld() -> str | None:
    return find_tool(["ld.lld", "ld.lld-21", "ld.lld-20", "ld.lld-19", "ld.lld-18", "ld.lld-17"], prefer_toolchain=False)


def find_llvm_readelf() -> str | None:
    return find_tool(
        ["llvm-readelf", "llvm-readelf-21", "llvm-readelf-20", "llvm-readelf-19", "llvm-readelf-18", "readelf"],
        prefer_toolchain=False,
    )


def find_llvm_objdump(arch: str | None = None) -> str | None:
    candidates = ["llvm-objdump", "llvm-objdump-21", "llvm-objdump-20", "llvm-objdump-19", "llvm-objdump-18"]
    if arch == "riscv64":
        candidates.append("riscv64-linux-gnu-objdump")
    candidates.append("objdump")
    return find_tool(candidates, prefer_toolchain=False)


def find_riscv_gcc() -> str | None:
    return find_tool(["riscv64-linux-gnu-gcc"], prefer_toolchain=False)


def find_qemu_riscv64(root: Path | None = None) -> str | None:
    return find_tool(["qemu-riscv64"], prefer_toolchain=True, root=root)


def find_riscv_sysroot() -> str | None:
    """Locate the riscv64 glibc sysroot for qemu-riscv64 -L."""
    env_sys = os.environ.get("TLC_RISCV_SYSROOT")
    if env_sys and Path(env_sys).is_dir():
        return env_sys
    for candidate in ("/usr/riscv64-linux-gnu", "/usr/riscv64-linux-gnu/sys-root"):
        if Path(candidate).is_dir():
            return candidate
    rv_gcc = find_riscv_gcc()
    if rv_gcc:
        proc = subprocess.run(
            [rv_gcc, "-print-sysroot"],
            capture_output=True,
            text=True,
            check=False,
        )
        out = proc.stdout.strip()
        if out and Path(out).is_dir():
            return out
    return None


def load_kernel_spec(kernel: str, root: Path | None = None) -> dict[str, Any]:
    r = root or find_repo_root()
    spec_path = r / "benchmarks" / kernel / "spec.json"
    if not spec_path.is_file():
        raise FileNotFoundError(f"Kernel spec not found: {spec_path}")
    data = json.loads(spec_path.read_text(encoding="utf-8"))
    data["ref_c_path"] = str(r / "benchmarks" / kernel / "ref.c")
    return data


def list_kernels(root: Path | None = None) -> list[str]:
    bdir = (root or find_repo_root()) / "benchmarks"
    if not bdir.is_dir():
        return []
    return sorted(p.name for p in bdir.iterdir() if p.is_dir() and (p / "spec.json").is_file())


def dims_to_d012(kernel: str, dims: dict[str, int]) -> tuple[int, int, int]:
    """Map kernel-specific spec dimension dict to canonical (d0, d1, d2) CLI integers."""
    if kernel == "gemm":
        return (int(dims["ni"]), int(dims["nj"]), int(dims["nk"]))
    if kernel in ("2mm", "cholesky", "bicg", "mvt", "floyd_warshall"):
        return (int(dims["n"]), 1, 1)
    if kernel in ("trmm", "atax"):
        return (int(dims["m"]), int(dims["n"]), 1)
    if kernel in ("jacobi-2d", "seidel-2d", "fdtd-2d"):
        return (int(dims["tsteps"]), int(dims["n"]), 1)
    if kernel in ("chacha20_stream", "crc32_buf"):
        return (int(dims["len"]), 1, 1)
    if kernel == "binary_search_batch":
        return (int(dims["n_arr"]), int(dims["n_queries"]), 1)
    raise ValueError(f"Unknown kernel dimension mapping: {kernel}")
