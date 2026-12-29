"""Static ELF hygiene checker for candidate shared libraries (.so)."""

from __future__ import annotations

import re
import shutil
import subprocess
from dataclasses import dataclass, field
from pathlib import Path


EXPECTED_MACHINE = {
    "x86_64": "Advanced Micro Devices X86-64",
    "riscv64": "RISC-V",
}


@dataclass
class ElfHygieneResult:
    ok: bool
    arch: str
    symbol: str
    text_size_bytes: int = 0
    errors: list[str] = field(default_factory=list)
    undefined_symbols: list[str] = field(default_factory=list)


def _run_readelf(args: list[str], so_path: Path) -> str:
    readelf = shutil.which("readelf")
    if not readelf:
        raise RuntimeError("readelf not found on PATH (install binutils).")
    proc = subprocess.run(
        [readelf, "-W", *args, str(so_path)],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"readelf {' '.join(args)} failed: {proc.stderr.strip()}")
    return proc.stdout


def check_elf_hygiene(
    so_path: Path | str,
    arch: str,
    symbol: str,
    allowed_undef: set[str] | None = None,
) -> ElfHygieneResult:
    """Verify ELF type, target ISA, exported symbol, no W+X segments, and no forbidden UND symbols."""
    path = Path(so_path)
    res = ElfHygieneResult(ok=False, arch=arch, symbol=symbol)
    if not path.is_file():
        res.errors.append(f"Shared library does not exist: {path}")
        return res

    if arch not in EXPECTED_MACHINE:
        res.errors.append(f"Unsupported architecture: {arch}")
        return res

    allowed = allowed_undef or set()

    try:
        hdr = _run_readelf(["-h"], path)
        phdr = _run_readelf(["-l"], path)
        shdr = _run_readelf(["-S"], path)
        dynsyms = _run_readelf(["--dyn-syms"], path)
    except RuntimeError as exc:
        res.errors.append(str(exc))
        return res

    # 1. ELF type must be DYN (shared object)
    if not re.search(r"Type:\s+DYN\b", hdr):
        res.errors.append("ELF is not a shared object (Type != DYN).")

    # 2. Target machine check
    expected_mach = EXPECTED_MACHINE[arch]
    if f"Machine:" not in hdr or expected_mach not in hdr:
        m = re.search(r"Machine:\s+(.+)", hdr)
        got = m.group(1).strip() if m else "unknown"
        res.errors.append(f"Wrong ELF machine: expected '{expected_mach}', got '{got}'.")

    # 3. Forbid writable + executable (RWE / WE) program headers
    for line in phdr.splitlines():
        stripped = line.strip()
        if stripped.startswith(("LOAD", "GNU_STACK")):
            # Flags appear near end of line like 'R E', 'RW', 'RWE', 'WE'
            if re.search(r"\bR?WE\b", stripped):
                res.errors.append(f"Forbidden writable+executable ELF segment: {stripped}")

    # 4. Extract .text size in bytes
    for line in shdr.splitlines():
        # [Nr] Name Type Address Off Size ...
        m = re.search(r"\[\s*\d+\]\s+\.text\s+\S+\s+[0-9a-fA-F]+\s+[0-9a-fA-F]+\s+([0-9a-fA-F]+)", line)
        if m:
            res.text_size_bytes = int(m.group(1), 16)
            break

    # 5. Inspect dynamic symbol table: verify target symbol exported & no forbidden UND symbols
    found_target = False
    for line in dynsyms.splitlines():
        # Num: Value Size Type Bind Vis Ndx Name
        m = re.match(
            r"^\s*\d+:\s+[0-9a-fA-F]+\s+\d+\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s*(.*)$",
            line,
        )
        if not m:
            continue
        sym_type, bind, _vis, ndx, raw_name = m.groups()
        name = raw_name.split("@")[0].strip()
        if not name:
            continue

        if ndx == "UND":
            if name not in allowed:
                res.undefined_symbols.append(name)
        elif name == symbol:
            if bind in ("GLOBAL", "WEAK") and sym_type in ("FUNC", "NOTYPE"):
                found_target = True
            else:
                res.errors.append(
                    f"Symbol '{symbol}' has invalid binding/type: bind={bind}, type={sym_type}."
                )

    if not found_target:
        res.errors.append(f"Target symbol '{symbol}' is not exported in .dynsym.")

    if res.undefined_symbols:
        res.errors.append(
            f"Forbidden undefined external symbols: {', '.join(sorted(set(res.undefined_symbols)))}"
        )

    res.ok = len(res.errors) == 0
    return res
