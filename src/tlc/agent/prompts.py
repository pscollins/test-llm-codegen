"""White-box prompt templates disclosing full hardware specs, ABI rules, tolerances, and baselines."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from tlc.backends.unified import BackendConfig


ABI_RULES: dict[str, str] = {
    "x86_64": (
        "- Calling convention: System V AMD64 ABI.\n"
        "- Integer/pointer arguments: rdi, rsi, rdx, rcx, r8, r9 (then stack).\n"
        "- Floating-point arguments: xmm0..xmm7.\n"
        "- Callee-saved registers that MUST be preserved: rbx, rbp, r12, r13, r14, r15, rsp.\n"
        "- Stack must remain 16-byte aligned before any call; do not clobber caller stack frame.\n"
        "- RFLAGS.DF MUST be 0 on return; MXCSR control bits (rounding/FTZ/DAZ/masks) MUST be preserved."
    ),
    "riscv64": (
        "- Calling convention: RISC-V LP64D ABI (rv64gc: RV64IMAFDC).\n"
        "- Integer/pointer arguments: a0..a7.\n"
        "- Floating-point arguments: fa0..fa7.\n"
        "- Callee-saved registers that MUST be preserved: sp, s0..s11, fs0..fs11.\n"
        "- Stack must remain 16-byte aligned; do not clobber caller stack frame.\n"
        "- Floating-point rounding mode register `frm` MUST be preserved."
    ),
}


def build_tool_schemas(frontend: str, llvm_mode: str = "interactive") -> list[dict[str, Any]]:
    """Return provider-neutral JSON schemas for the agent's tools."""
    if frontend == "asm":
        return [
            {
                "name": "submit_asm",
                "description": (
                    "Submit a complete target assembly (.s) implementation exporting the kernel symbol "
                    "to be assembled, hygiene-checked, fuzzed, and benchmarked."
                ),
                "parameters": {
                    "type": "object",
                    "properties": {
                        "rationale": {
                            "type": "string",
                            "description": "Brief engineering explanation of the optimization strategy for this step.",
                        },
                        "asm": {
                            "type": "string",
                            "description": "Complete GNU/Clang assembly source exporting the kernel symbol.",
                        },
                    },
                    "required": ["asm"],
                },
            }
        ]

    if frontend == "llvm_opt":
        tools: list[dict[str, Any]] = [
            {
                "name": "run_opt",
                "description": (
                    "Inspect the effect of running LLVM opt passes on LLVM IR without consuming an evaluation step. "
                    "Returns transformed textual IR and any optimization remarks."
                ),
                "parameters": {
                    "type": "object",
                    "properties": {
                        "passes": {
                            "type": "string",
                            "description": "LLVM -passes pipeline string (e.g., 'default<O3>' or 'mem2reg,loop-unroll,gvn').",
                        },
                        "opt_flags": {
                            "type": "array",
                            "items": {"type": "string"},
                            "description": "Optional allowlisted opt flags (e.g., '-unroll-count=4', '-fp-contract=off').",
                        },
                        "ir": {
                            "type": "string",
                            "description": "Optional modified LLVM IR (interactive mode only; omit to use canonical base.ll).",
                        },
                    },
                    "required": ["passes"],
                },
            }
        ]
        submit_props: dict[str, Any] = {
            "rationale": {"type": "string", "description": "Brief explanation of the optimization strategy."},
            "passes": {"type": "string", "description": "LLVM -passes pipeline string to run before llc."},
            "opt_flags": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Optional allowlisted opt flags.",
            },
            "llc_flags": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Optional allowlisted llc flags (e.g., '-O3', '-fp-contract=off', '-regalloc=greedy').",
            },
        }
        if llvm_mode == "interactive":
            submit_props["ir"] = {
                "type": "string",
                "description": (
                    "Optional edited LLVM IR (.ll) with custom loop/alias metadata, IR transforms, or surgical inline asm. "
                    "Omit to build directly from base.ll with the given passes/flags."
                ),
            }
        tools.append({
            "name": "submit_llvm",
            "description": (
                "Compile LLVM IR + opt passes + llc flags into candidate.so, run hygiene, fuzz verification, "
                "and performance evaluation (consumes 1 optimization step)."
            ),
            "parameters": {
                "type": "object",
                "properties": submit_props,
                "required": ["passes"],
            },
        })
        return tools

    raise ValueError(f"Unknown frontend: {frontend}")


def build_whitebox_prompts(
    kernel_spec: dict[str, Any],
    backend: BackendConfig,
    hardware_spec: dict[str, Any],
    baselines: dict[str, Any],
    frontend: str,
    llvm_mode: str = "interactive",
    base_ir: str | None = None,
    max_steps: int = 15,
    prompt_template_path: Path | str | None = None,
) -> tuple[str, str]:
    """Build complete white-box (system_prompt, user_prompt) per design.md Section 8, optionally from a fixed template file."""
    ref_c = Path(kernel_spec["ref_c_path"]).read_text(encoding="utf-8")
    allowed = ", ".join(kernel_spec.get("allowed_externs", []))
    eval_dims = kernel_spec["sizes"][backend.size_key]
    tol = kernel_spec.get("tolerance", {})
    cache_policy = kernel_spec.get("cache_policy", "warm")

    system_prompt = (
        "You are an expert low-level compiler engineer and microarchitecture performance optimizer.\n"
        f"Your objective is to produce the fastest possible valid implementation of `{kernel_spec['symbol']}` "
        f"for target architecture `{backend.arch}` within {max_steps} evaluation steps.\n\n"
        "Hard Requirements:\n"
        "1. Correctness: Your code must work for ARBITRARY runtime dimensions (not just the benchmark size) "
        "and pass dual-alignment PROT_NONE redzone fuzzing (catches SIMD over-reads and over-writes), "
        "PROT_READ input checks, ABI canary checks, and Tier 3 held-out + adjacent-size cliff verification.\n"
        "2. Hygiene: Export the exact C symbol; do NOT emit .init_array/.fini_array constructors, "
        "raw syscall/trap instructions (syscall/int/ecall/ebreak), or ROI sentinel instructions; "
        f"only pure-compute externs {{{allowed}}} are permitted.\n"
        "3. White-Box Hardware Adaptation: Pay close attention to the exact microarchitectural latency, "
        "cache, line-size, ROB, and branch-predictor table below—it may differ radically from standard CPUs! "
        "Use empirical cycle/counter feedback across steps to refine your implementation.\n"
        "4. Always invoke the provided submission tool (or matching JSON schema) to test each candidate."
    )

    hw_json = json.dumps(hardware_spec, indent=2)
    base_lines = [
        f"- {lbl}: {info['cycles']:,} cycles (flags: {' '.join(info['flags'])})"
        for lbl, info in baselines.get("presets", {}).items()
    ]
    best_cyc = baselines.get("best_baseline_cycles", 0)

    base_ir_section = ""
    frontend_instructions = ""
    if frontend == "llvm_opt" and base_ir is not None:
        base_ir_section = (
            "\n## Canonical Starting LLVM IR (`base.ll`, generated via `clang -O3 -Xclang -disable-llvm-passes`)\n"
            "```llvm\n"
            f"{base_ir.strip()}\n"
            "```\n"
        )
        if llvm_mode == "strict_pass_only":
            frontend_instructions = (
                "**Strict Pass-Only Mode**: Do NOT submit edited IR; tune only `passes`, `opt_flags`, and `llc_flags`."
            )
        else:
            frontend_instructions = (
                "**Interactive Mode**: You may call `run_opt` to inspect passes, edit `.ll` IR / metadata / surgical inline asm, "
                "and tune allowlisted `opt_flags` and `llc_flags` before submitting via `submit_llvm`."
            )

    if prompt_template_path is not None:
        tmpl = Path(prompt_template_path).read_text(encoding="utf-8")
        replacements = {
            "{{kernel_name}}": str(kernel_spec["name"]),
            "{{symbol}}": str(kernel_spec["symbol"]),
            "{{frontend}}": frontend,
            "{{llvm_mode_note}}": f" (mode: `{llvm_mode}`)" if frontend == "llvm_opt" else "",
            "{{backend}}": backend.name,
            "{{arch}}": backend.arch,
            "{{eval_dims}}": json.dumps(eval_dims),
            "{{cache_policy}}": str(cache_policy),
            "{{tolerance}}": json.dumps(tol),
            "{{max_steps}}": str(max_steps),
            "{{allowed_externs}}": allowed,
            "{{ref_c}}": ref_c.strip(),
            "{{abi_rules}}": ABI_RULES[backend.arch],
            "{{hardware_spec_json}}": hw_json,
            "{{baselines_table}}": "\n".join(base_lines),
            "{{best_baseline_cycles}}": f"{best_cyc:,}",
            "{{base_ir_section}}": base_ir_section,
            "{{frontend_instructions}}": frontend_instructions,
        }
        rendered = tmpl
        for k, v in replacements.items():
            rendered = rendered.replace(k, v)
        return system_prompt, rendered

    parts = [
        f"## Task: Optimize `{kernel_spec['name']}` (`{kernel_spec['symbol']}`)",
        f"- **Frontend**: `{frontend}`" + (f" (mode: `{llvm_mode}`)" if frontend == "llvm_opt" else ""),
        f"- **Backend**: `{backend.name}` (`{backend.arch}`)",
        f"- **Evaluation Dimensions**: `{json.dumps(eval_dims)}` (must remain correct for all runtime dimensions!)",
        f"- **Cache Policy**: `{cache_policy}`",
        f"- **Numerical Tolerance**: `{json.dumps(tol)}` (associative FP reduction & FMA contraction permitted on finite inputs)",
        "",
        "## Reference C Implementation (`ref.c`)",
        "```c",
        ref_c.strip(),
        "```",
        "",
        "## Target ABI Contract",
        ABI_RULES[backend.arch],
        "",
        "## Complete White-Box Hardware Specification",
        "```json",
        hw_json,
        "```",
        "",
        "## Standard Compiler Baselines (Beat the Best Standard Baseline!)",
        *base_lines,
        f"  -> **Best Standard Baseline Denominator**: `{best_cyc:,} cycles`",
    ]
    if base_ir_section:
        parts.append(base_ir_section)
    if frontend_instructions:
        parts.append(frontend_instructions)
    parts.append("\nProduce your Step 1 candidate now by calling the submission tool.")
    return system_prompt, "\n".join(parts)
