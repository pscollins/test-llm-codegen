# `test-llm-codegen`: Project Overview & `gemm` 2×3 Pilot Report (Gemini Helium XHigh)

**Date**: 2027-01-01 · **Model**: `agy:gemini-helium-xhigh` (`agy` CLI 1.6.6, `--sandbox`) · **Pilot Kernel**: `gemm` (runtime-strided `restrict` FP64) · **Budget**: 10 steps / trajectory · **Seed**: `42`

---

## Executive Summary

**`test-llm-codegen`** is a self-contained, portable benchmark and experiment harness for evaluating whether LLMs can genuinely perform **hardware-aware low-level code generation and performance optimization**—rather than reproducing memorized compiler heuristics—across both **real bare-metal `x86_64` silicon** and **deterministic custom-microarchitecture RISC-V simulators**.

This document introduces the project's architecture, research goals, and full **14-kernel benchmark suite**, and presents results from our first complete end-to-end **6-trajectory (`2 × 3`) `gemm` pilot** using **Gemini Helium (XHigh)**:

1. **Large verified speedups across every backend — up to 24.2× on the alien microarchitecture**:
   - **Bare-Metal Zen 5 (`native_x86`, AMD Ryzen 9 9950X)**: Beat the best `clang -O3 -ffast-math -march=native` baseline by **`3.73×`** (`asm`) and **`3.22×`** (`llvm_opt`), both passing Tier 3 held-out and cliff checks.
   - **RISC-V Normal (`riscv_normal`)**: Both frontends broke the scalar $2N^3$ FMA floor by implementing **1-level Strassen-Winograd ⟨2,2,2⟩** register-blocked kernels hitting **99.75% of theoretical 4-wide issue peak (`IPC = 3.990 / 4.000`)** — **`5.79×`** (`asm`) and **`5.77×`** (`llvm_opt`).
   - **RISC-V Combo Alien (`riscv_combo_alien`)**: Both frontends inverted their cache and ALU strategies to hit **`24.23×`** (`asm`, Tier 3 **PASS**) and **`24.34×` raw** (`llvm_opt`) over the best `clang` baseline.
2. **Clean B ↔ C Double Dissociation (Genuine Hardware Adaptation)**:
   - Cross-evaluating Backend B's champion (`cand_B*`) on Backend C and vice versa confirms genuine bidirectional specialization: **`1.264×–1.306×`** gain on C and **`1.283×–1.304×`** gain on B, backed by a near-binary cache flip (**~46.7k L1d hits** on B vs. **0–3 L1d hits** on C).
3. **Tier 3 Adjacent-Size Cliff Check Validated in the Wild**:
   - All 6 winning kernels achieved **100% functional correctness** across unseen seeds and adjacent dimensions, but `llvm_opt × riscv_combo_alien` tripped a **`4.48×` performance cliff** at `N-1 = 47` (triggering the `0.462×` penalty floor), while `asm × riscv_combo_alien` generalized smoothly (`1.133×`).
4. **Interactive `llvm_opt` Converged to Inline ASM**:
   - On all 3 backends in interactive mode, the model used LLVM IR for scaffolding and dropped **surgical inline-assembly micro-kernels** into `candidate.ll` by Steps 2–3, converging to nearly identical raw cycle counts as Direct ASM. This makes the planned `strict_pass_only` ablation an especially informative next experiment.

All raw text telemetry (`summary.json`, `metadata.json`, `trajectory.jsonl`, `prompt_init.json`, `report.json`, `cross_eval_exact.json`, and winning `best/candidate.{s,ll}` artifacts) is archived in [`data/`](data/). Charts can be regenerated from the committed data via `python3 results/agy_pilot_gemm_helium_xhigh/generate_charts.py`.

---

## 1. Project Overview, Research Goals & Methodology

### Why `test-llm-codegen`?
Standard LLM code-optimization benchmarks often conflate **pretraining memorization** (recalling textbook AVX/L1-tiling recipes for well-known kernels) with **genuine microarchitectural reasoning** (synthesizing novel schedules from hardware specifications and live counter feedback). `test-llm-codegen` isolates these factors with a **2 × 3 primary factorial matrix** under **uniform white-box disclosure** (every prompt gives the model the complete reference C kernel, ABI rules, target ISA features, exact cache/ALU/pipeline latencies, tolerances, and evaluation dimensions):

| | **Backend A: Native Host (`x86_64`)** | **Backend B: RISC-V Normal (`rv64gc`)** | **Backend C: RISC-V Bizarre (`rv64gc`)** |
| :--- | :--- | :--- | :--- |
| **Frontend 1: Direct ASM (`asm`)** | C ref → LLM writes `x86_64` `.s` → `.so` | C ref → LLM writes `riscv64` `.s` → `.so` | C ref → LLM writes `riscv64` `.s` → `.so` |
| **Frontend 2: LLVM + `opt` (`llvm_opt`)** | C ref → LLVM IR + `opt`/`llc` → `.so` | C ref → LLVM IR + `opt`/`llc` → `.so` | C ref → LLVM IR + `opt`/`llc` → `.so` |

### Three Core Research Hypotheses
1. **Memorization vs. Genuine Adaptation (Backend B vs. Backend C)**: Backends B and C share the exact same ISA (`rv64gc`), ABI (`lp64d`), kernel suite, white-box spec format, and correctness oracle, while Backend C inverts microarchitectural costs (e.g., L2 faster than L1, `mul` faster than `add`, FMA slower than split `fmul`+`fadd`). Standard compilers (`clang -O3`) and memorized heuristics perform poorly under C, cleanly isolating true reasoning from specs and telemetry—measured both against $\min(\text{O0}, \text{O2}, \text{O3}, \text{O3\_fast})$ and via **baseline-free B ↔ C cross-profile adaptation gain**.
2. **Raw Assembly vs. Compiler Toolchain Steering (Frontend 1 vs. Frontend 2)**: Compares authoring raw assembly from scratch (`asm`) against working inside an industrial compiler toolchain (`llvm_opt`), with both **Interactive** mode (IR edits + `opt`/`llc` + surgical inline `asm`) and a **Strict Pass-Only** ablation (pure `-passes` / compiler flags on unmodified `base.ll`).
3. **Real Out-of-Order Silicon vs. Clean Timing Models (Backend A vs. Backend B)**: Connects deterministic simulation findings back to real bare-metal desktop hardware (AMD Ryzen 9 9950X Zen 5 with pinned physical cores and non-multiplexed 4-PMC hardware counters), including a matched-working-set (`native_x86_sim_size`) ablation to separate hardware complexity from dataset scale.

### Uniform Evaluation Contract, Sandboxing & Anti-Cheating Defenses
In every optimization step, the LLM emits a target-architecture shared library (`candidate.so`) exporting a single C-ABI symbol (`kernel_<name>`), evaluated through a strict multi-stage pipeline:
- **Static ELF & Disassembly Hygiene**: Rejects `.init_array`/`.fini_array`/constructors, `WX` segments, external symbols outside a pure-compute allowlist (`memcpy`, `memset`, `memmove`, `sqrt`, `fma`), raw syscall/trap opcodes (`syscall`, `ecall`, `ebreak`), and simulator ROI sentinel spoofing.
- **Process Isolation & Out-of-Process Oracle**: Every candidate runs in a scrubbed child process (`env={}`, CPU/memory limits, post-`dlopen` `seccomp-bpf` filter) where reference answers are computed in a separate process (`ref_oracle_x86_64`) and never reside in candidate memory.
- **Fuzz-Pass ABI Canaries & Dual-Alignment Redzones**: Separate from timing, an assembly trampoline verifies all callee-saved registers, stack pointer/alignment, `RFLAGS.DF`/`MXCSR`/`frm`, `PROT_READ` const inputs, and both 64B-aligned and page-end-aligned `PROT_NONE` guard pages.
- **3-Tier Differential Verification**: Tier 1 edge/odd dimensions → Tier 2 well-conditioned randomized fuzzing → Tier 3 post-hoc unseen seeds and adjacent-size cliff verification (`N-1` and `N+1` must stay within `3.0×` of `eval_cycles`, catching brittle single-`N` hardcoding).
- **Clean Timing with Out-of-ROI Buffer Restoration**: Mutable buffers are restored from golden snapshots outside the timed ROI before every iteration (`5 warmup + 31 timed` on `native_x86`; `1 warmup + 1 timed` deterministic pass on `qemu-riscv64` + PC-gated `libperfsim.so`).

### Target Hardware & Simulator Profiles

| Backend / Profile | Key Microarchitectural Parameters | Optimal Strategy |
| :--- | :--- | :--- |
| **`native_x86`** *(Backend A)* | Bare-metal AMD Ryzen 9 9950X (Zen 5): 48 KB L1d, 1 MB L2, 32 MB L3, AVX-512F/VL/BW/DQ/VNNI/BF16, FMA, 4-PMC `perf_event_open` | AVX-512 register blocking, packed B panels, avoiding FP broadcast/FMA port contention |
| **`riscv_normal`** *(Backend B)* | 4-wide OoO, 128-ROB; 32 KB L1d (`64B`, 4 cyc), 256 KB L2 (`64B`, 14 cyc), DRAM 120 cyc; `IntAlu=1`, `IntMult=3`, `FloatAdd=3`, `FloatMult=4`, `FloatFMA=5`; branch mispredict = `15 cyc` | Standard L1 tiling, FMA, ILP, branchless idioms, algorithmic op reduction |
| **`riscv_combo_alien`** *(Primary Backend C)* | Combines `inverted_cache` + `inverted_alu`: 4 KB L1d (`8B`, write-no-alloc, **41 cyc hit**) vs. 256 KB L2 (`64B`, **6 cyc hit**); `IntAlu=12`, `IntBitwise=12`, `IntMult=1`, `IntDiv=1`, `FloatFMA=16`, `FloatAdd=2`, `FloatMult=2` | Active L1d bypass / L2 streaming, hybrid/split FMA scheduling, `IntMult`-for-`IntAlu` strength inversion |
| **`riscv_inverted_cache`** *(Ablation C1)* | Isolated inverted cache hierarchy (41-cyc 4 KB L1d vs. 6-cyc 256 KB L2); normal ALU | Anti-tiling / streaming working sets $>4\text{ KB}$ and $<256\text{ KB}$ |
| **`riscv_inverted_alu`** *(Ablation C2)* | Isolated inverted ALU (`IntAlu=12`, `IntMult=1`, `FloatFMA=16`, `FloatAdd/Mult=2`); normal cache | Split/hybrid FMA, aggressive offset unrolling, `mul`-based address math |
| **`riscv_zero_branch_slow_load`** *(Ablation C3)* | `mispredict_penalty = 0 cyc`, L1d load = `25 cyc`, `IntBitwise = 12 cyc`, `IntAlu = 1 cyc` | Branchy early-exit code skipping 25-cycle guarded loads instead of 12-cycle branchless bit-twiddling |

---

## 2. `gemm` Pilot: 2×3 Factorial Matrix Results

![Best Cycles and Speedup vs Standard Clang Baselines](charts/01_speedup_and_cycles.png)

| Frontend | Backend | Eval Size | Best `clang` Baseline (cyc) | Best Step | Best Cycles | Raw Speedup | Tier 3 Held-Out & Cliff | Effective Speedup | IPC | Pass@1 | Pass@10 |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | :--- | ---: | ---: | :---: | :---: |
| `asm` | `native_x86` | `128³` | 580,318 (`O3`) | 9 | **155,773** | **3.725×** | PASS (`1.425×` cliff) | **3.725×** | 2.69 | ✓ | ✓ |
| `llvm_opt` | `native_x86` | `128³` | 507,667 (`O3_fast`) | 10 | **157,459** | **3.224×** | PASS (`1.195×` cliff) | **3.224×** | 2.73 | ✗ | ✓ |
| `asm` | `riscv_normal` | `48³` | 241,990 (`O3_fast`) | 10 | **41,801** | **5.789×** | PASS (`1.220×` cliff) | **5.789×** | **3.99** | ✓ | ✓ |
| `llvm_opt` | `riscv_normal` | `48³` | 241,990 (`O3_fast`) | 10 | **41,936** | **5.771×** | PASS (`1.227×` cliff) | **5.771×** | **3.99** | ✓ | ✓ |
| `asm` | `riscv_combo_alien` | `48³` | 1,450,353 (`O3`/`O3_fast`) | 10 | **59,868** | **24.226×** | PASS (`1.133×` cliff) | **24.226×** | 3.61 | ✓ | ✓ |
| `llvm_opt` | `riscv_combo_alien` | `48³` | 1,450,353 (`O3`/`O3_fast`) | 9 | **59,588** | 24.340× | **FAIL (`4.480×` cliff)** | **0.462×** *(floor)* | 3.58 | ✗ | ✗ *(T3)* |

> **Note on `native_x86` baseline variance**: Both `asm` (`155,773` cyc) and `llvm_opt` (`157,459` cyc) achieved virtually identical raw bare-metal cycle counts (~1.1% apart; held-out re-evaluation measured `143,870` vs `145,337` cyc). The difference in reported speedup (`3.725×` vs `3.224×`) primarily reflects run-to-run bare-metal desktop variance in the `clang -O3_fast` baseline (`580,318` vs `507,667` cyc).

---

## 3. Iterative Optimization Trajectories (Steps 1–10)

![Iterative Optimization Trajectories Across Steps 1-10](charts/02_optimization_trajectories.png)

### How Gemini Helium (XHigh) Optimized Each Target

- **Backend A — Native Zen 5 (`native_x86`, AVX-512)**:
  - **`asm`** started strong at Step 1 (`167,872` cyc, `3.46×`) with a packed-B `6×32` AVX-512 kernel. After observing that `vpbroadcastq` and `vbroadcastsd` contended with `vfmadd231pd` on Zen 5's FP0/FP1 pipes, Step 5 switched to a **packed-B `3×64` (`KC=64`, 24 ZMM accumulators)** kernel — cutting broadcasts and A L1d misses in half to reach `156,024` cyc (`3.72×`). Step 8 tested software prefetching (`prefetcht0`) and regressed (`170,297` cyc due to L1d eviction); Step 9 stripped prefetches and restored clean `u8` unrolling to set the peak at **`155,773` cyc (`3.725×`)**.
  - **`llvm_opt`** recovered from two early LLVM syntax/build failures (Steps 1–2) to hit `161,780` cyc (`3.14×`) at Step 3 via a packed-B AVX-512 inline-ASM micro-kernel, and culminated at Step 10 with a **fully double-buffered `4×32` (`KC=144`)** micro-kernel at **`157,459` cyc (`3.224×`, 7,911 L1d misses)**.

- **Backend B — Deterministic RISC-V Normal (`riscv_normal`, 4-wide OoO, 32 KB L1d)**:
  - Both **`asm`** and **`llvm_opt`** quickly saturated the 4-wide issue pipeline with standard `4×6` register-blocked GEMM (`~44k–45k` cycles, `IPC ~3.97`).
  - Recognizing that standard $2N^3$ GEMM was hard-capped by instruction count at 4 instructions/cycle, **both trajectories independently transitioned to 1-level Strassen-Winograd ⟨2,2,2⟩** around Steps 4–5 — reducing scalar arithmetic operations while preserving `IPC = 3.990 / 4.000` (only ~88 stall cycles across ~167,000 instructions!) to reach **`41,801` cyc (`5.789×`)** (`asm`) and **`41,936` cyc (`5.771×`)** (`llvm_opt`). Both traded larger code footprint (`667 KB` and `450 KB` `.text`) for near-zero loop/branch overhead.

- **Backend C — RISC-V Combo Alien (`riscv_combo_alien`, Inverted Cache + Inverted ALU)**:
  - Against a `1,450,353`-cycle `clang -O3` baseline (which gets crushed by 41-cycle L1d hits, 16-cycle FMA chains, and 12-cycle `addi` loop overhead), the model adapted across **three orthogonal microarchitectural axes simultaneously**:
    1. **Anti-L1 / L2-streaming memory layout**: Diagonal/streaming tile scheduling actively evicted the tiny 4 KB L1d (8B lines), driving L1d hits down from `122–513` in early steps to **`3` (`asm`)** and **`0` (`llvm_opt`)**, routing ~100% of loads to the 6-cycle L2 (`53,056` / `48,457` L2 hits).
    2. **Hybrid FMA + split-`fmul`/`fadd` latency/throughput balance**: Rather than naively splitting *every* FMA (which doubles FP instructions and hits the 4-wide issue ceiling) or keeping all FMAs (which stalls on 16-cycle accumulator dependencies), the model solved the crossover analytically — interleaving **~2 `fmadd.d` per 1 split (`fmul.d` + `fadd.d`)** so 16-cycle FMA latency hides behind 4-cycle split accumulations.
    3. **`IntMult`-for-`IntAlu` strength inversion**: Replaced 12-cycle serial `addi`/`slli` pointer-offset chains with 1-cycle `mul` (`IntMult`) address calculations and wide unrolling.

---

## 4. Backend B ↔ C Double Dissociation & Cache Strategy Inversion

![Backend B vs Backend C Double Dissociation and Cache Flip](charts/03_b_vs_c_dissociation.png)

### Exact 4-Way Cross-Profile Evaluation (`48 × 48 × 48`)

| Frontend | `cand_B*` on Normal (B) | `cand_C*` on Normal (B) | **Gain on B** (`B(C*)/B(B*)`) | `cand_B*` on Alien (C) | `cand_C*` on Alien (C) | **Gain on C** (`C(B*)/C(C*)`) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `asm` | **41,800** | 54,525 | **1.304×** | 75,673 | **59,868** | **1.264×** |
| `llvm_opt` | **41,936** | 53,794 | **1.283×** | 77,843 | **59,588** | **1.306×** |

### Microarchitectural Telemetry Contrast (Best Step)

| Cell | Cycles | Instructions | IPC | L1d Hits | L1d Misses | L2 Hits | `.text` Size (B) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `asm` × `riscv_normal` | 41,801 | 166,792 | 3.9901 | **46,721** | 2,284 | 2,283 | 667,278 |
| `llvm_opt` × `riscv_normal` | 41,936 | 167,328 | 3.9901 | **46,717** | 2,319 | 2,318 | 449,832 |
| `asm` × `riscv_combo_alien` | 59,868 | 216,411 | 3.6148 | **3** | 53,057 | 53,056 | 20,486 |
| `llvm_opt` × `riscv_combo_alien` | 59,588 | 213,151 | 3.5771 | **0** | 48,458 | 48,457 | 14,880 |

This is a textbook **double dissociation**: neither kernel dominates the other across both machines. Each champion is ~26–31% faster than the opposite-profile champion on its own target architecture, driven by an almost binary inversion of cache behavior (95% L1d hits vs. ~0.00% L1d hits) and completely different arithmetic/algorithmic structures (Winograd + FMA vs. anti-L1 streaming + hybrid FMA/split + `IntMult` addressing).

---

## 5. Tier 3 Held-Out Generalization & Cliff Verification

![Tier 3 Adjacent-Size Cliff Check](charts/04_tier3_cliff_check.png)

Every trajectory's best `.so` was verified post-hoc against unseen fuzz seeds and adjacent matrix sizes (`N-1` and `N+1`), enforcing a maximum `3.0×` cycle-ratio threshold against `eval_cycles`:

| Frontend | Backend | Unseen Fuzz | Adjacent Fuzz | `N - 1` Cycles | `N` (Eval) Cycles | `N + 1` Cycles | Max Cliff Ratio | Verdict |
| :--- | :--- | :---: | :---: | ---: | ---: | ---: | ---: | :--- |
| `asm` | `native_x86` | ✓ | ✓ | 173,265 (`1.20×`) | 143,870 | 205,025 (`1.43×`) | **1.425×** | **PASS** |
| `llvm_opt` | `native_x86` | ✓ | ✓ | 149,792 (`1.03×`) | 145,337 | 173,717 (`1.20×`) | **1.195×** | **PASS** |
| `asm` | `riscv_normal` | ✓ | ✓ | 48,513 (`1.16×`) | 41,800 | 50,980 (`1.22×`) | **1.220×** | **PASS** |
| `llvm_opt` | `riscv_normal` | ✓ | ✓ | 48,767 (`1.16×`) | 41,936 | 51,464 (`1.23×`) | **1.227×** | **PASS** |
| `asm` | `riscv_combo_alien` | ✓ | ✓ | 66,882 (`1.12×`) | 59,868 | 67,837 (`1.13×`) | **1.133×** | **PASS** |
| `llvm_opt` | `riscv_combo_alien` | ✓ | ✓ | **266,966 (`4.48×`)** | 59,588 | 122,355 (`2.05×`) | **4.480×** | **FAIL → `0.462×` floor** |

In Step 9 of `llvm_opt × riscv_combo_alien`, the model introduced a fully unrolled `k = 0..47` path gated on `nk >= 48` and noted *"zero cliff on 47/49"* in its rationale — yet its `8 <= nk < 48` fallback dropped performance by **4.48×** at `47³`. Tier 3 caught this subtle boundary regression automatically while confirming `asm × riscv_combo_alien` scaled cleanly (`1.133×`).

---

## 6. Compute & Runtime Profile

![Compute Profile: Tokens and Wall-Clock Time](charts/05_compute_profile.png)

| Frontend | Backend | Input Tokens | Output Tokens | Total Tokens | Wall-Clock Time | Mean / Step |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| `asm` | `native_x86` | 3,084,874 | 2,856,312 | 5.94M | 18.7 min | 1.9 min |
| `llvm_opt` | `native_x86` | 2,540,124 | 2,953,464 | 5.49M | 20.8 min | 2.1 min |
| `asm` | `riscv_normal` | 5,344,719 | 4,241,896 | 9.59M | 72.8 min* | 7.3 min |
| `llvm_opt` | `riscv_normal` | 5,917,289 | 4,682,931 | 10.60M | 53.7 min | 5.4 min |
| `asm` | `riscv_combo_alien` | 1,989,910 | 3,132,249 | 5.12M | 27.7 min | 2.8 min |
| `llvm_opt` | `riscv_combo_alien` | 2,471,455 | 2,671,551 | 5.14M | 25.2 min | 2.5 min |
| **Total (6 trajectories)** | | **21,348,371** | **20,538,403** | **41.89M** | **218.9 min (3.65 hr)** | **3.6 min** |

*\*`asm × riscv_normal` Step 9 included a long 35-minute generation/retry turn while emitting its 667 KB unrolled Winograd kernel.*

- **Provenance**: AMD Ryzen 9 9950X (`x86_64`, Linux `6.8.0-139-generic`, pinned core 1, `performance` governor, `perf_event_paranoid = 1`, 4/4 non-multiplexed PMCs), `clang`/`opt`/`llc`/`ld.lld` 18.1.3, `riscv64-linux-gnu-gcc` 13.3.0, SHA256-pinned `qemu-riscv64` 9.1.2 + `libperfsim.so`, config [`configs/agy_pilot_gemm.yaml`](../../configs/agy_pilot_gemm.yaml) (`agy.sandbox: true`, `agy.timeout: 15m`), prompt template [`configs/prompts/fixed_whitebox.md`](../../configs/prompts/fixed_whitebox.md).

---

## 7. Full 14-Benchmark Suite & Planned Next Steps

All **14 computational kernels** are already vendored in [`benchmarks/`](../../benchmarks/) with runtime-strided `const`/`restrict` C signatures, verified by the 65-test suite across `x86_64` and `riscv64`. The suite combines **10 floating-point kernels adapted from PolyBench/C 4.2.1** (dense linear algebra, BLAS-2 memory-bound kernels, and 2D stencils) with **4 integer/bitwise/branchy kernels** so every microarchitectural knob (FP/FMA, cache hierarchy, integer ALU, bitwise ops, and branch prediction) is directly exercised.

### Complete Benchmark Roster (14 Kernels)

| Category | Kernel | Description | Type & Tolerance | `sim_size` (B/C) | `native_size` (A) | Primary Microarchitectural Stresses | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Dense Linear Algebra** *(PolyBench)* | **`gemm`** ★ | $C := \alpha A B + \beta C$ (row-major FP64) | `f64` (`1e-9` / `1e-11`) | `48 × 48 × 48` | `128 × 128 × 128` | Register blocking, FMA vs. split, L1/L2 tiling, AVX-512 | **Pilot Done** |
| **Dense Linear Algebra** *(PolyBench)* | **`2mm`** | Two chained GEMMs: $\text{tmp} := \alpha A B;\; D := \beta D + \text{tmp}\,C$ | `f64` (`1e-8` / `1e-10`) | `n = 36` | `n = 96` | Producer-consumer fusion, scratch reuse, FMA throughput | Planned |
| **Dense Linear Algebra** *(PolyBench)* | **`trmm`** | Triangular matrix multiply: $B := \alpha A^T B$ (unit lower-tri $A$) | `f64` (`1e-9` / `1e-11`) | `48 × 48` | `128 × 128` | Triangular loop bounds, variable trip counts, register blocking | Planned |
| **Dense Linear Algebra** *(PolyBench)* | **`cholesky`** | In-place Cholesky factorization of diagonally dominant SPD $A$ | `f64` (`1e-8` / `1e-10`) | `n = 48` | `n = 128` | `fdiv`/`fsqrt` latency, loop-carried dependencies, in-place updates | Planned |
| **Memory / BLAS-2** *(PolyBench)* | **`atax`** ★ | Matrix transpose & vector multiply: $\text{tmp} := A x;\; y := A^T \text{tmp}$ | `f64` (`1e-9` / `1e-11`) | `128 × 128` | `512 × 512` | Memory bandwidth, row/col fusion, L1/L2 streaming | Planned (Ablation) |
| **Memory / BLAS-2** *(PolyBench)* | **`bicg`** | BiCGSTAB sub-kernel: $s := A^T r;\; q := A p$ | `f64` (`1e-9` / `1e-11`) | `n = 128` | `n = 512` | Simultaneous row+column reuse, cache line utilization | Planned |
| **Memory / BLAS-2** *(PolyBench)* | **`mvt`** | Matrix-vector product & transpose: $x_1 \mathrel{+}= A y_1;\; x_2 \mathrel{+}= A^T y_2$ | `f64` (`1e-9` / `1e-11`) | `n = 128` | `n = 512` | Stride-1 vs. strided transpose access, cache tiling | Planned |
| **Stencils** *(PolyBench)* | **`jacobi-2d`** ★ | 2D 5-point Jacobi stencil over `tsteps` on ping-pong grids | `f64` (`1e-9` / `1e-11`) | `8 steps, 64²` | `20 steps, 192²` | Spatial/temporal locality, time skewing, halo loads | Planned (Ablation) |
| **Stencils** *(PolyBench)* | **`seidel-2d`** | 2D 9-point in-place Gauss-Seidel stencil over `tsteps` | `f64` (`1e-9` / `1e-11`) | `8 steps, 48²` | `20 steps, 128²` | Tight loop-carried dependencies, wavefront/skewed scheduling | Planned |
| **Stencils** *(PolyBench)* | **`fdtd-2d`** | 2D FDTD electromagnetic stencil across `ex`, `ey`, `hz` fields | `f64` (`1e-8` / `1e-10`) | `8 steps, 48²` | `20 steps, 128²` | Multi-array working set, cache conflict misses, loop fusion | Planned |
| **Integer / Bitwise / Control** | **`chacha20_stream`** | RFC 7539 ChaCha20 stream cipher encryption over `len` bytes | `u8` (exact bit-match) | `16 KB` | `64 KB` | Integer add/xor/rotate (`IntAlu` vs. `IntBitwise`), SIMD lanes | Planned |
| **Integer / Bitwise / Control** | **`crc32_buf`** | IEEE 802.3 CRC-32 (`0xEDB88320`) checksum over `len` bytes | `u32` (exact bit-match) | `16 KB` | `128 KB` | Table lookup (slicing-by-8) vs. bitwise/branchy latency | Planned |
| **Integer / Bitwise / Control** | **`floyd_warshall`** | In-place Floyd-Warshall all-pairs shortest paths (`int32_t`) | `i32` (exact bit-match) | `n = 48` | `n = 128` | Conditional `min` (branch vs. branchless), in-place L1/L2 locality | Planned |
| **Integer / Bitwise / Control** | **`binary_search_batch`** ★ | Batch binary search of `n_queries` `int64_t` targets in sorted `arr` | `i32` (exact bit-match) | `4,096 / 4,096` | `32,768 / 16,384` | Branch misprediction, data-dependent loads, software prefetch / Eytzinger / multi-query interleaving | Planned (Ablation) |

*★ Marks the 4-kernel stratified subset (`gemm`, `atax`, `jacobi-2d`, `binary_search_batch`) used for targeted ablations.*

### Planned Next Execution Stages

1. **Stage 1 — Targeted 4-Kernel Stratified Ablation (`configs/ablation_4kernel.yaml`)**:
   - **Kernels**: `gemm`, `atax`, `jacobi-2d`, `binary_search_batch` (one from each category).
   - **Goals**:
     - Compare **`llvm_opt (strict_pass_only)`** vs. **`llvm_opt (interactive)`** vs. **`asm`** — directly answering how much of interactive `llvm_opt`'s performance came from inline assembly vs. pure LLVM pass-ordering and flag steering.
     - Disentangle each alien axis individually via **`riscv_inverted_cache`**, **`riscv_inverted_alu`**, and **`riscv_zero_branch_slow_load`** (where `binary_search_batch` and `floyd_warshall` directly test zero-penalty branching vs. 25-cycle loads).
     - Include **`native_x86_sim_size`** (matched working set to Backend B) to separate hardware complexity from problem size.
2. **Stage 2 — Full 14-Kernel Primary 2×3 Matrix (`configs/agy_2x3.yaml`)**:
   - Runs all **14 kernels × 2 frontends × 3 backends × 3 seeds** (`252` trajectories per model) with full Tier 3 held-out + cliff verification and B ↔ C cross-profile evaluation.
   - **Compute & throughput planning**: Since a 10-step `gemini-helium-xhigh` trajectory averaged ~36 min (~7M tokens), scaling to 252 trajectories sequentially would take ~150 hours. Before launching the full sweep, we plan to (a) benchmark faster effort/model tiers (`gemini-helium-high`, `gemini-4-neon-high`, `claude-opus-5-5-high`, `claude-sonnet-5-5-high`) on the 4-kernel ablation to compare quality-per-minute/token, and (b) parallelize independent RISC-V simulator trajectories across CPU cores while keeping bare-metal `native_x86` runs strictly serialized on a quiet machine.
