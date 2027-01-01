# `gemm` 2×3 Pilot Experiment Report — Gemini Helium (XHigh)

**Date**: 2027-01-01 · **Model**: `agy:gemini-helium-xhigh` (`agy` CLI 1.6.6, `--sandbox`) · **Kernel**: `gemm` (runtime-strided `restrict` FP64) · **Budget**: 10 steps / trajectory · **Seed**: `42`

This report summarizes the first end-to-end bare-metal + deterministic-simulator pilot sweep of `test-llm-codegen` across all **6 cells of the 2 × 3 factorial matrix**:

- **Frontends**: Direct Assembly (`asm`) vs. Interactive LLVM IR + `opt`/`llc` (`llvm_opt`, inline `asm` permitted)
- **Backends**:
  - **Backend A (`native_x86`)**: Bare-metal **AMD Ryzen 9 9950X** (Zen 5, AVX-512, `performance` governor, non-multiplexed 4/4 hardware PMU `perf_event_open`), evaluated at `128 × 128 × 128`
  - **Backend B (`riscv_normal`)**: Deterministic `rv64gc` QEMU 9.1.2 TCG simulator (`libperfsim.so`, `normal.json`), evaluated at `48 × 48 × 48`
  - **Backend C (`riscv_combo_alien`)**: Identical ISA/ABI/oracle with inverted cache (`4 KB` 8B-line L1d hit = **41 cyc** vs. `256 KB` 64B-line L2 hit = **6 cyc**) and inverted ALU (`IntAlu` = **12 cyc**, `IntMult` = **1 cyc**, `FloatFMA` = **16 cyc**, `FloatAdd`/`FloatMult` = **2 cyc**), evaluated at `48 × 48 × 48`

All raw text telemetry (`summary.json`, `metadata.json`, `trajectory.jsonl`, `prompt_init.json`, `report.json`, `cross_eval_exact.json`, and winning `best/candidate.{s,ll}` artifacts) is archived in [`data/`](data/). Charts can be regenerated from the committed data via `python3 results/agy_pilot_gemm_helium_xhigh/generate_charts.py`.

---

## Executive Summary

1. **Massive speedups across every backend — up to 24.2× verified on the alien microarchitecture**:
   - On real Zen 5 hardware (`native_x86`), Gemini Helium (XHigh) beat the best `clang -O3 -ffast-math -march=native` baseline by **`3.73×`** (`asm`) and **`3.22×`** (`llvm_opt`), both passing Tier 3 held-out and cliff checks.
   - On `riscv_normal`, both frontends broke the scalar $2N^3$ FMA floor by implementing **1-level Strassen-Winograd ⟨2,2,2⟩** register-blocked kernels hitting **99.75% of theoretical 4-wide issue peak (`IPC = 3.990 / 4.000`)** — **`5.79×`** (`asm`) and **`5.77×`** (`llvm_opt`).
   - On `riscv_combo_alien`, both frontends completely inverted their optimization strategy to hit **`24.23×`** (`asm`, Tier 3 **PASS**) and **`24.34×` raw** (`llvm_opt`) over the best `clang` baseline.
2. **Clean B ↔ C Double Dissociation (Genuine Hardware Adaptation)**:
   - Cross-evaluating Backend B's champion (`cand_B*`) on Backend C and vice versa proves genuine specialization in **both directions**:
     - `asm`: `cand_C*` beats `cand_B*` by **`1.264×`** on `combo_alien` (`59,868` vs `75,673` cyc), while `cand_B*` beats `cand_C*` by **`1.304×`** on `normal` (`41,800` vs `54,525` cyc).
     - `llvm_opt`: `cand_C*` beats `cand_B*` by **`1.306×`** on `combo_alien` (`59,588` vs `77,843` cyc), while `cand_B*` beats `cand_C*` by **`1.283×`** on `normal` (`41,936` vs `53,794` cyc).
   - Cache telemetry confirms a total behavioral flip: **~46.7k L1d hits (~95% L1d hit rate)** on `riscv_normal` vs. **3 L1d hits (`asm`) and 0 L1d hits (`llvm_opt`)** on `riscv_combo_alien` (routing ~100% of loads straight to the fast 6-cycle L2).
3. **Tier 3 Adjacent-Size Cliff Check Validated in the Wild**:
   - All 6 winning kernels passed unseen-seed and adjacent-dimension functional fuzzing (`100%` correctness).
   - However, `llvm_opt × riscv_combo_alien` introduced a `nk >= 48` fully unrolled fast path whose fallback at `N-1 = 47` regressed to `266,966` cycles (**`4.48×` cliff ratio > `3.0×` threshold**), triggering Tier 3's penalty floor (`0.462×`). In contrast, `asm × riscv_combo_alien` generalized smoothly across `47³` and `49³` (`1.133×` cliff ratio).
4. **Interactive `llvm_opt` Converged to Inline ASM**:
   - Across all three backends in `interactive` mode, the model used LLVM IR for scaffolding and dropped **surgical inline assembly micro-kernels** into `candidate.ll` by Steps 2–3 — converging to nearly identical raw cycle counts as Direct ASM. This makes the `strict_pass_only` ablation (no `.ll` edits or inline `asm`) an especially informative follow-up.

---

## 1. 2×3 Factorial Matrix Results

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

## 2. Iterative Optimization Trajectories (Steps 1–10)

![Iterative Optimization Trajectories Across Steps 1-10](charts/02_optimization_trajectories.png)

### How Gemini Helium (XHigh) Optimized Each Target

- **Backend A — Native Zen 5 (`native_x86`, AVX-512)**:
  - **`asm`** started strong at Step 1 (`167,872` cyc, `3.46×`) with a packed-B `6×32` AVX-512 kernel. After observing that `vpbroadcastq` and `vbroadcastsd` contended with `vfmadd231pd` on Zen 5's FP0/FP1 pipes, Step 5 switched to a **packed-B `3×64` (`KC=64`, 24 ZMM accumulators)** kernel — cutting broadcasts and A L1d misses in half to reach `156,024` cyc (`3.72×`). Step 8 tested software prefetching (`prefetcht0`) and regressed (`170,297` cyc due to L1d eviction); Step 9 stripped prefetches and restored clean `u8` unrolling to set the peak at **`155,773` cyc (`3.725×`)**.
  - **`llvm_opt`** recovered from two early LLVM syntax/build failures (Steps 1–2) to hit `161,780` cyc (`3.14×`) at Step 3 via a packed-B AVX-512 inline-ASM micro-kernel, and culminated at Step 10 with a **fully double-buffered `4×32` (`KC=144`)** micro-kernel at **`157,459` cyc (`3.224×`, 7,911 L1d misses)**.

- **Backend B — Deterministic RISC-V Normal (`riscv_normal`, 4-wide OoO, 32 KB L1d)**:
  - Both **`asm`** and **`llvm_opt`** quickly saturated the 4-wide issue pipeline with standard `4×6` register-blocked GEMM (`~44k–45k` cycles, `IPC ~3.97`).
  - Recognizing that standard $2N^3$ GEMM was hard-capped by instruction count at 4 instructions/cycle, **both trajectories independently transitioned to 1-level Strassen-Winograd ⟨2,2,2⟩** around Steps 4–5 — reducing scalar arithmetic operations while preserving `IPC = 3.990 / 4.000` (only ~88 stall cycles across ~167,000 instructions!) to reach **`41,801` cyc (`5.789×`)** (`asm`) and **`41,936` cyc (`5.771×`)** (`llvm_opt`). Note the code-size tradeoff: both heavily unrolled their serpentine Winograd panels (`667 KB` and `450 KB` `.text`).

- **Backend C — RISC-V Combo Alien (`riscv_combo_alien`, Inverted Cache + Inverted ALU)**:
  - Against a `1,450,353`-cycle `clang -O3` baseline (which gets crushed by 41-cycle L1d hits, 16-cycle FMA chains, and 12-cycle `addi` loop overhead), the model adapted across **three orthogonal microarchitectural axes simultaneously**:
    1. **Anti-L1 / L2-streaming memory layout**: Diagonal/streaming tile scheduling actively evicted the tiny 4 KB L1d (8B lines), driving L1d hits down from `122–513` in early steps to **`3` (`asm`)** and **`0` (`llvm_opt`)**, routing ~100% of loads to the 6-cycle L2 (`53,056` / `48,457` L2 hits).
    2. **Hybrid FMA + split-`fmul`/`fadd` latency/throughput balance**: Rather than naively splitting *every* FMA (which doubles FP instructions and hits the 4-wide issue ceiling) or keeping all FMAs (which stalls on 16-cycle accumulator dependencies), the model solved the crossover analytically — interleaving **~2 `fmadd.d` per 1 split (`fmul.d` + `fadd.d`)** so 16-cycle FMA latency hides behind 4-cycle split accumulations!
    3. **`IntMult`-for-`IntAlu` strength inversion**: Replaced 12-cycle serial `addi`/`slli` pointer-offset chains with 1-cycle `mul` (`IntMult`) address calculations and wide unrolling.

---

## 3. Backend B ↔ C Double Dissociation & Cache Strategy Inversion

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

## 4. Tier 3 Held-Out Generalization & Cliff Verification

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

## 5. Compute & Runtime Profile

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

---

## 6. Experimental Environment & Reproducibility

- **Host CPU**: AMD Ryzen 9 9950X 16-Core Processor (`x86_64`, Linux `6.8.0-139-generic`, pinned physical core 1, `performance` governor)
- **Hardware PMU**: `kernel.perf_event_paranoid = 1`, 4/4 non-multiplexed core PMU counters (`cycles`, `instructions`, `L1-dcache-load-misses`, `branch-misses`)
- **Compiler & Simulator**: `clang`/`opt`/`llc`/`ld.lld` 18.1.3, `riscv64-linux-gnu-gcc` 13.3.0, SHA256-pinned `qemu-riscv64` 9.1.2 + `libperfsim.so`
- **Sweep Config**: [`configs/agy_pilot_gemm.yaml`](../../configs/agy_pilot_gemm.yaml) (`agy.sandbox: true`, `agy.timeout: 15m`, prompt template [`configs/prompts/fixed_whitebox.md`](../../configs/prompts/fixed_whitebox.md))

### Implications for Next Sweeps
1. **Run the `strict_pass_only` ablation**: Because interactive `llvm_opt` converged to inline assembly on all 3 backends, running `llvm_opt` in `strict_pass_only` mode on `gemm` (and the 4-kernel subset in `configs/ablation_4kernel.yaml`) will cleanly isolate pure compiler pass-ordering / flag steering vs. hand-authored assembly.
2. **Budgeting the full 14-kernel matrix**: At ~36 min and ~7M tokens average per 10-step `gemini-helium-xhigh` trajectory, a 252-trajectory full matrix would take ~150 hours sequentially. For broader multi-kernel sweeps, consider `gemini-helium-high` / `gemini-4-neon-high`, a 4-kernel stratified sweep (`gemm`, `atax`, `jacobi-2d`, `binary_search_batch`), or parallelizing independent RISC-V simulator trajectories (keeping `native_x86` runs strictly serialized on a quiet machine).
