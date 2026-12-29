"""Frontend 1: Direct Assembly (.s -> hardened candidate.so)."""

from __future__ import annotations

import re
from dataclasses import dataclass
from pathlib import Path

from tlc.baselines import compile_asm_to_so


@dataclass
class BuildResult:
    ok: bool
    so_path: Path | None = None
    source_path: Path | None = None
    stderr: str = ""
    details: dict | None = None


def extract_code_block(text: str, preferred_langs: tuple[str, ...] = ("asm", "s", "gas", "llvm", "ll")) -> str:
    """Extract fenced code block if present, otherwise return stripped text."""
    pattern = re.compile(r"```([a-zA-Z0-9_+-]*)\n(.*?)```", re.DOTALL)
    matches = pattern.findall(text)
    if not matches:
        return text.strip()
    for lang, body in matches:
        if lang.lower() in preferred_langs:
            return body.strip()
    return matches[-1][1].strip()


def build_asm_candidate(
    asm_source: str,
    arch: str,
    out_dir: Path | str,
    stem: str = "candidate",
) -> BuildResult:
    """Write assembly source to disk and assemble + link into a hardened .so."""
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    clean_asm = extract_code_block(asm_source, preferred_langs=("asm", "s", "gas", "riscv", "x86asm"))
    if not clean_asm.endswith("\n"):
        clean_asm += "\n"
    # Ensure non-executable stack note is present so linker never emits RWE GNU_STACK
    if ".note.GNU-stack" not in clean_asm:
        clean_asm += '.section .note.GNU-stack,"",@progbits\n'

    asm_path = out / f"{stem}.s"
    so_path = out / f"{stem}.so"
    asm_path.write_text(clean_asm, encoding="utf-8")

    try:
        compile_asm_to_so(asm_path, so_path, arch=arch)
    except RuntimeError as exc:
        return BuildResult(ok=False, so_path=None, source_path=asm_path, stderr=str(exc))

    return BuildResult(ok=True, so_path=so_path, source_path=asm_path, stderr="")
