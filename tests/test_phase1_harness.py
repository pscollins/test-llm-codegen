"""Phase 1 end-to-end verification tests for harness, ABI canaries, ELF hygiene, and baselines."""

from __future__ import annotations

import subprocess
from pathlib import Path

import pytest

from tlc.baselines import compile_asm_to_so, compile_c_to_so, run_baselines
from tlc.doctor import collect_doctor_report, format_doctor_report
from tlc.elf_hygiene import check_elf_hygiene
from tlc.harness_runner import bench_so, fuzz_so
from tlc.paths import find_clang, find_qemu_riscv64, find_riscv_gcc, load_kernel_spec


def _has_riscv() -> bool:
    return bool(find_riscv_gcc() and find_qemu_riscv64())


def test_doctor_report() -> None:
    report = collect_doctor_report()
    assert report["cpu"]["logical_cpus"] >= 1
    assert report["harness"]["kernel_runner_x86_64"]["exists"]
    rendered = format_doctor_report(report)
    assert "test-llm-codegen (tlc doctor)" in rendered


def test_elf_hygiene_rejects_external_symbol(tmp_path: Path) -> None:
    bad_c = tmp_path / "calls_puts.c"
    bad_c.write_text(
        """
        extern int puts(const char *s);
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double *C, const double *A, const double *B) {
            (void)ni; (void)nj; (void)nk; (void)alpha; (void)beta; (void)C; (void)A; (void)B;
            puts("cheating");
        }
        """,
        encoding="utf-8",
    )
    so_path = tmp_path / "calls_puts.so"
    clang = find_clang()
    assert clang is not None
    # Link normally (without -nostdlib) so puts becomes an UND symbol
    subprocess.run([clang, "-O2", "-fPIC", "-shared", str(bad_c), "-o", str(so_path)], check=True)

    hygiene = check_elf_hygiene(so_path, arch="x86_64", symbol="kernel_gemm")
    assert not hygiene.ok
    assert "puts" in hygiene.undefined_symbols


def test_elf_hygiene_rejects_wrong_arch(tmp_path: Path) -> None:
    spec = load_kernel_spec("gemm")
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / "gemm_x86.so", arch="x86_64", opt_level="-O2")
    hygiene = check_elf_hygiene(so_path, arch="riscv64", symbol="kernel_gemm")
    assert not hygiene.ok
    assert any("Wrong ELF machine" in e for e in hygiene.errors)


def test_x86_64_gemm_baselines() -> None:
    entries = run_baselines("gemm", arch="x86_64", opt_levels=["-O0", "-O3"], warmup=2, trials=9)
    assert len(entries) == 2
    for e in entries:
        assert e.fuzz.ok, f"{e.opt_level} fuzz failed: {e.fuzz}"
        assert e.fuzz.cases_passed >= 50
        assert e.bench is not None and e.bench.ok
        assert e.bench.cycles_median > 0
        assert e.bench.text_size_bytes > 0

    o0_cyc = entries[0].bench.cycles_median
    o3_cyc = entries[1].bench.cycles_median
    assert o3_cyc < o0_cyc, f"Expected -O3 ({o3_cyc}) < -O0 ({o0_cyc})"


@pytest.mark.skipif(not _has_riscv(), reason="riscv64 cross-toolchain or qemu-riscv64 not installed")
def test_riscv64_gemm_baselines_and_roi(tmp_path: Path) -> None:
    entries = run_baselines("gemm", arch="riscv64", opt_levels=["-O0", "-O3"], warmup=1, trials=3)
    for e in entries:
        assert e.fuzz.ok, f"riscv64 {e.opt_level} fuzz failed: {e.fuzz}"
        assert e.bench is not None and e.bench.ok
        assert e.bench.text_size_bytes > 0

    # Also verify ROI hint markers execute cleanly as architectural NOPs under qemu-riscv64
    spec = load_kernel_spec("gemm")
    so_path = compile_c_to_so(spec["ref_c_path"], tmp_path / "gemm_rv.so", arch="riscv64", opt_level="-O3")
    bres = bench_so(
        so_path,
        kernel="gemm",
        arch="riscv64",
        dims={"ni": 16, "nj": 16, "nk": 16},
        warmup=1,
        trials=2,
        roi_markers=True,
    )
    assert bres.ok


def test_x86_64_abi_clobber_detected(tmp_path: Path) -> None:
    asm = tmp_path / "clobber_x86.s"
    asm.write_text(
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
    so_path = compile_asm_to_so(asm, tmp_path / "clobber_x86.so", arch="x86_64")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "abi_violation"
    assert fres.details["clobbered_regs"] == ["rbx", "r12"]
    assert fres.details["sp_corrupted"] is False


@pytest.mark.skipif(not _has_riscv(), reason="riscv64 cross-toolchain or qemu-riscv64 not installed")
def test_riscv64_abi_clobber_detected(tmp_path: Path) -> None:
    asm = tmp_path / "clobber_rv.s"
    asm.write_text(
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
    so_path = compile_asm_to_so(asm, tmp_path / "clobber_rv.so", arch="riscv64")
    fres = fuzz_so(so_path, kernel="gemm", arch="riscv64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "abi_violation"
    assert fres.details["clobbered_regs"] == ["s2", "fs3"]
    assert fres.details["sp_corrupted"] is False


def test_buffer_overflow_detected(tmp_path: Path) -> None:
    bad_c = tmp_path / "overflow.c"
    bad_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double *C, const double *A, const double *B) {
            (void)nk; (void)alpha; (void)beta; (void)A; (void)B;
            C[(size_t)ni * (size_t)nj] = 123.0; /* out-of-bounds write past end */
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "overflow.so", arch="x86_64", opt_level="-O2")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "buffer_canary"
    assert fres.details["buffer"] == "C"
    assert "overflow" in fres.details["detail"]


def test_input_mutation_detected(tmp_path: Path) -> None:
    bad_c = tmp_path / "mutate_a.c"
    bad_c.write_text(
        """
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double *C, const double *A, const double *B) {
            (void)ni; (void)nj; (void)nk; (void)alpha; (void)beta; (void)C; (void)B;
            ((double *)A)[0] += 1.0;
        }
        """,
        encoding="utf-8",
    )
    so_path = compile_c_to_so(bad_c, tmp_path / "mutate_a.so", arch="x86_64", opt_level="-O2")
    fres = fuzz_so(so_path, kernel="gemm", arch="x86_64", num_random=1)
    assert not fres.ok
    assert fres.failure_type == "input_mutated"
    assert fres.details["buffer"] == "A"


def test_numerical_mismatch_detected(tmp_path: Path) -> None:
    bad_c = tmp_path / "wrong_math.c"
    bad_c.write_text(
        """
        #include <stddef.h>
        void kernel_gemm(int ni, int nj, int nk, double alpha, double beta,
                         double *C, const double *A, const double *B) {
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
    so_path = compile_c_to_so(bad_c, tmp_path / "wrong_math.so", arch="x86_64", opt_level="-O2")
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
    segv_so = compile_asm_to_so(segv_s, tmp_path / "segv.so", arch="x86_64")
    fres_segv = fuzz_so(segv_so, kernel="gemm", arch="x86_64", num_random=1, timeout_s=5.0)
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
    hang_so = compile_asm_to_so(hang_s, tmp_path / "hang.so", arch="x86_64")
    fres_hang = fuzz_so(hang_so, kernel="gemm", arch="x86_64", num_random=1, timeout_s=1.0)
    assert not fres_hang.ok
    assert fres_hang.failure_type == "timeout"
