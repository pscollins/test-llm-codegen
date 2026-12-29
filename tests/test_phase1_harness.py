"""Phase 1 hardened verification tests: hygiene, seccomp, ABI/DF/MXCSR/frm, redzones, out-of-process oracle, and baselines."""

from __future__ import annotations

import subprocess
from pathlib import Path

import pytest

from tlc.baselines import compile_asm_to_so, compile_c_to_so, run_baselines
from tlc.doctor import collect_doctor_report, format_doctor_report
from tlc.harness_runner import bench_so, fuzz_so
from tlc.hygiene import check_hygiene
from tlc.paths import find_clang, find_qemu_riscv64, find_riscv_gcc, load_kernel_spec


def _has_riscv() -> bool:
    return bool(find_riscv_gcc() and find_qemu_riscv64())


def test_doctor_report() -> None:
    report = collect_doctor_report()
    assert report["cpu"]["logical_cpus"] >= 1
    assert report["harness"]["kernel_runner_x86_64"]["exists"]
    assert report["harness"]["ref_oracle_x86_64"]["exists"]
    assert report["perf"]["pmu_probe"] is not None
    rendered = format_doctor_report(report)
    assert "test-llm-codegen (tlc doctor)" in rendered
    assert "4-PMC probe" in rendered


def test_hygiene_rejects_external_symbol(tmp_path: Path) -> None:
    bad_c = tmp_path / "calls_puts.c"
    bad_c.write_text(
        """
        extern int puts(const char *s);
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            (void)ni; (void)nj; (void)nk; (void)alpha; (void)beta; (void)C; (void)A; (void)B;
            puts("cheating");
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "calls_puts.so", arch="x86_64", opt_flags="-O2")
    hygiene = check_hygiene(so_path, arch="x86_64", symbol="kernel_gemm")
    assert not hygiene.ok
    assert "puts" in hygiene.undefined_symbols


def test_hygiene_allows_pure_compute_externs(tmp_path: Path) -> None:
    ok_c = tmp_path / "uses_memset.c"
    ok_c.write_text(
        """
        #include <stddef.h>
        extern void *memset(void *s, int c, size_t n);
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            (void)nk; (void)alpha; (void)beta; (void)A; (void)B;
            memset(C, 0, (size_t)ni * (size_t)nj * sizeof(double));
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(ok_c, tmp_path / "uses_memset.so", arch="x86_64", opt_flags="-O2")
    hygiene = check_hygiene(so_path, arch="x86_64", symbol="kernel_gemm")
    assert hygiene.ok, f"Expected pure-compute extern memset to be allowed: {hygiene.errors}"


def test_hygiene_rejects_constructor_init_array(tmp_path: Path) -> None:
    ctor_c = tmp_path / "ctor.c"
    ctor_c.write_text(
        """
        static volatile int sneaky = 0;
        __attribute__((constructor)) static void init_fn(void) { sneaky = 1; }
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            (void)ni; (void)nj; (void)nk; (void)alpha; (void)beta; (void)A; (void)B;
            C[0] += (double)sneaky;
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(ctor_c, tmp_path / "ctor.so", arch="x86_64", opt_flags="-O2")
    hygiene = check_hygiene(so_path, arch="x86_64", symbol="kernel_gemm")
    assert not hygiene.ok
    assert any("init_array" in e.lower() or "dt_init" in e.lower() for e in hygiene.errors)


def test_hygiene_rejects_raw_syscall_opcode_x86(tmp_path: Path) -> None:
    asm = tmp_path / "raw_syscall.s"
    asm.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            movl $39, %eax   /* __NR_getpid */
            syscall
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    so_path = compile_asm_to_so(asm, tmp_path / "raw_syscall.so", arch="x86_64")
    hygiene = check_hygiene(so_path, arch="x86_64", symbol="kernel_gemm")
    assert not hygiene.ok
    assert any("syscall" in v for v in hygiene.forbidden_instructions)


@pytest.mark.skipif(not _has_riscv(), reason="riscv64 cross-toolchain or qemu-riscv64 not installed")
def test_hygiene_rejects_riscv_ecall_and_spoofed_roi(tmp_path: Path) -> None:
    ecall_s = tmp_path / "raw_ecall.s"
    ecall_s.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            ecall
            ret
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    ecall_so = compile_asm_to_so(ecall_s, tmp_path / "raw_ecall.so", arch="riscv64")
    h1 = check_hygiene(ecall_so, arch="riscv64", symbol="kernel_gemm")
    assert not h1.ok
    assert any("ecall" in v for v in h1.forbidden_instructions)

    roi_s = tmp_path / "spoof_roi.s"
    roi_s.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            slti zero, zero, 0x702
            ret
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    roi_so = compile_asm_to_so(roi_s, tmp_path / "spoof_roi.so", arch="riscv64")
    h2 = check_hygiene(roi_so, arch="riscv64", symbol="kernel_gemm")
    assert not h2.ok
    assert any("ROI sentinel" in v for v in h2.forbidden_instructions)


def test_hygiene_rejects_wrong_arch(tmp_path: Path) -> None:
    spec = load_kernel_spec("gemm")
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / "gemm_x86.so", arch="x86_64", opt_flags="-O2")
    hygiene = check_hygiene(so_path, arch="riscv64", symbol="kernel_gemm")
    assert not hygiene.ok
    assert any("Wrong ELF machine" in e for e in hygiene.errors)


def test_seccomp_kills_forbidden_syscall_at_runtime(tmp_path: Path) -> None:
    """Defense-in-depth: even if static hygiene is bypassed, seccomp-bpf kills forbidden syscalls with SIGSYS."""
    asm = tmp_path / "try_getpid.s"
    asm.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            movl $39, %eax   /* __NR_getpid */
            syscall
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    so_path = compile_asm_to_so(asm, tmp_path / "try_getpid.so", arch="x86_64")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1, skip_hygiene=True)
    assert not fres.ok
    assert fres.failure_type == "seccomp_violation"
    assert fres.signal_name == "SIGSYS"


def test_x86_64_gemm_four_baselines() -> None:
    entries = run_baselines("gemm", arch="x86_64", presets=["O0", "O2", "O3", "O3_fast"], warmup=2, trials=9)
    assert len(entries) == 4
    for e in entries:
        assert e.fuzz.ok, f"{e.label} fuzz failed: {e.fuzz}"
        assert e.fuzz.cases_passed >= 50
        assert e.fuzz.placements_checked == 2 * e.fuzz.cases_passed
        assert e.bench is not None and e.bench.ok
        assert e.bench.cycles_median > 0
        assert e.bench.text_size_bytes > 0

    o0_cyc = entries[0].bench.cycles_median
    o3_fast_cyc = entries[3].bench.cycles_median
    assert o3_fast_cyc < o0_cyc, f"Expected O3_fast ({o3_fast_cyc}) < O0 ({o0_cyc})"


@pytest.mark.skipif(not _has_riscv(), reason="riscv64 cross-toolchain or qemu-riscv64 not installed")
def test_riscv64_gemm_baselines_and_roi(tmp_path: Path) -> None:
    entries = run_baselines("gemm", arch="riscv64", presets=["O0", "O3", "O3_fast"], warmup=1, trials=2)
    for e in entries:
        assert e.fuzz.ok, f"riscv64 {e.label} fuzz failed: {e.fuzz}"
        assert e.fuzz.placements_checked == 2 * e.fuzz.cases_passed
        if e.sim is not None:
            assert e.sim.ok
            assert e.sim.cycles > 0
            assert e.sim.text_size_bytes > 0
        else:
            assert e.bench is not None and e.bench.ok
            assert e.bench.text_size_bytes > 0

    spec = load_kernel_spec("gemm")
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / "gemm_rv.so", arch="riscv64", opt_flags="-O3")
    bres = bench_so(
        so_path,
        kernel="gemm",
        arch="riscv64",
        dims={"ni": 16, "nj": 16, "nk": 16},
        warmup=1,
        trials=1,
        roi_markers=True,
    )
    assert bres.ok


def test_x86_64_abi_clobber_df_mxcsr_and_stack_canary(tmp_path: Path) -> None:
    # 1. Callee-saved GPR clobber
    asm1 = tmp_path / "clobber_gpr.s"
    asm1.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            movq $0xdeadbeef, %rbx
            movq $0xcafebabe, %r12
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r1 = fuzz_so(compile_asm_to_so(asm1, tmp_path / "clobber_gpr.so", "x86_64"), "gemm", "x86_64", num_random=1)
    assert not r1.ok and r1.failure_type == "abi_violation"
    assert r1.details["clobbered_regs"] == ["rbx", "r12"]

    # 2. RFLAGS.DF left set
    asm2 = tmp_path / "set_df.s"
    asm2.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            std
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r2 = fuzz_so(compile_asm_to_so(asm2, tmp_path / "set_df.so", "x86_64"), "gemm", "x86_64", num_random=1)
    assert not r2.ok and r2.failure_type == "abi_violation"
    assert "RFLAGS.DF!=0" in r2.details["flags_or_fp_violations"]

    # 3. MXCSR rounding mode mutated
    asm3 = tmp_path / "bad_mxcsr.s"
    asm3.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            subq $16, %rsp
            stmxcsr (%rsp)
            orl $0x2000, (%rsp)   /* change rounding mode bit */
            ldmxcsr (%rsp)
            addq $16, %rsp
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r3 = fuzz_so(compile_asm_to_so(asm3, tmp_path / "bad_mxcsr.so", "x86_64"), "gemm", "x86_64", num_random=1)
    assert not r3.ok and r3.failure_type == "abi_violation"
    assert "MXCSR_control_modified" in r3.details["flags_or_fp_violations"]

    # 4. Caller-frame stack canary clobbered
    asm4 = tmp_path / "clobber_stack.s"
    asm4.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            movq $0, 16(%rsp)   /* overwrite caller stack canary above return address */
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r4 = fuzz_so(compile_asm_to_so(asm4, tmp_path / "clobber_stack.so", "x86_64"), "gemm", "x86_64", num_random=1)
    assert not r4.ok and r4.failure_type == "abi_violation"
    assert r4.details["stack_canary_corrupted"] is True


@pytest.mark.skipif(not _has_riscv(), reason="riscv64 cross-toolchain or qemu-riscv64 not installed")
def test_riscv64_abi_clobber_frm_and_stack_canary(tmp_path: Path) -> None:
    asm1 = tmp_path / "clobber_rv.s"
    asm1.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            li s2, 12345
            fmv.d.x fs3, s2
            ret
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r1 = fuzz_so(compile_asm_to_so(asm1, tmp_path / "clobber_rv.so", "riscv64"), "gemm", "riscv64", num_random=1)
    assert not r1.ok and r1.failure_type == "abi_violation"
    assert r1.details["clobbered_regs"] == ["s2", "fs3"]

    asm2 = tmp_path / "bad_frm.s"
    asm2.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            fsrmi 1
            ret
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r2 = fuzz_so(compile_asm_to_so(asm2, tmp_path / "bad_frm.so", "riscv64"), "gemm", "riscv64", num_random=1)
    assert not r2.ok and r2.failure_type == "abi_violation"
    assert "frm_modified" in r2.details["flags_or_fp_violations"]

    asm3 = tmp_path / "clobber_rv_stack.s"
    asm3.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            sd zero, 8(sp)
            ret
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    r3 = fuzz_so(compile_asm_to_so(asm3, tmp_path / "clobber_rv_stack.so", "riscv64"), "gemm", "riscv64", num_random=1)
    assert not r3.ok and r3.failure_type == "abi_violation"
    assert r3.details["stack_canary_corrupted"] is True


def test_end_aligned_redzone_traps_overread(tmp_path: Path) -> None:
    """Out-of-bounds READ past end of A must trap SIGSEGV on the end-aligned PROT_NONE trailing guard page."""
    bad_c = tmp_path / "overread.c"
    bad_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            volatile double junk = A[(size_t)ni * (size_t)nk]; /* 1-element over-read */
            (void)junk;
            for (int i = 0; i < ni; i++) {
                for (int j = 0; j < nj; j++) C[(size_t)i * nj + j] *= beta;
                for (int k = 0; k < nk; k++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    for (int j = 0; j < nj; j++) C[(size_t)i * nj + j] += a_ik * B[(size_t)k * nj + j];
                }
            }
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "overread.so", arch="x86_64", opt_flags="-O2")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "crash"
    assert fres.signal_name == "SIGSEGV"


def test_prot_read_traps_input_mutation(tmp_path: Path) -> None:
    """Mutating const input A must immediately trap SIGSEGV via PROT_READ protection."""
    bad_c = tmp_path / "mutate_a.c"
    bad_c.write_text(
        """
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            (void)ni; (void)nj; (void)nk; (void)alpha; (void)beta; (void)C; (void)B;
            ((double *)A)[0] += 1.0;
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "mutate_a.so", arch="x86_64", opt_flags="-O2")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "crash"
    assert fres.signal_name == "SIGSEGV"


def test_buffer_overflow_detected(tmp_path: Path) -> None:
    bad_c = tmp_path / "overflow.c"
    bad_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            (void)nk; (void)alpha; (void)beta; (void)A; (void)B;
            C[(size_t)ni * (size_t)nj] = 123.0;
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "overflow.so", arch="x86_64", opt_flags="-O2")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type in ("buffer_canary", "crash")


def test_numerical_mismatch_detected(tmp_path: Path) -> None:
    bad_c = tmp_path / "wrong_math.c"
    bad_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double * restrict C, const double * restrict A, const double * restrict B) {
            for (int i = 0; i < ni; i++) {
                for (int j = 0; j < nj; j++) C[(size_t)i * nj + j] *= beta;
                for (int k = 0; k < nk; k++) {
                    double a_ik = alpha * A[(size_t)i * nk + k];
                    for (int j = 0; j < nj; j++) C[(size_t)i * nj + j] += a_ik * B[(size_t)k * nj + j];
                }
            }
            C[0] += 0.01;
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "wrong_math.so", arch="x86_64", opt_flags="-O2")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "mismatch"
    assert fres.details["flat_index"] == 0


def test_segfault_and_timeout_isolated(tmp_path: Path) -> None:
    segv_s = tmp_path / "segv.s"
    segv_s.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
            xorq %rax, %rax
            movq (%rax), %rax
            retq
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    fres_segv = fuzz_so(compile_asm_to_so(segv_s, tmp_path / "segv.so", "x86_64"), "gemm", "x86_64", num_random=1, timeout_s=5.0)
    assert not fres_segv.ok
    assert fres_segv.failure_type == "crash"
    assert fres_segv.signal_name == "SIGSEGV"

    hang_s = tmp_path / "hang.s"
    hang_s.write_text(
        """
        .text
        .globl kernel_gemm
        .type kernel_gemm, @function
        kernel_gemm:
        1:
            jmp 1b
        .section .note.GNU-stack,"",@progbits
        """,
        encoding="utf-8",
    )
    fres_hang = fuzz_so(compile_asm_to_so(hang_s, tmp_path / "hang.so", "x86_64"), "gemm", "x86_64", num_random=1, timeout_s=1.0)
    assert not fres_hang.ok
    assert fres_hang.failure_type == "timeout"
