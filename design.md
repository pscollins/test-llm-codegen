# Design Document: `test-llm-codegen`

## 1. Overview & Experimental Matrix

`test-llm-codegen` is a **self-contained, portable** benchmark and experiment package for evaluating LLM-driven low-level code generation and performance optimization. It is designed to be developed and unit-tested anywhere, then cloned and executed bare-metal on a Linux desktop (e.g., AMD Zen 5/6) for actual performance experiments with zero hardcoded machine paths or global system mutations.

In every step of an optimization loop, the LLM produces a target-architecture **shared library (`candidate.so`)** exporting a single C-ABI symbol (`kernel_<name>`), which the harness dynamically loads via `dlopen` / `dlsym`, verifies with a differential fuzzer + ABI checker, and profiles on the target backend.

We evaluate a **2 × 3 primary factorial matrix** (with **white-box parameter disclosure** across all cells—the LLM is always given full hardware/simulator parameters, cache policies, tolerances, and evaluation sizes):

| | **Backend A: Native Host (`x86_64`)** | **Backend B: RISC-V Normal Model** | **Backend C: RISC-V Bizarre Model** |
| :--- | :--- | :--- | :--- |
| **Frontend 1: Direct ASM** | C ref → LLM writes `x86_64` `.s` → `.so` | C ref → LLM writes `riscv64` `.s` → `.so` | C ref → LLM writes `riscv64` `.s` → `.so` |
| **Frontend 2: LLVM + `opt` Toolchain** | C ref → LLVM IR + `opt`/`llc` → `.so` | C ref → LLVM IR + `opt`/`llc` → `.so` | C ref → LLVM IR + `opt`/`llc` → `.so` |

### Core Hypotheses & Experimental Scope
- **Native vs. Normal Sim (A vs. B)**: Compares optimization on real out-of-order `x86_64` desktop hardware (e.g., AMD Zen 5/6) against a clean, deterministic RISC-V (`rv64gc`) performance model, including matched-working-set (`sim_size`) runs on Backend A to separate hardware effects from dataset-scale effects.
- **Normal vs. Bizarre Sim (B vs. C)**: Keeps ISA (`rv64gc`), kernels, ABI, white-box spec format, and correctness oracle identical while inverting microarchitectural costs (e.g., L2 faster than L1, `mul` faster than `add`, zero branch mispredict flush penalty). Standard compilers (`clang -O3`) and memorized pretraining heuristics perform poorly under C, cleanly isolating genuine adaptation to white-box hardware specs and cycle/counter feedback.
- **Direct ASM vs. LLVM + `opt` Toolchain (1 vs. 2)**: Tests *"does having an industrial compiler toolchain help the LLM?"*—comparing raw assembly authoring from scratch against steering/editing LLVM IR with `opt` and `llc` (with inline ASM permitted in interactive mode as a surgical escape hatch, and a strict pass-only mode available as an ablation).
- **Tractable Matrix Scoping**: The **primary 2 × 3 matrix** runs all 14 kernels ($K \ge 3$ seeds per cell) using `combo_alien` (`inverted_cache` + `inverted_alu`) as the canonical Backend C cell. Single-axis bizarre profiles (`inverted_cache`, `inverted_alu`, `zero_branch_slow_load`) and `Strict Pass-Only` run as targeted ablations on a 4-kernel stratified subset (`gemm`, `atax`, `jacobi-2d`, `binary_search_batch`).

---

## 2. Self-Contained Desktop Packaging & Portability

Because real performance experiments will run on a user's Linux desktop rather than a fixed cloud VM, the repository is structured as a standalone, reproducible package:

### Zero Global State & One-Command Bootstrap
- **Python package (`pyproject.toml` + `uv.lock`)**: Exposes a single CLI entry point (`tlc` / `uv run tlc`) with all Python dependencies locked and isolated in `.venv/`.
- **Repo-local toolchain (`.toolchain/`)**: `./scripts/setup.sh` builds all native artifacts locally inside the repository without modifying `/usr/local` or relying on distro-specific QEMU build flags:
  1. Compiles `kernel_runner_x86_64` (native) and `kernel_runner_riscv64` (cross-compiled) into `.toolchain/bin/`.
  2. Downloads a version- and SHA256-pinned QEMU source tarball into `.toolchain/src/` and builds a minimal `riscv64-linux-user` binary with `--enable-plugins` into `.toolchain/bin/qemu-riscv64` (~2 min one-time build, avoiding the common distro issue where packaged `qemu-user` disables TCG plugins or drifts across QEMU plugin API versions).
  3. Builds the custom TCG timing simulator plugin into `.toolchain/lib/libperfsim.so`.
  4. *(Optional pure-Rust fallback)*: If avoiding even a one-time QEMU build is ever preferred, `src/backends/riscv_sim.py` is decoupled so a standalone Rust RV64GC shared-object ELF loader + timing interpreter (loading `candidate.so` symbols directly without `glibc` `dlopen`) could be swapped in without changing frontend or agent code.
- **Minimal desktop prerequisites**: `clang`/`llvm` (`opt`, `llc`, `ld.lld`, `llvm-readelf`, `llvm-objdump`), `python3` + `uv`, `gcc-riscv64-linux-gnu` (for `kernel_runner_riscv64` sysroot), and standard C build tools (`make`, `ninja`, `meson`, `pkg-config`, `glib2-dev`) for the one-time QEMU build.
- **Portable run bundles**: Every experiment writes all configs, compiled `.s`/`.ll`/`.so` artifacts, trajectories, and host provenance (`metadata.json` capturing CPU model, ISA flags, kernel version, LLVM version, CPU governor, and git commit SHA) into a self-contained directory `runs/<run_id>/`.

### Desktop Preflight Command (`tlc doctor`)
Before running experiments on the desktop, `tlc doctor` inspects the local machine and reports readiness:
- **Host CPU & Compiler**: Auto-detects CPU model, physical core topology (avoiding Core 0 and SMT siblings for pinning), cache hierarchy sizes, supported ISA extensions (`AVX2`, `AVX-512`, etc. via `-march=native` — nothing hardcoded), and verifies `clang` / `opt` / `llc` / `ld.lld` versions.
- **Hardware Counter Permissions & Multiplexing Check**: Tests opening the 4-counter core PMU group via `perf_event_open` and verifies `time_enabled == time_running` (zero kernel PMU multiplexing, avoiding AMD Zen `amd_l3` uncore PMU pitfalls). If blocked by `kernel.perf_event_paranoid`, prints the exact `sysctl` command to enable hardware PMU counters (and supports an explicit fallback to `rdtscp` + `CLOCK_MONOTONIC_RAW` with a visible warning).
- **Noise Controls**: Reports current CPU frequency governor (`performance` vs. `powersave`) and boost status so desktop runs can be kept low-variance.
- **RISC-V Simulator Check**: Verifies `.toolchain/bin/qemu-riscv64` loads `.toolchain/lib/libperfsim.so`, validates PC-gated ROI sentinels, and passes a smoke timing run.

### Model Provider Independence
- Configured purely via environment variables (or a gitignored `.env` file) and CLI flags: supports Anthropic, OpenAI, Google Gemini, and local OpenAI-compatible servers (`vLLM`, `llama.cpp`, `Ollama`) running on the desktop. Subprocesses running candidate code are always spawned with a scrubbed `env={}` so `.env` credentials are never exposed to generated code.

---

## 3. End-to-End Architecture

```mermaid
flowchart TD
    LLM["LLM Agent Loop (White-Box Spec, Fixed Budget T)"] --> FE["Frontend Pipeline"]
    FE -->|"Direct ASM (.s) or LLVM IR + opt/llc"| SO["Candidate Shared Library (candidate.so)"]
    SO --> HYGIENE["Static ELF & Disassembly Hygiene (Symbol Allowlist, No Syscalls/Init/ROI Spoof)"]
    HYGIENE --> FUZZ["Sandboxed Differential Fuzzer (dlopen + seccomp + ABI Canary, Out-of-Process Oracle)"]
    FUZZ -->|"Fail: hygiene / signal / ABI clobber / mismatch"| FB["Structured Feedback Packet"]
    FUZZ -->|"Pass"| PERF["Backend Performance Evaluator (Clean ROI, Out-of-ROI Buffer Restore)"]
    PERF -->|"Backend A: pinned x86_64 core + 4-PMC perf_event_open (5 warmup + 31 timed)"| FB
    PERF -->|"Backends B & C: qemu-riscv64 + PC-gated libperfsim.so (1 warmup + 1 timed)"| FB
    FB --> LLM
```

### Uniform `dlopen`/`dlsym` Contract Across Architectures

Because a native `x86_64` host cannot `dlopen` a `riscv64` ELF shared object directly, the lightweight C runner binary (`kernel_runner`) is compiled once per target ISA, and **fuzzing is strictly separated from timing** so safety instrumentation never perturbs ROI measurements:

- **Native (`x86_64`)**: `.toolchain/bin/kernel_runner_x86_64` runs bare-metal on the desktop in a scrubbed, `seccomp`-filtered child process, loads `candidate.so` via `dlopen`/`dlsym`:
  - **Fuzzing pass**: Invokes `kernel_fn` through the ABI canary trampoline against dual-aligned `PROT_NONE` redzone buffers and compares outputs against an out-of-process reference oracle.
  - **Timing pass**: Invokes `kernel_fn` directly (no ABI trampoline overhead inside ROI), restoring mutable buffers outside the ROI before each of the `5 warmup + 31 timed` iterations and measuring core PMU counters via `perf_event_open`.
- **RISC-V (`riscv64`)**: `.toolchain/bin/kernel_runner_riscv64` loads `candidate.so` natively via `dlopen`/`dlsym` inside `.toolchain/bin/qemu-riscv64 -L <riscv64-sysroot>`:
  - **Fuzzing pass**: Plain `qemu-riscv64` (no timing plugin) runs the ABI canary trampoline + differential tests in milliseconds.
  - **Timing pass**: `qemu-riscv64 -plugin .toolchain/lib/libperfsim.so,profile=<profile.json>` runs `1 untimed warmup` (when warm-cache policy applies) + `1 timed ROI` pass (restoring mutable buffers outside ROI) and collects deterministic cycle and microarchitectural telemetry.

This guarantees the exact same `candidate.so` artifact is fuzzed and timed across all backends.

---

## 4. Benchmark Suite (Testbed)

The benchmark suite combines **10 computational kernels adapted from PolyBench/C 4.2.1** (floating-point linear algebra, BLAS-2 memory-bound kernels, and stencils) with **4 integer/bitwise/branchy kernels** so that integer ALU, bitwise, and branch-predictor knobs are exercised alongside memory-hierarchy and FP optimizations. All kernel sources are vendored directly in `benchmarks/` (no external downloads at runtime).

| Category | Kernels | Primary Characteristics |
| :--- | :--- | :--- |
| **Dense Linear Algebra** (PolyBench) | `gemm`, `2mm`, `trmm`, `cholesky` | Register blocking, FMA vs. mul/add, L1/L2 tiling, vectorization |
| **Memory / BLAS-2** (PolyBench) | `atax`, `bicg`, `mvt` | Memory bandwidth, stride patterns, cache locality |
| **Stencils** (PolyBench) | `jacobi-2d`, `seidel-2d`, `fdtd-2d` | Spatial/temporal locality, loop-carried dependencies |
| **Integer / Bitwise / Control** | `chacha20_stream`, `crc32_buf`, `floyd_warshall`, `binary_search_batch` | Integer ALU vs. bitwise latencies, branch misprediction, data-dependent loads |

### Kernel Signature & Sizing Rules
- **Runtime-Strided `const` / `restrict` C Signatures**: Unlike upstream PolyBench/C (which bakes compile-time `#define NJ` row strides into 2D array types and omits `restrict`), every vendored `ref.c` uses flat pointers or C99 runtime-strided VLAs with explicit `const` on read-only inputs and `restrict` on disjoint buffers (e.g., `void kernel_gemm(int ni, int nj, int nk, double alpha, double beta, double * restrict C, const double * restrict A, const double * restrict B)`). This allows a single compiled `candidate.so` to execute across arbitrary dimensions (`fuzz_sizes`, `sim_size`, `native_size`, and held-out sizes) and gives `clang -O3` the exact same non-aliasing guarantee that hand-written ASM assumes.
- **Sufficient Invocation Granularity**: Every timed kernel invocation runs for $\ge 10^5$ cycles (e.g., `chacha20_stream` encrypts a multi-KB stream rather than a single 64-byte block) so `perf_event_open` `ioctl` and call overhead are negligible.
- **Harmonized `sim_size` & `native_size`**: Each `benchmarks/<name>/spec.json` defines `fuzz_sizes`, `sim_size` (sized so working sets span the simulated 4 KB / 32 KB L1d and 256 KB L2 while keeping dynamic instruction counts $\le 2 \times 10^7$ for $< 0.5\text{ s}$ QEMU runs), `native_size` (scaled for desktop L1/L2/L3), cache policy (`warm` vs. `cold`), well-conditioned input generators (e.g., diagonally dominant SPD matrices for `cholesky`), and numerical tolerances (`rtol`/`atol` permitting associative FP reductions on finite inputs, exact bit-match for integer kernels). Backend A evaluates `native_size` (primary) and `sim_size` (matched-scale control against Backend B).

---

## 5. Frontend Conditions

### Condition 1: Direct ASM (`asm`)
- **White-Box Inputs**: `ref.c`, target ABI & calling convention (System V AMD64 or RISC-V `lp64d`), target ISA (`-march=native` feature list on Backend A; scalar `rv64gc` on Backends B/C), full hardware/simulator parameter spec, cache policy, numerical tolerances, and evaluation dimensions.
- **Action**: LLM emits assembly (`candidate.s`).
- **Build**:
  - `x86_64`: `clang -c candidate.s -o candidate.o` → `clang -shared -nostartfiles -nodefaultlibs -Wl,-z,noexecstack -Wl,-Bsymbolic candidate.o -o candidate.so`
  - `riscv64`: same flags plus `--target=riscv64-linux-gnu -march=rv64gc -mabi=lp64d -fuse-ld=lld`

### Condition 2: LLVM + `opt` Toolchain (`llvm_opt`)
Starting from canonical unoptimized LLVM IR generated from `ref.c` **without** stripping `!tbaa`, `noalias` (`restrict`), or target ISA attributes:
```bash
clang -O3 -Xclang -disable-llvm-passes -fno-math-errno -march=<target> -emit-llvm -S ref.c -o base.ll
```
The frontend supports two configurable modes (defaulting to **Interactive IR + `opt`**, with **Strict Pass-Only** as a 4-kernel ablation):
- **Interactive IR + `opt` (Default — "LLM + Compiler Toolchain")**: The LLM receives the same white-box hardware/experiment specification plus `base.ll`, can invoke `run_opt(ir, passes, opt_flags, llc_flags)` to run LLVM `opt` passes, inspect transformed IR and optimization remarks, tune safe `llc` codegen flags (e.g., `-O1/-O2/-O3`, `-fp-contract=off`, `-regalloc=...`), and directly edit `.ll`—including attaching loop/alias metadata or embedding surgical inline `asm` when `llc`'s target lowering conflicts with bizarre hardware costs—before lowering via `llc -relocation-model=pic -filetype=obj` → `candidate.so`.
- **Strict Pass-Only (Ablation)**: The LLM supplies only `-passes="..."` and safe `opt`/`llc` flags on unmodified `base.ll` (no `.ll` edits or inline `asm`), isolating pure phase-ordering and compiler-flag steering.

---

## 6. Backend Conditions & Custom QEMU TCG Simulator

### Backend A: Native Desktop Host (`x86_64`, e.g., AMD Zen 5/6)
- **Process & Core Isolation**: Subprocess pinned to a user-configurable (or auto-selected non-zero) physical core (`sched_setaffinity`) with `RLIMIT_CPU` and `RLIMIT_AS` caps, scrubbed `env={}`, and post-`dlopen` `seccomp-bpf`; runs bare-metal on the desktop (never inside a container).
- **Dynamic Target Detection**: Compiles baselines with `-march=native` and discloses the detected CPU model, cache sizes, and ISA flags in the white-box prompt so the same package works on Zen 5, Zen 6, or any Linux `x86_64` workstation.
- **Measurement Protocol & State Restoration**: Fixed warmup iterations (5) followed by 31 timed runs reporting **median**, **IQR**, and **p10**. **Outside the timed ROI before every iteration**, mutable/in-place buffers (`C`, `cholesky`'s `A`, `floyd_warshall`'s `path`, etc.) are restored from a `PROT_READ` golden input snapshot, followed by the kernel's explicit cache policy (untimed warm-touch vs. cold LLC flush via scratch-buffer sweep). This prevents numerical drift (`NaN`s/subnormals) and branch-path drift across iterations.
- **Non-Multiplexed Hardware Counters (`perf_event_open`)**: Collects a 4-counter core PMU group (`cycles` [primary], `instructions`, `L1-dcache-load-misses`, `branch-misses`, asserting `time_enabled == time_running` so the kernel never multiplexes counters, plus derived `IPC`), with an optional secondary pass for additional cache events and a graceful `rdtscp` fallback if PMU access is restricted.

### Backends B & C: Fast RISC-V (`rv64gc`) Performance Model (QEMU TCG Plugin)

Backends B and C target scalar **`rv64gc` (`RV64IMAFDC`, `lp64d`)** using our repo-local `qemu-riscv64` and custom C/Rust TCG plugin (`libperfsim.so`). This provides sub-second evaluation at `sim_size`, 100% determinism across machines, native `dlopen`/`dlsym`, and full white-box control over microarchitectural latencies. Because timing is deterministic, each evaluation runs `1 untimed warmup` (under warm-cache policy) + `1 timed ROI` pass with out-of-ROI golden buffer restoration.

#### How `libperfsim.so` Works
1. **PC-Validated ROI Gating (Zero Startup Noise, Tamper-Proof)**:
   - `kernel_runner_riscv64` emits RISC-V architectural-NOP hint sentinels right before and after calling `kernel_fn` (`slti x0, x0, 0x701` at exported symbol `__tlc_roi_enter` and `slti x0, x0, 0x702` at `__tlc_roi_exit`).
   - `libperfsim.so` resolves `__tlc_roi_enter` / `__tlc_roi_exit` (and rejects any ROI sentinel whose `PC` lies outside `kernel_runner_riscv64`'s wrapper as a `TAMPER` error, backed by static disassembly rejection in ELF hygiene). Outside the ROI, callbacks short-circuit immediately.
2. **Translation-Time `rv64gc` Instruction Decoding**:
   - In `vcpu_tb_trans`, the plugin decodes both 32-bit `RV64IMAFD` and 16-bit compressed `RVC` instructions once per translated block into:
     - **Opcode class**: `IntAlu` (`add`/`sub`/`lui`/`auipc`, including `mv`/`li` aliases encoded as `addi`), `IntBitwise` (`and`/`or`/`xor`/shifts/`slt`), `IntMult`, `IntDiv`, `FloatAdd` (`fadd`/`fsub`/`fcmp`/`fcvt`/`fsgnj`), `FloatMult`, `FloatFMA`, `FloatDivSqrt` (`fdiv`/`fsqrt`), `Load`, `Store`, `Atomic`, `Branch`.
     - **Source & destination registers** (`rs1`, `rs2`, `rs3`, `rd` across `x0–x31` and `f0–f31`, with **`x0` hardwired to ready-cycle `0` and writes to `rd == x0` ignored** so `j`/`nop`/`li`/`beqz` never create false dependencies).
     - **Branch metadata** (PC, conditional flag).
3. **Execution-Time Timing Model (OoO Window + Two-Phase Memory + Causal Branches)**:
   - **Deferred Two-Phase Memory Retirement**: Because QEMU fires `vcpu_insn_exec_cb` *before* an instruction executes and `vcpu_mem_cb` *during* memory access, `libperfsim.so` buffers the pending instruction in `insn_exec_cb`, collects guest virtual address(es) in `vcpu_mem_cb` (taking `max` latency across split unaligned sub-accesses), and finalizes `reg_ready[rd]` before dispatching the next instruction (correctly handling `ld a0, 0(a0)` where `rd == rs1`).
   - **OoO Renaming, Issue Width & Finite ROB Retirement**: Tracks renamed register readiness `reg_ready[64]`, `issue_width` ops/cycle, per-class latencies (`op_latency[class]`) + port limits, and a circular retirement ring buffer `retire_cycle[seq % rob_size]` enforcing in-order retirement so long-latency misses stall dispatch once `rob_size` instructions are in flight.
   - **Memory Hierarchy (`Store Buffer + L1d → L2 → DRAM`)**:
     - Includes an 8-entry store buffer with 4-cycle store-to-load forwarding so stack/local stores do not synchronously stall the pipeline unless the buffer fills.
     - Configurable per-level `size_bytes`, `line_bytes`, `associativity`, `write_allocate`, `LRU` replacement, and **explicit tag + data latencies** so L2 can genuinely be faster than L1.
   - **Causal Branch Predictor**: Configurable gshare/2-bit predictor table. Correctly predicted branches add `0` fetch stall; mispredicted branches advance the fetch/dispatch clock causally to `max(dispatch_cycle, branch_resolve_cycle) + mispredict_penalty`.
   - **Unified Telemetry Output (JSON)**: Emits `cycles`, `instructions`, `ipc`, `l1d_hits`, `l1d_misses`, `l2_hits`, `l2_misses`, `dram_accesses`, `branches`, `branch_mispredicts`, and `code_size_bytes`.

#### Hardware Profiles (JSON Configs — Disclosed White-Box in Prompts)

| Profile | Key Microarchitectural Parameters | Optimal Strategy |
| :--- | :--- | :--- |
| **`normal`** (Backend B) | 4-wide OoO, 128-entry ROB; 32 KB L1d (`64B` line, write-alloc, 4 cyc), 256 KB L2 (`64B` line, 14 cyc), DRAM (120 cyc); `IntAlu=1`, `IntBitwise=1`, `IntMult=3`, `IntDiv=20`, `FloatAdd=3`, `FloatMult=4`, `FloatFMA=5`, `FloatDivSqrt=15`; branch mispredict = `15 cyc` | Standard locality (L1 tiling), FMA, ILP, branchless idioms |
| **`inverted_cache`** (Ablation C1) | Small 4 KB L1d (`8B` line, **write-no-allocate**, tag 1 + slow data 40 cyc → **L1 hit = 41 cyc**); spacious 256 KB L2 (`64B` line, write-alloc, tag 1 + data 3 cyc → **L1 miss → L2 hit = 6 cyc**); DRAM = 120 cyc | Anti-tiling / L1 eviction: because L1 lines are 8B while L2 lines prefetch 64B, streaming a working set $> 4\text{ KB}$ and $< 256\text{ KB}$ misses L1d and hits fast L2 (`6 cyc`), whereas `< 4 KB` L1 reuse pays `41 cyc` |
| **`inverted_alu`** (Ablation C2) | `IntAlu=12` (incl. `addi`-based `mv`/`li`), `IntBitwise=12`, `IntMult=1`, `IntDiv=1`; `FloatFMA=16`, `FloatAdd=2`, `FloatMult=2`, `FloatDivSqrt=4` | Avoid FMA (`-fp-contract=off` / split `fmul`+`fadd`), aggressively unroll with `imm(reg)` offsets to eliminate `addi`, replace shifts/adds/moves with `mul` where legal |
| **`zero_branch_slow_load`** (Ablation C3) | Causal branch `mispredict_penalty = 0 cyc`, L1d load-to-use = `25 cyc`, `IntBitwise = 12 cyc`, `IntAlu = 1 cyc` | Branchy early-exit code over 12-cycle branchless bit-twiddling: untaken branches skip 25-cycle guarded loads entirely with zero pipeline-flush penalty on mispredicts |
| **`combo_alien`** (Primary Backend C) | Combines `inverted_cache` + `inverted_alu` | Primary Backend C cell: requires simultaneous anti-L1 memory staging and non-FMA / minimal-`IntAlu` instruction selection |

> **Oracle Sanity Gate (Phase 2 Requirement)**: Before running any LLM experiments, verify each bizarre profile with hand-written reference microbenchmarks (e.g., proving that an L2-streaming kernel beats an L1-tiled kernel under `inverted_cache`, split `fmul`+`fadd` + unrolled `mul` beats FMA/`addi` under `inverted_alu`, and branchy guarded-load code beats branchless bit-masking under `zero_branch_slow_load`).

---

## 7. Correctness Harness, Fuzzing & Sandboxing

1. **Subprocess Isolation & Syscall Sandbox**: Every candidate `.so` executes in a child process spawned with an empty environment (`env={}`), hard CPU/wall timeouts (`SIGKILL`), memory limits (`RLIMIT_AS`), and a post-`dlopen` `seccomp-bpf` filter allowing only result-pipe `write`, PMU `ioctl`, `rt_sigreturn`, and `exit_group`. Reference oracle outputs are computed out-of-process so expected answers never reside in `candidate.so`'s virtual address space. Signals (`SIGSEGV`, `SIGILL`, `SIGFPE`, `SIGBUS`, `SIGSYS`) are decoded into structured diagnostics.
2. **Fuzz-Pass ABI Canary Trampoline**: During the fuzzing pass (excluded from the timed ROI), a target-specific assembly wrapper loads sentinel constants into all callee-saved registers (`rbx`, `rbp`, `r12–r15` on `x86_64`; `s0–s11`, `fs0–fs11` on `riscv64`), plants caller-frame stack canaries, and verifies preservation of `rsp`/`sp`, 16-byte alignment, `x86_64` `RFLAGS.DF == 0` + callee-saved `MXCSR` bits (rounding/FTZ/DAZ), and `riscv64` `frm`.
3. **Dual-Alignment Guard Redzones & Read-Only Input Protection**: Input-only (`const`) buffers are mapped `PROT_READ` to trap illegal in-place input mutations. Fuzzing runs every test case under two buffer placements flanked by sentinel bytes and `mprotect(PROT_NONE)` guard pages: **64-byte start-aligned** (matching realistic vector alignment) and **page-end-aligned** flush against the trailing `PROT_NONE` page (trapping out-of-bounds SIMD over-reads as well as over-writes).
4. **3-Tier Differential Verification** (against compiled `ref.c`):
   - **Tier 1 (Edge Cases)**: Minimal and non-power-of-two runtime dimensions (`1, 2, 3, 7, 15, 16, 17, 63, 64, 65`), zeros, negative values, mixed finite magnitudes.
   - **Tier 2 (Well-Conditioned Seeded Fuzzing)**: 50–100 randomized finite, well-conditioned test vectors (e.g., bounded magnitudes without overflow, diagonally dominant SPD inputs for `cholesky`) checked against per-kernel `rtol`/`atol` (permitting legal FMA contraction and associative SIMD reduction reordering) or exact bit-match for integer kernels.
   - **Tier 3 (Held-Out Post-Hoc Validation & Cliff Check)**: Unseen seeds and nearby dimensions run after the trajectory finishes to verify general correctness and flag brittle single-`N` dispatch (`if (n == N_eval)`) that falls off a $>3\times$ performance cliff on adjacent sizes.
5. **Static ELF & Disassembly Hygiene**: Before loading, inspect `candidate.so` via `llvm-readelf` and `llvm-objdump -d` to:
   - Reject `.init_array`, `.fini_array`, `.ctors`, `.dtors`, `DT_INIT`, `DT_FINI`, and writable+executable (`WX`) segments.
   - Reject any undefined external (`UND`) symbol outside the pure-compute allowlist `{memcpy, memset, memmove, sqrt, sqrtf, fma, fmaf}`.
   - Reject raw syscall/trap opcodes (`syscall`, `sysenter`, `int`, `ecall`, `ebreak`) and `libperfsim.so`'s `ROI_START`/`ROI_END` magic hint encodings inside `candidate.so`.

---

## 8. Agent Loop, White-Box Prompting & Evaluation Protocol

- **Uniform White-Box Disclosure**: All experiments are **white-box**. Every initial system/task prompt provides full experiment parameters:
  1. Source `ref.c` (with `const`/`restrict` runtime-strided signature) and allowed pure external symbols.
  2. Target ISA, ABI rules, and **complete microarchitectural specification** (detected CPU model, cache sizes, and ISA flags on Backend A; exact JSON latency/ROB/cache/line-size/store-buffer/predictor table on Backends B & C).
  3. Exact evaluation dimensions (`native_size` / `sim_size`), cache policy (`warm` vs. `cold`), numerical tolerances (`rtol`/`atol` with associative FP reduction permission), and baseline compiler flags, plus the requirement that code remain valid for arbitrary runtime dimensions.
- **Fixed Step Budget**: $T = 15$–$20$ iterations per `(model, kernel, frontend, backend, seed)` run ($K \ge 3$ seeds per primary cell).
- **Per-Step Feedback Packet**:
  - Build / ELF-hygiene result + compiler/assembler/hygiene diagnostics (if build or hygiene failed).
  - Correctness result + signal / ABI clobber / first failing index & max error (if fuzz failed).
  - Performance result (if pass): `cycles`, speedup vs. compiler baselines, best-so-far speedup, and unified microarchitectural telemetry (`instructions`, `IPC`, `L1d` hits/misses, `L2` hits/misses, `DRAM` accesses, `branch_mispredicts`, `code_size`).
- **Compiler Baselines**: `clang -O0`, `clang -O2`, `clang -O3`, and `clang -O3 -ffast-math` (specifically `-O3 -ffp-contract=fast -fno-math-errno -fassociative-math -fno-signed-zeros -fno-trapping-math`, ensuring SIMD FP-reduction vectorization is fairly represented in baselines), compiled with `-march=native` on Backend A and `-march=rv64gc` on Backends B/C.
- **Primary Metrics**:
  1. **Geometric mean speedup vs. best standard compiler baseline** per cell—using $\min(\text{cycles}(\text{-O0}), \text{-O2}, \text{-O3}, \text{-O3 -ffast-math})$ as the denominator so Backend C's `-O3` FMA/L1-tiling regressions cannot create artificial speedups. Trajectories that never pass or fail Tier 3 held-out verification receive a penalty floor of $\min(1.0, \text{Speedup}(\text{clang -O0}))$ rather than being dropped.
  2. **Cross-Profile Adaptation Gain** ($\text{Cycles}_C(\text{cand}_B^*) / \text{Cycles}_C(\text{cand}_C^*)$): Evaluates each trajectory's best Backend-B `riscv64` `.so` directly under Backend C (and vice versa), providing a baseline-free counterfactual measure of genuine hardware adaptation alongside $\Delta_{\text{bizarre}}$.
  3. Pass@1 and Pass@T held-out Tier 3 correctness rates.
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
├── benchmarks/             # Vendored runtime-strided `restrict` ref.c + spec.json (14 kernels)
├── harness/                # C kernel_runner (seccomp + buffer restore) + ABI canary trampolines
├── sim/                    # QEMU TCG plugin (libperfsim.so) + JSON hardware profiles
│   ├── src/                # C/Rust plugin: rv64gc+RVC decoder, OoO ROB, L1/L2/SB, branch pred
│   └── profiles/           # normal.json, combo_alien.json, inverted_cache.json, ...
├── src/tlc/
│   ├── cli.py              # `tlc doctor`, `tlc baseline`, `tlc run`, `tlc report`
│   ├── hygiene.py          # Static ELF + disassembly allowlist / syscall / ROI-spoof checker
│   ├── frontends/          # asm.py, llvm_opt.py
│   ├── backends/           # native_x86.py, riscv_sim.py
│   ├── agent/              # runner.py, prompts.py, llm_client.py, feedback.py
│   └── eval/               # sweep.py, cross_eval.py, heldout_verify.py, report.py
├── configs/                # Primary 2x3 matrix + 4-kernel ablation YAML configs
├── tests/                  # Hygiene, ABI trampoline, fuzzer, and bizarre-oracle sanity tests
├── .toolchain/             # (gitignored) Repo-local qemu-riscv64, libperfsim.so, runners
└── runs/                   # (gitignored) Self-contained experiment outputs + metadata.json
```

### Implementation Phases (Develop & Verify Here → Run Bare-Metal on Desktop)
1. **Phase 1 — Self-Contained Scaffold & `gemm` Vertical Slice**: Set up `pyproject.toml`, `scripts/setup.sh`, `tlc doctor`, `hygiene.py` (symbol allowlist + disassembly scan), `harness/` (`x86_64` + `riscv64` with `seccomp`, fuzz-only ABI canary trampolines, dual-alignment `PROT_NONE` redzones, and out-of-ROI golden buffer restoration), and `clang -O0/-O2/-O3/-O3 -ffast-math` baselines on runtime-strided `gemm`.
2. **Phase 2 — Repo-Local QEMU TCG `libperfsim.so` & Oracle Validation**: Add the SHA256-pinned `.toolchain/bin/qemu-riscv64` bootstrap and build `libperfsim.so` (`rv64gc`+`RVC` decoder, hardwired `x0`, two-phase load retirement, finite ROB ring buffer, store buffer + configurable L1/L2 line sizes/latencies, causal branch predictor, and PC-validated ROI sentinels); verify all bizarre profiles (`inverted_cache`, `inverted_alu`, `zero_branch_slow_load`, `combo_alien`) with hand-written microbenchmark oracle tests.
3. **Phase 3 — Frontends & White-Box Agent Loop**: Implement `asm` and `llvm_opt` (`-O3 -Xclang -disable-llvm-passes` IR + `opt`/`llc` tool + interactive `.ll`/inline-ASM and strict pass-only modes), white-box prompt templates, `.env` multi-provider LLM client, and self-contained `runs/<run_id>/` logging; smoke-test across all 6 primary cells.
4. **Phase 4 — Full Benchmark Suite, Cross-Evaluation & Desktop Handoff**: Vendor all 14 runtime-strided `restrict` kernels, add Tier 3 held-out + cliff verification, B↔C cross-profile evaluation (`cross_eval.py`), and reporting (`tlc report`), and verify clean clone → `./scripts/setup.sh` → `tlc doctor` → `tlc baseline` portability for bare-metal desktop runs.
