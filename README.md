# test-llm-codegen

Self-contained, portable benchmark and experiment harness for evaluating LLM-driven low-level code generation across a **2 × 3 factorial matrix**:

- **Frontends**:
  1. `asm`: Direct Assembly (`.s` → hardened `.so`)
  2. `llvm_opt`: LLVM IR + `opt` / `llc` toolchain (`interactive` default or `strict_pass_only` ablation)
- **Backends**:
  1. `native_x86` (Backend A): Bare-metal desktop `x86_64` execution with pinned physical core & non-multiplexed 4-PMC `perf_event_open`
  2. `riscv_normal` (Backend B): Deterministic RV64GC QEMU TCG timing & cache model (`libperfsim.so`, `normal.json`)
  3. `riscv_combo_alien` (Backend C): Identical ISA/ABI/oracle with inverted cache + inverted ALU costs (`combo_alien.json`; plus single-axis ablations `inverted_cache`, `inverted_alu`, `zero_branch_slow_load`)
- **Benchmark Suite**: 14 vendored runtime-strided `restrict` C kernels (10 adapted from PolyBench/C 4.2.1 + 4 integer/bitwise/control kernels).

See [design.md](design.md) for the full architecture, security model, and evaluation methodology.

## Desktop Quickstart (Self-Contained Setup)

### 1. Prerequisites (Linux `x86_64` Desktop)
- `clang` / `llvm` (`opt`, `llc`, `ld.lld`, `llvm-readelf`, `llvm-objdump`)
- `gcc-riscv64-linux-gnu` + `libc6-dev-riscv64-cross`
- `meson`, `ninja`, `pkg-config`, `libglib2.0-dev` (for the one-time repo-local QEMU 9.1.2 build)
- `python3` (≥ 3.10) + `uv`

### 2. One-Command Repo-Local Bootstrap
Builds `kernel_runner_{x86_64,riscv64}`, `ref_oracle_x86_64`, SHA256-pinned `qemu-riscv64` 9.1.2 (`--enable-plugins`), and `libperfsim.so` strictly inside `.toolchain/`:

```bash
./scripts/setup.sh
```

### 3. Preflight & Desktop PMU Check
```bash
uv run tlc doctor
# If perf_event_paranoid > 1 on your desktop, enable hardware PMU counters:
# sudo sysctl -w kernel.perf_event_paranoid=1
```

### 4. Inspect Suite & Baselines
```bash
uv run tlc list
uv run tlc baseline --kernel gemm --arch x86_64
uv run tlc baseline --kernel gemm --arch riscv64 --profile normal
uv run tlc baseline --kernel gemm --arch riscv64 --profile combo_alien
```

### 5. Running Experiments & Reports
Configure your provider key in `.env` (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, or `OPENAI_BASE_URL` for local `vLLM`/`llama.cpp`/`Ollama`):

```bash
# Dry-run experiment matrix plan (no LLM calls)
uv run tlc sweep --config configs/primary_2x3.yaml --dry-run

# Run a single trajectory
uv run tlc run --kernel gemm --frontend llvm_opt --backend riscv_combo_alien --model anthropic:claude-sonnet-4-5 --steps 15

# Run a full matrix sweep (resumable, runs Tier 3 held-out + cliff checks)
uv run tlc sweep --config configs/primary_2x3.yaml

# Aggregate geometric mean speedups, Pass@1/Pass@T, and B <-> C cross-profile gain
uv run tlc report --runs-dir runs/primary_2x3 --cross-eval
```

## Verification Suite

```bash
uv run pytest -v
```
