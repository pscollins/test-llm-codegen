# Design Document: `test-llm-codegen`

## 1. Overview & Experimental Matrix

`test-llm-codegen` is a **self-contained, portable** benchmark and experiment package for evaluating LLM-driven low-level code generation and performance optimization. It is designed to be developed and unit-tested anywhere, then cloned and executed bare-metal on a Linux desktop (e.g., AMD Zen 5/6) for actual performance experiments with zero hardcoded machine paths or global system mutations.

In every step of an optimization loop, the LLM produces a target-architecture **shared library (`candidate.so`)** exporting a single C-ABI symbol (`kernel_<name>`), which the harness dynamically loads via `dlopen` / `dlsym`, verifies with a differential fuzzer + ABI checker, and profiles on the target backend.

We evaluate a **2 × 3 factorial matrix**:

| | **Backend A: Native Host (`x86_64`)** | **Backend B: RISC-V Normal Model** | **Backend C: RISC-V Bizarre Model** |
| :--- | :--- | :--- | :--- |
| **Frontend 1: Direct ASM** | C ref → LLM writes `x86_64` `.s` → `.so` | C ref → LLM writes `riscv64` `.s` → `.so` | C ref → LLM writes `riscv64` `.s` → `.so` |
| **Frontend 2: LLVM + `opt`** | C ref → LLVM IR + `opt` tool → `llc` → `.so` | C ref → LLVM IR + `opt` tool → `llc` → `.so` | C ref → LLVM IR + `opt` tool → `llc` → `.so` |

### Core Hypotheses
- **Native vs. Normal Sim (A vs. B)**: Compares optimization on real out-of-order `x86_64` desktop hardware (e.g., AMD Zen 5/6) against a clean, deterministic RISC-V performance model.
- **Normal vs. Bizarre Sim (B vs. C)**: Keeps ISA, kernels, ABI, and correctness oracle identical while inverting microarchitectural costs (e.g., L2 faster than L1, `mul` faster than `add`, zero branch penalty). Standard compilers (`clang -O3`) and memorized LLM pretraining heuristics perform poorly under C, cleanly isolating genuine adaptation to performance feedback and novel hardware specs.
- **Direct ASM vs. LLVM + `opt` (1 vs. 2)**: Compares raw ISA codegen against steering and augmenting an industrial compiler middle-end (`llvm-opt`).

---

## 2. Self-Contained Desktop Packaging & Portability

Because real performance experiments will run on a user's Linux desktop rather than a fixed cloud VM, the repository is structured as a standalone, reproducible package:

### Zero Global State & One-Command Bootstrap
- **Python package (`pyproject.toml` + `uv.lock`)**: Exposes a single CLI entry point (`tlc` / `uv run tlc`) with all Python dependencies locked and isolated in `.venv/`.
- **Repo-local toolchain (`.toolchain/`)**: `./scripts/setup.sh` builds all native artifacts locally inside the repository without modifying `/usr/local` or relying on distro-specific QEMU build flags:
  1. Compiles `kernel_runner_x86_64` (native) and `kernel_runner_riscv64` (cross-compiled) into `.toolchain/bin/`.
  2. Downloads a pinned QEMU source tarball into `.toolchain/src/` and builds a minimal `riscv64-linux-user` binary with `--enable-plugins` into `.toolchain/bin/qemu-riscv64` (~2 min one-time build, avoiding the common distro issue where packaged `qemu-user` disables TCG plugins).
  3. Builds the custom TCG timing simulator plugin into `.toolchain/lib/libperfsim.so`.
  4. *(Optional pure-Rust fallback)*: If avoiding even a one-time QEMU build is ever preferred, the simulator interface behind `src/backends/riscv_sim.py` is decoupled so a self-contained Rust RV64GC ELF loader + timing interpreter could be swapped in without changing any harness, frontend, or agent code.
- **Minimal desktop prerequisites**: `clang`/`llvm` (`opt`, `llc`, `lld`), `python3` + `uv`, `gcc-riscv64-linux-gnu` (for `kernel_runner_riscv64` sysroot), and standard C build tools (`make`, `ninja`, `meson`, `pkg-config`, `glib2-dev`) for the one-time QEMU build.
- **Portable run bundles**: Every experiment writes all configs, compiled `.s`/`.ll`/`.so` artifacts, trajectories, and host provenance (`metadata.json` capturing CPU model, ISA flags, kernel version, LLVM version, CPU governor, and git commit SHA) into a self-contained directory `runs/<run_id>/`.

### Desktop Preflight Command (`tlc doctor`)
Before running experiments on the desktop, `tlc doctor` inspects the local machine and reports readiness:
- **Host CPU & Compiler**: Auto-detects CPU model, physical core topology (avoiding Core 0 and SMT siblings for pinning), supported ISA extensions (`AVX2`, `AVX-512`, etc. via `-march=native` — nothing hardcoded), and verifies `clang` / `opt` / `llc` versions.
- **Hardware Counter Permissions**: Tests `perf_event_open` directly. If blocked by `kernel.perf_event_paranoid`, prints the exact `sysctl` command to enable hardware PMU counters (and supports an explicit fallback to `rdtscp` + `CLOCK_MONOTONIC_RAW` with a visible warning).
- **Noise Controls**: Reports current CPU frequency governor (`performance` vs. `powersave`) and boost status so desktop runs can be kept low-variance.
- **RISC-V Simulator Check**: Verifies `.toolchain/bin/qemu-riscv64` loads `.toolchain/lib/libperfsim.so` and passes a smoke timing run.

### Model Provider Independence
- Configured purely via environment variables (or a gitignored `.env` file) and CLI flags: supports Anthropic, OpenAI, Google Gemini, and local OpenAI-compatible servers (`vLLM`, `llama.cpp`, `Ollama`) running on the desktop.

---

## 3. End-to-End Architecture

```mermaid
flowchart TD
    LLM["LLM Agent Loop (Fixed Budget T)"] --> FE["Frontend Pipeline"]
    FE -->|"Direct ASM (.s) or LLVM IR + opt"| SO["Candidate Shared Library (candidate.so)"]
    SO --> HYGIENE["Static Symbol & ELF Hygiene Check"]
    HYGIENE --> FUZZ["Sandboxed Differential Fuzzer (dlopen/dlsym + ABI Canary)"]
    FUZZ -->|"Fail: signal / ABI clobber / mismatch"| FB["Structured Feedback Packet"]
    FUZZ -->|"Pass"| PERF["Backend Performance Evaluator"]
    PERF -->|"Backend A: pinned desktop x86_64 core + perf_event_open"| FB
    PERF -->|"Backends B & C: .toolchain/qemu-riscv64 + libperfsim.so"| FB
    FB --> LLM
```

### Uniform `dlopen`/`dlsym` Contract Across Architectures

Because a native `x86_64` host cannot `dlopen` a `riscv64` ELF shared object directly, the lightweight C runner binary (`kernel_runner`) is compiled once per target ISA:

- **Native (`x86_64`)**: `.toolchain/bin/kernel_runner_x86_64` runs bare-metal on the desktop in an isolated subprocess, loads `candidate.so` via `dlopen`/`dlsym`, runs differential fuzzing, and measures hardware counters with `perf_event_open`.
- **RISC-V (`riscv64`)**: `.toolchain/bin/kernel_runner_riscv64` also loads `candidate.so` natively via `dlopen`/`dlsym` inside `.toolchain/bin/qemu-riscv64 -L <riscv64-sysroot>`:
  - **Fuzzing pass**: Plain `qemu-riscv64` (no plugin) runs differential tests in milliseconds.
  - **Timing pass**: `qemu-riscv64 -plugin .toolchain/lib/libperfsim.so,profile=<profile.json>` runs the identical `dlopen`/`dlsym` binary and collects deterministic cycle and microarchitectural telemetry over the exact Region of Interest (ROI).

This guarantees the exact same `candidate.so` artifact is fuzzed and timed across all backends.

---

## 4. Benchmark Suite (Testbed)

The benchmark suite combines **10 computational kernels from PolyBench/C 4.2.1** (floating-point linear algebra, BLAS-2 memory-bound kernels, and stencils) with **4 classic integer/bitwise/branchy kernels** so that integer ALU and branch-predictor knobs are exercised alongside memory-hierarchy and FP optimizations. All kernel sources are vendored directly in `benchmarks/` (no external downloads at runtime).

| Category | Kernels | Primary Characteristics |
| :--- | :--- | :--- |
| **Dense Linear Algebra** (PolyBench) | `gemm`, `2mm`, `trmm`, `cholesky` | Register blocking, FMA, L1/L2 tiling, vectorization |
| **Memory / BLAS-2** (PolyBench) | `atax`, `bicg`, `mvt` | Memory bandwidth, stride patterns, cache locality |
| **Stencils** (PolyBench) | `jacobi-2d`, `seidel-2d`, `fdtd-2d` | Spatial/temporal locality, loop-carried dependencies |
| **Integer / Bitwise / Control** | `chacha20_block`, `crc32_buf`, `floyd_warshall`, `binary_search_batch` | Integer ALU latencies, bitops, branch misprediction, data-dependent loads |

Each kernel lives in `benchmarks/<name>/`:
- `ref.c`: Standalone C reference implementation exporting `void kernel_<name>(...)`.
- `spec.json`: Function signature, buffer dimensions, dataset sizes (`fuzz_sizes`, `sim_size`, `native_size`), numerical tolerances (`rtol`/`atol` for FP, exact bit-match for integer), and edge-case test definitions.

---

## 5. Frontend Conditions

### Condition 1: Direct ASM (`asm`)
- **Inputs**: `ref.c`, target ABI & calling convention (System V AMD64 or RISC-V `lp64d`), auto-detected host ISA extensions (`-march=native` description on Backend A; `rv64gc` or `rv64gcv` on Backends B/C), and benchmark dimensions.
- **Action**: LLM emits assembly (`candidate.s`).
- **Build**: `clang -c candidate.s -o candidate.o` → `clang -shared -nostdlib candidate.o -o candidate.so`.

### Condition 2: LLVM + `opt` (`llvm_opt`)
Starting from canonical unoptimized LLVM IR generated from `ref.c`:
```bash
clang -O0 -Xclang -disable-O0-optnone -emit-llvm -S ref.c -o base.ll
```
The frontend supports two configurable modes (defaulting to **Interactive IR + `opt`**, with **Strict Pass-Only** available as an ablation):
- **Interactive IR + `opt` (Default)**: The LLM can invoke a `run_opt(ir, passes, flags)` tool to run arbitrary LLVM `opt` passes and inspect the resulting IR and optimization remarks, and may also edit `.ll` or attach LLVM metadata (`!llvm.loop.unroll.count`, `!llvm.loop.vectorize.width`, `!nontemporal`, custom access patterns) before lowering via `llc -filetype=obj` → `candidate.so`. This keeps the fuzzer correctness bar meaningful while allowing the LLM to express strategies that exploit bizarre hardware.
- **Strict Pass-Only (Ablation)**: The LLM supplies only `-passes="..."` and `opt`/`llc` flags on unmodified `base.ll`, purely measuring phase ordering and compiler-flag search.

---

## 6. Backend Conditions & Custom QEMU TCG Simulator

### Backend A: Native Desktop Host (`x86_64`, e.g., AMD Zen 5/6)
- **Process & Core Isolation**: Subprocess pinned to a user-configurable (or auto-selected non-zero) physical core (`sched_setaffinity`) with `RLIMIT_CPU` and `RLIMIT_AS` caps; runs bare-metal on the desktop (never inside a container).
- **Dynamic Target Detection**: Compiles baselines with `-march=native` and inspects the host CPU dynamically so the same code works on Zen 5, Zen 6, or any Linux `x86_64` workstation.
- **Measurement Protocol**: Fixed warmup iterations (e.g., 5) followed by 31 timed runs reporting **median**, **IQR**, and **p10**. Explicit per-kernel cache policy (warm vs. cold LLC flush via scratch-buffer sweep).
- **Hardware Counters (`perf_event_open`)**: `cycles` (primary metric), `instructions`, `IPC`, `L1-dcache-loads`, `L1-dcache-load-misses`, `LLC-load-misses`, `branch-misses` (with graceful `rdtscp` fallback if PMU access is restricted).

### Backends B & C: Fast RISC-V Performance Model (QEMU TCG Plugin)

Backends B and C use our repo-local `qemu-riscv64` with a custom C/Rust TCG plugin (`libperfsim.so`). This provides:
- **10–50× faster evaluation** than `gem5` (sub-second per kernel run).
- **100% determinism** (identical cycle counts on every desktop and CI machine) and native `dlopen`/`dlsym`.
- **Full transparency and hackability** for bizarre microarchitectural rules.

#### How `libperfsim.so` Works
1. **ROI Gating (Zero Startup Noise)**:
   - `kernel_runner_riscv64` emits magic architectural-NOP sentinel instructions right before and after calling `kernel_fn` (e.g., RISC-V hint instructions `slti x0, x0, 0x701` for `ROI_START` and `slti x0, x0, 0x702` for `ROI_END`, which execute as no-ops on real/emulated hardware).
   - While outside the ROI, callbacks short-circuit with near-zero overhead so `dlopen`, setup, and fuzzer checks are excluded from timing.
2. **Translation-Time Instruction Decoding**:
   - In `vcpu_tb_trans`, the plugin decodes each RISC-V instruction once per translated block into:
     - **Opcode class**: `IntAlu`, `IntMult`, `IntDiv`, `FloatAdd`, `FloatMult`, `FloatFMA`, `FloatDiv`, `Load`, `Store`, `Branch`, `Vector` (if RVV enabled).
     - **Source & destination registers** (`rs1`, `rs2`, `rs3`, `rd`, both integer `x0–x31` and FP `f0–f31`).
     - **Branch metadata** (PC, target, conditional flag).
3. **Execution-Time Timing Model (Scoreboard / OoO Window + Cache Hierarchy)**:
   - **Instruction Scheduling & Dependencies**: Maintains per-register ready cycles (`reg_ready[64]`), a finite **issue width** (`issue_width` ops/cycle), finite **ROB / window size** (`rob_size`), and per-class functional unit latencies (`op_latency[class]`) + port limits. This captures data-dependency chains, ILP, unrolling, and software pipelining.
   - **Memory Hierarchy (`L1d → L2 → DRAM`)**:
     - Driven by `qemu_plugin_register_vcpu_mem_cb` with exact guest virtual address, access size, and load/store flag.
     - Configurable per-level `size_bytes`, `line_bytes`, `associativity`, replacement policy (`LRU`), and **explicit tag + data latencies** so L2 can genuinely be faster than L1.
     - Optional non-temporal / cache-bypass hint support and finite MSHR / load-queue slots.
   - **Branch Predictor**: Configurable gshare/2-bit predictor table with configurable `mispredict_penalty` (including `0` cycles).
   - **Unified Telemetry Output (JSON)**: Emits `cycles`, `instructions`, `ipc`, `l1d_hits`, `l1d_misses`, `l2_hits`, `l2_misses`, `dram_accesses`, `branches`, `branch_mispredicts`, and `code_size_bytes`.

#### Hardware Profiles (JSON Configs)

| Profile | Key Microarchitectural Parameters | Optimal Strategy |
| :--- | :--- | :--- |
| **`normal`** (Backend B) | 4-wide OoO, 128-entry ROB; 32 KB L1d (4 cyc), 256 KB L2 (14 cyc), DRAM (120 cyc); `IntAlu=1`, `IntMult=3`, `IntDiv=20`, `FloatAdd=3`, `FloatMult=4`, `FloatFMA=5`; branch mispredict = 15 cyc | Standard locality (L1 tiling), FMA, ILP, branchless idioms |
| **`inverted_cache`** (Backend C1) | Small 4 KB L1d with **fast tag lookup (1 cyc) + slow data array (40 cyc)** → **L1 hit = 41 cyc**; spacious 256 KB L2 (tag 1 + data 3 cyc) → **L1 miss → L2 hit = 6 cyc**; DRAM = 120 cyc | Anti-tiling / L1 cache-busting: keep working set > 4 KB and < 256 KB (or pad/stride accesses) so loads miss L1 and hit L2 |
| **`inverted_alu`** (Backend C2) | `IntAlu=12`, `IntMult=1`, `IntDiv=1`; `FloatFMA=16`, `FloatAdd=2`, `FloatMult=2` | Avoid FMA, aggressively unroll to eliminate induction `addi`, replace adds with shifts/muls where legal |
| **`zero_branch_slow_load`** (Backend C3) | Branch mispredict = `0 cyc`, load-to-use latency = `25 cyc`, bitwise ops = `8 cyc` | Branchy early-exit code over branchless bit-twiddling; heavy load hoisting & register reuse |
| **`combo_alien`** (Backend C4) | Combines `inverted_cache` + `inverted_alu` | Extreme OOD stress test requiring simultaneous memory and instruction-mix adaptation |

> **Oracle Sanity Gate (Phase 2 Requirement)**: Before running any LLM experiments, we will verify each bizarre profile with hand-written reference microbenchmarks (e.g., proving that an L1-busting / L2-resident `gemm` or scan kernel genuinely beats a standard L1-tiled kernel under `inverted_cache`).

---

## 7. Correctness Harness, Fuzzing & Sandboxing

1. **Subprocess Isolation**: Every candidate `.so` executes in a child process with hard CPU/wall timeouts (`SIGKILL`) and memory limits (`RLIMIT_AS`). Signals (`SIGSEGV`, `SIGILL`, `SIGFPE`, `SIGBUS`) are decoded into structured diagnostics.
2. **ABI Canary Trampoline**: A small target-specific assembly wrapper loads sentinel constants into all callee-saved registers (`rbx`, `rbp`, `r12–r15` on `x86_64`; `s0–s11`, `fs0–fs11` on `riscv64`) and verifies stack pointer preservation and 16-byte alignment across the `dlsym("kernel_fn")` call.
3. **Buffer Guard Redzones**: All input/output arrays are flanked by sentinel guard bytes (and `mprotect(PROT_NONE)` redzone pages where supported) to immediately catch out-of-bounds vector/unrolled epilogue bugs.
4. **3-Tier Differential Verification** (against compiled `ref.c`):
   - **Tier 1 (Edge Cases)**: Minimal and non-power-of-two sizes (`1, 2, 3, 7, 15, 16, 17, 63, 64, 65`), zeros, negative values, mixed magnitudes.
   - **Tier 2 (Seeded Fuzzing)**: 50–100 randomized test vectors checking `NaN`/`Inf` parity and per-kernel tolerances.
   - **Tier 3 (Held-Out Post-Hoc Validation)**: Unseen seeds and dimensions run after the optimization trajectory ends to catch overfitting or hardcoded lookup tables.
5. **Static ELF Hygiene**: Before loading, inspect `candidate.so` via `readelf`/`nm` to reject undefined external symbols (blocking `libc`/`system`/harness callbacks) and writable+executable (`WX`) segments.

---

## 8. Agent Loop, Prompting & Evaluation Protocol

- **Fixed Step Budget**: $T = 15$–$20$ iterations per `(model, kernel, frontend, backend)` cell.
- **Per-Step Feedback Packet**:
  - Build result + compiler/assembler stderr (if build failed).
  - Correctness result + signal / ABI clobber / first failing index & max error (if fuzz failed).
  - Performance result (if pass): `cycles`, speedup vs. `clang -O3` and `clang -O0`, best-so-far speedup, and unified microarchitectural telemetry (`instructions`, `IPC`, `L1d` hits/misses, `L2` hits/misses, `DRAM` accesses, `branch_mispredicts`, `code_size`).
- **Information Disclosure Sub-Conditions for Backend C**:
  - **White-Box Spec**: Prompt includes the exact latency/cache parameter table for the bizarre machine.
  - **Black-Box Discovery**: Prompt provides only the ISA and per-step performance counters, testing empirical hypothesis generation.
- **Baselines**: `clang -O0`, `clang -O2`, `clang -O3` (with `-march=native` on host and `-march=rv64gc` on RISC-V).
- **Primary Metrics**:
  1. Geometric mean speedup vs. `clang -O3` per matrix cell.
  2. Pass@1 and Pass@T held-out correctness rates.
  3. **Adaptation Delta** ($\Delta_{\text{bizarre}}$): Relative gain over `clang -O3` on Backend C vs. Backend B.
  4. Speedup vs. step $t$ and token/cost efficiency curves.

---

## 9. Repository Layout & Implementation Phases

```text
test-llm-codegen/
├── design.md               # This design document
├── pyproject.toml          # Self-contained Python package + `tlc` CLI entry point
├── uv.lock                 # Reproducible Python dependency lockfile
├── scripts/
│   └── setup.sh            # One-command repo-local bootstrap (.toolchain/ + harnesses + sim)
├── benchmarks/             # Vendored kernel ref.c + spec.json (10 PolyBench + 4 int/branch)
├── harness/                # C kernel_runner + x86_64/riscv64 ABI canary trampolines
├── sim/                    # QEMU TCG plugin (libperfsim.so) + JSON hardware profiles
│   ├── src/                # C/Rust plugin: decoder, OoO scoreboard, L1/L2 cache, branch pred
│   └── profiles/           # normal.json, inverted_cache.json, inverted_alu.json, ...
├── src/tlc/
│   ├── cli.py              # `tlc doctor`, `tlc baseline`, `tlc run`, `tlc report`
│   ├── frontends/          # asm.py, llvm_opt.py
│   ├── backends/           # native_x86.py, riscv_sim.py
│   ├── agent/              # runner.py, prompts.py, llm_client.py, feedback.py
│   └── eval/               # sweep.py, heldout_verify.py, report.py
├── configs/                # Experiment matrix YAML files
├── tests/                  # Harness, ABI trampoline, and bizarre-oracle sanity tests
├── .toolchain/             # (gitignored) Repo-local qemu-riscv64, libperfsim.so, runners
└── runs/                   # (gitignored) Self-contained experiment outputs + metadata.json
```

### Implementation Phases (Develop & Verify Here → Run Bare-Metal on Desktop)
1. **Phase 1 — Self-Contained Scaffold & `gemm` Vertical Slice**: Set up `pyproject.toml`, `scripts/setup.sh`, `tlc doctor`, `harness/` (`x86_64` + `riscv64`), ABI canary trampolines, ELF hygiene check, differential fuzzer, and `clang -O0/-O3` baselines.
2. **Phase 2 — Repo-Local QEMU TCG `libperfsim.so` & Oracle Validation**: Add the pinned `.toolchain/bin/qemu-riscv64` bootstrap and build `libperfsim.so` (RISC-V decoder, scoreboard/OoO window, configurable L1/L2 cache, branch predictor); verify with microbenchmark sanity tests that `inverted_cache` and `inverted_alu` genuinely reward anti-locality / non-standard codegen.
3. **Phase 3 — Frontends & Agent Loop**: Implement `asm` and `llvm_opt` frontends, structured feedback loop, `.env` multi-provider LLM client, and self-contained `runs/<run_id>/` logging; smoke-test across all 6 cells.
4. **Phase 4 — Full Benchmark Suite & Desktop Handoff**: Vendor all 14 kernels, add held-out verification and reporting/plotting (`tlc report`), and verify clean clone → `./scripts/setup.sh` → `tlc doctor` → `tlc baseline` portability for bare-metal desktop runs.
