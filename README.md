# test-llm-codegen

Self-contained benchmark and experiment harness for evaluating LLM-driven low-level code generation across:

- **Frontends**: Direct Assembly (`.s` → `.so`) vs. LLVM IR + `opt`
- **Backends**: Native `x86_64` desktop host (bare-metal `perf_event_open`), Normal RISC-V performance model, and Bizarre/Adversarial RISC-V performance models (e.g., L2 faster than L1, `mul` faster than `add`)

See [design.md](design.md) for the full architecture and experimental design.

## Quickstart (Self-Contained Setup)

```bash
./scripts/setup.sh
uv run tlc doctor
uv run tlc baseline --kernel gemm --arch x86_64
uv run tlc baseline --kernel gemm --arch riscv64
```

## Running Tests

```bash
uv run pytest
```
