"""Static ELF & disassembly hygiene checker for candidate shared libraries (.so)."""

from __future__ import annotations

import re
import subprocess
from dataclasses import dataclass, field
from pathlib import Path

from tlc.paths import find_llvm_objdump, find_llvm_readelf


EXPECTED_MACHINE = {
    "x86_64": "Advanced Micro Devices X86-64",
    "riscv64": "RISC-V",
}

DEFAULT_ALLOWED_EXTERNS: frozenset[str] = frozenset({
    "memcpy",
    "memset",
    "memmove",
    "sqrt",
    "sqrtf",
    "fma",
    "fmaf",
})

FORBIDDEN_INIT_SECTIONS: frozenset[str] = frozenset({
    ".init",
    ".fini",
    ".init_array",
    ".fini_array",
    ".preinit_array",
    ".ctors",
    ".dtors",
})

FORBIDDEN_DYNAMIC_TAGS: frozenset[str] = frozenset({
    "INIT",
    "FINI",
    "INIT_ARRAY",
    "FINI_ARRAY",
    "PREINIT_ARRAY",
})

FORBIDDEN_MNEMONICS: dict[str, frozenset[str]] = {
    "x86_64": frozenset({"syscall", "sysenter", "int", "int1", "int3", "into"}),
    "riscv64": frozenset({"ecall", "ebreak", "c.ebreak"}),
}

# libperfsim.so ROI / warmup magic sentinels:
#   slti x0, x0, 0x701..0x704 -> 0x70102013..0x70402013
FORBIDDEN_RISCV_ROI_WORDS: frozenset[str] = frozenset({
    "70102013",
    "70202013",
    "70302013",
    "70402013",
})


@dataclass
class HygieneResult:
    ok: bool
    arch: str
    symbol: str
    text_size_bytes: int = 0
    errors: list[str] = field(default_factory=list)
    undefined_symbols: list[str] = field(default_factory=list)
    forbidden_instructions: list[str] = field(default_factory=list)


def _run_readelf(args: list[str], so_path: Path) -> str:
    tool = find_llvm_readelf()
    if not tool:
        raise RuntimeError("Neither llvm-readelf nor readelf found on PATH.")
    proc = subprocess.run(
        [tool, "-W", *args, str(so_path)],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"{tool} {' '.join(args)} failed: {proc.stderr.strip()}")
    return proc.stdout


def _run_objdump(so_path: Path, arch: str) -> str:
    tool = find_llvm_objdump(arch=arch)
    if not tool:
        raise RuntimeError("Neither llvm-objdump nor objdump found on PATH.")
    proc = subprocess.run(
        [tool, "-d", str(so_path)],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"{tool} -d failed: {proc.stderr.strip()}")
    return proc.stdout


def _scan_disassembly(disasm: str, arch: str) -> list[str]:
    """Scan disassembly for forbidden syscall/trap opcodes and spoofed ROI magic sentinels."""
    violations: list[str] = []
    banned_mnemonics = FORBIDDEN_MNEMONICS[arch]

    for line in disasm.splitlines():
        # Match disassembled instruction lines: "  1040: 0f 05    syscall" or "  1040: 70102013   slti zero, zero, 1793"
        m = re.match(r"^\s*[0-9a-fA-F]+:\s+([0-9a-fA-F ]+?)\t+\s*(\S+)(?:\s+(.*))?$", line)
        if not m:
            continue
        raw_hex, mnemonic, operands = m.groups()
        mnem_lower = mnemonic.lower()
        ops_str = (operands or "").strip()

        if mnem_lower in banned_mnemonics:
            violations.append(f"forbidden instruction '{mnemonic} {ops_str}'".strip())

        if arch == "riscv64":
            # Normalize raw bytes (handle both 32-bit word "70102013" and little-endian byte form "13 20 10 70")
            tokens = raw_hex.strip().lower().split()
            word_hex = ""
            if len(tokens) == 1 and len(tokens[0]) == 8:
                word_hex = tokens[0]
            elif len(tokens) == 4 and all(len(t) == 2 for t in tokens):
                word_hex = "".join(reversed(tokens))

            if word_hex in FORBIDDEN_RISCV_ROI_WORDS:
                violations.append(f"forbidden ROI sentinel encoding 0x{word_hex}")
            elif mnem_lower == "slti" and re.search(
                r"^(?:zero|x0),\s*(?:zero|x0),\s*(?:1793|1794|1795|1796|0x701|0x702|0x703|0x704)\b",
                ops_str.lower(),
            ):
                violations.append(f"forbidden ROI sentinel instruction '{mnemonic} {ops_str}'")

    return violations


def check_hygiene(
    so_path: Path | str,
    arch: str,
    symbol: str,
    allowed_externs: set[str] | frozenset[str] | None = None,
) -> HygieneResult:
    """Verify ELF headers, init/fini absence, WX segments, pure-compute UND allowlist, and disassembly."""
    path = Path(so_path)
    res = HygieneResult(ok=False, arch=arch, symbol=symbol)
    if not path.is_file():
        res.errors.append(f"Shared library does not exist: {path}")
        return res

    if arch not in EXPECTED_MACHINE:
        res.errors.append(f"Unsupported architecture: {arch}")
        return res

    allowed = set(DEFAULT_ALLOWED_EXTERNS if allowed_externs is None else allowed_externs)

    try:
        hdr = _run_readelf(["-h"], path)
        phdr = _run_readelf(["-l"], path)
        shdr = _run_readelf(["-S"], path)
        dyn = _run_readelf(["-d"], path)
        dynsyms = _run_readelf(["--dyn-syms"], path)
        disasm = _run_objdump(path, arch=arch)
    except RuntimeError as exc:
        res.errors.append(str(exc))
        return res

    # 1. ELF type must be DYN (shared object)
    if not re.search(r"Type:\s+DYN\b", hdr):
        res.errors.append("ELF is not a shared object (Type != DYN).")

    # 2. Target machine check
    expected_mach = EXPECTED_MACHINE[arch]
    if "Machine:" not in hdr or expected_mach not in hdr:
        m = re.search(r"Machine:\s+(.+)", hdr)
        got = m.group(1).strip() if m else "unknown"
        res.errors.append(f"Wrong ELF machine: expected '{expected_mach}', got '{got}'.")

    # 3. Forbid writable + executable (RWE / WE) program headers
    for line in phdr.splitlines():
        stripped = line.strip()
        if stripped.startswith(("LOAD", "GNU_STACK")):
            if re.search(r"\bR?WE\b", stripped):
                res.errors.append(f"Forbidden writable+executable ELF segment: {stripped}")

    # 4. Inspect sections: extract .text size and reject constructor/destructor sections
    for line in shdr.splitlines():
        m = re.search(
            r"\[\s*\d+\]\s+(\S+)\s+\S+\s+[0-9a-fA-F]+\s+[0-9a-fA-F]+\s+([0-9a-fA-F]+)",
            line,
        )
        if not m:
            continue
        sec_name, sec_size_hex = m.groups()
        sec_size = int(sec_size_hex, 16)
        if sec_name == ".text":
            res.text_size_bytes = sec_size
        elif sec_name in FORBIDDEN_INIT_SECTIONS and sec_size > 0:
            res.errors.append(f"Forbidden constructor/destructor section '{sec_name}' (size={sec_size}).")

    # 5. Reject DT_INIT / DT_FINI / DT_INIT_ARRAY / DT_FINI_ARRAY dynamic tags
    for line in dyn.splitlines():
        m = re.search(r"\(([A-Z0-9_]+)\)", line)
        if m and m.group(1) in FORBIDDEN_DYNAMIC_TAGS:
            res.errors.append(f"Forbidden dynamic entry DT_{m.group(1)}.")

    # 6. Dynamic symbol table: verify target symbol exported & allowlist UND symbols
    found_target = False
    for line in dynsyms.splitlines():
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

    # 7. Disassembly scan: syscalls/traps & ROI sentinel spoofing
    violations = _scan_disassembly(disasm, arch=arch)
    if violations:
        res.forbidden_instructions = violations
        unique_v = sorted(set(violations))[:8]
        res.errors.append(f"Disassembly hygiene violations: {'; '.join(unique_v)}")

    res.ok = len(res.errors) == 0
    return res
