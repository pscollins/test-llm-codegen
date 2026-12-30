# Fixed White-Box Codegen Experiment Prompt

## Task: Optimize `{{kernel_name}}` (`{{symbol}}`)
- **Frontend**: `{{frontend}}`{{llvm_mode_note}}
- **Backend**: `{{backend}}` (`{{arch}}`)
- **Evaluation Dimensions**: `{{eval_dims}}` (your implementation MUST remain valid for arbitrary runtime dimensions!)
- **Cache Policy**: `{{cache_policy}}`
- **Numerical Tolerance**: `{{tolerance}}` (associative FP reduction & FMA contraction permitted on finite inputs)
- **Step Budget**: `{{max_steps}}` evaluation steps

## Hard Rules
1. **Arbitrary Runtime Dimensions**: Do NOT specialize exclusively for `{{eval_dims}}` with a slow fallback; Tier 3 verification checks unseen seeds and flags $>3\times$ performance cliffs on adjacent dimensions (`N-1`, `N+1`).
2. **ABI & Memory Safety**: Preserve all callee-saved registers, stack pointer alignment, caller stack frame, and FP control state (`RFLAGS.DF == 0` & `MXCSR` on `x86_64`; `frm` on `riscv64`). Buffers are tested under dual-alignment `PROT_NONE` redzones (catching SIMD over-reads and over-writes) and `PROT_READ` inputs.
3. **ELF & Disassembly Hygiene**: Export `{{symbol}}`. Do NOT emit `.init_array`/`.fini_array` constructors, raw syscall/trap instructions (`syscall`, `int`, `ecall`, `ebreak`), or ROI sentinel encodings. Allowed external symbols: `{{allowed_externs}}`.
4. **White-Box Hardware Adaptation**: Optimize specifically for the microarchitectural parameters disclosed below—they may differ radically from standard CPUs.

## Reference C Implementation (`ref.c`)
```c
{{ref_c}}
```

## Target ABI Contract
{{abi_rules}}

## Complete White-Box Hardware Specification
```json
{{hardware_spec_json}}
```

## Standard Compiler Baselines
{{baselines_table}}
- **Best Standard Baseline Denominator**: `{{best_baseline_cycles}} cycles`
{{base_ir_section}}
{{frontend_instructions}}

Produce your Step 1 candidate now.
