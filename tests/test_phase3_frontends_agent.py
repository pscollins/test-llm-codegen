"""Phase 3 offline integration tests: asm & llvm_opt frontends, white-box prompts, and 6-cell agent loop via ScriptedMockClient."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

import pytest

from tlc.agent.llm_client import LLMResponse, ScriptedMockClient, ToolCall
from tlc.agent.runner import RunConfig, run_optimization_trajectory
from tlc.frontends.asm import build_asm_candidate
from tlc.frontends.llvm_opt import (
    ALLOWED_LLC_FLAG_PATTERNS,
    ALLOWED_OPT_FLAG_PATTERNS,
    build_llvm_candidate,
    generate_base_ir,
    run_opt_tool,
    validate_flags,
)
from tlc.harness_runner import fuzz_so
from tlc.paths import find_clang, load_kernel_spec, perfsim_plugin


def _compile_ref_to_asm_text(arch: str) -> str:
    spec = load_kernel_spec("gemm")
    clang = find_clang()
    assert clang is not None
    cmd = [clang, "-O2", "-fPIC", "-fno-stack-protector", "-S", spec["ref_c_path"], "-o", "-"]
    if arch == "x86_64":
        cmd.insert(1, "-march=native")
    else:
        cmd[1:1] = ["--target=riscv64-linux-gnu", "-march=rv64gc", "-mabi=lp64d"]
    return subprocess.check_output(cmd, text=True)


def test_base_ir_preserves_restrict_noalias_and_tbaa() -> None:
    spec = load_kernel_spec("gemm")
    ir_x86 = generate_base_ir(spec["ref_c_path"], arch="x86_64")
    assert "noalias" in ir_x86
    assert "!tbaa" in ir_x86
    assert "define dso_local void @kernel_gemm" in ir_x86 or "define void @kernel_gemm" in ir_x86

    ir_rv = generate_base_ir(spec["ref_c_path"], arch="riscv64")
    assert "noalias" in ir_rv
    assert "!tbaa" in ir_rv
    assert "riscv64" in ir_rv


def test_llvm_opt_flag_validation_and_strict_mode(tmp_path: Path) -> None:
    # Reject dangerous flags
    with pytest.raises(ValueError, match="Disallowed opt flag"):
        validate_flags(["-load-pass-plugin=/tmp/evil.so"], ALLOWED_OPT_FLAG_PATTERNS, "opt")
    with pytest.raises(ValueError, match="Disallowed llc flag"):
        validate_flags(["-o=/etc/passwd"], ALLOWED_LLC_FLAG_PATTERNS, "llc")

    # Allow safe flags
    assert validate_flags(["-unroll-count=4", "-fp-contract=off"], ALLOWED_OPT_FLAG_PATTERNS, "opt") == [
        "-unroll-count=4",
        "-fp-contract=off",
    ]

    spec = load_kernel_spec("gemm")
    base_ir = generate_base_ir(spec["ref_c_path"], arch="x86_64")

    # strict_pass_only must reject manual IR edits
    bad = build_llvm_candidate(
        base_ir=base_ir,
        arch="x86_64",
        out_dir=tmp_path / "strict_bad",
        mode="strict_pass_only",
        ir_override=base_ir,
        passes="default<O3>",
    )
    assert not bad.ok
    assert "strict_pass_only" in bad.stderr

    # strict_pass_only succeeds with passes + safe llc flags
    good = build_llvm_candidate(
        base_ir=base_ir,
        arch="x86_64",
        out_dir=tmp_path / "strict_good",
        mode="strict_pass_only",
        passes="default<O3>",
        llc_flags=["-O3", "-fp-contract=off"],
    )
    assert good.ok and good.so_path is not None
    assert fuzz_so(good.so_path, kernel="gemm", arch="x86_64", num_random=5).ok


def test_run_opt_tool_transforms_ir() -> None:
    spec = load_kernel_spec("gemm")
    base_ir = generate_base_ir(spec["ref_c_path"], arch="riscv64")
    res = run_opt_tool(base_ir, passes="mem2reg,instcombine,loop-simplify")
    assert res.ok
    assert "phi " in res.ir_text  # mem2reg promoted allocas to SSA phis


def test_asm_frontend_builds_both_arches(tmp_path: Path) -> None:
    for arch in ("x86_64", "riscv64"):
        asm_text = _compile_ref_to_asm_text(arch)
        b = build_asm_candidate(f"```asm\n{asm_text}\n```", arch=arch, out_dir=tmp_path / arch)
        assert b.ok and b.so_path is not None, f"{arch} asm build failed: {b.stderr}"
        assert fuzz_so(b.so_path, kernel="gemm", arch=arch, num_random=5).ok


@pytest.mark.skipif(not perfsim_plugin().is_file(), reason="libperfsim.so not built")
def test_agent_loop_all_six_primary_cells_offline(tmp_path: Path) -> None:
    """
    Smoke-test all 6 primary matrix cells (2 frontends x 3 backends) with a scripted MockLLMClient
    (zero external API calls):
      - Verifies white-box prompt disclosure (CPU/cache/profile JSON + baselines + ref.c)
      - Verifies failure -> feedback -> recovery iteration (Step 1 fails fuzz/build, Step 2 passes)
      - Verifies interactive run_opt probe within a step on llvm_opt
      - Verifies self-contained runs/<run_id>/ bundle (metadata.json, prompt_init.json, trajectory.jsonl, best/candidate.so, summary.json)
    """
    asm_x86 = _compile_ref_to_asm_text("x86_64")
    asm_rv = _compile_ref_to_asm_text("riscv64")

    cells = [
        ("asm", "native_x86"),
        ("asm", "riscv_normal"),
        ("asm", "riscv_combo_alien"),
        ("llvm_opt", "native_x86"),
        ("llvm_opt", "riscv_normal"),
        ("llvm_opt", "riscv_combo_alien"),
    ]

    for frontend, backend in cells:
        is_x86 = backend == "native_x86"
        if frontend == "asm":
            bad_asm = ".text\n.globl kernel_gemm\nkernel_gemm:\n  ret\n"
            good_asm = asm_x86 if is_x86 else asm_rv
            client = ScriptedMockClient([
                LLMResponse(
                    text="Attempt 1 (deliberately incomplete no-op to test fuzz feedback)",
                    tool_calls=[ToolCall(id="c1", name="submit_asm", arguments={"rationale": "stub", "asm": bad_asm})],
                    input_tokens=500,
                    output_tokens=100,
                ),
                LLMResponse(
                    text="Attempt 2 (fixed implementation)",
                    tool_calls=[ToolCall(id="c2", name="submit_asm", arguments={"rationale": "full", "asm": good_asm})],
                    input_tokens=700,
                    output_tokens=300,
                ),
            ])
        else:
            # Step 1: call run_opt probe first, then submit default<O1>; Step 2: submit default<O3> + -fp-contract=off
            client = ScriptedMockClient([
                LLMResponse(
                    text="Inspecting mem2reg IR",
                    tool_calls=[ToolCall(id="p1", name="run_opt", arguments={"passes": "mem2reg"})],
                    input_tokens=400,
                    output_tokens=60,
                ),
                LLMResponse(
                    text="Submitting O1",
                    tool_calls=[ToolCall(id="s1", name="submit_llvm", arguments={"rationale": "o1", "passes": "default<O1>", "llc_flags": ["-O1"]})],
                    input_tokens=600,
                    output_tokens=80,
                ),
                LLMResponse(
                    text="Submitting O3 split-FMA",
                    tool_calls=[ToolCall(id="s2", name="submit_llvm", arguments={"rationale": "o3_nofma", "passes": "default<O3>", "llc_flags": ["-O3", "-fp-contract=off"]})],
                    input_tokens=650,
                    output_tokens=90,
                ),
            ])

        cfg = RunConfig(
            kernel="gemm",
            frontend=frontend,
            backend=backend,
            model="mock:smoke",
            max_steps=2,
            seed=42,
            warmup=1,
            trials=3,
            output_dir=tmp_path / "runs",
            run_id=f"smoke_{frontend}_{backend}",
        )
        summary = run_optimization_trajectory(cfg, client=client)

        run_dir = Path(summary["run_dir"])
        assert (run_dir / "metadata.json").is_file()
        assert (run_dir / "prompt_init.json").is_file()
        assert (run_dir / "trajectory.jsonl").is_file()
        assert (run_dir / "summary.json").is_file()
        assert (run_dir / "best" / "candidate.so").is_file()

        assert summary["pass_at_t"] is True
        assert summary["best_cycles"] > 0
        assert summary["best_baseline_cycles"] > 0
        assert summary["total_input_tokens"] > 0

        # Verify white-box disclosure in prompt_init.json
        p_init = json.loads((run_dir / "prompt_init.json").read_text(encoding="utf-8"))
        assert "Complete White-Box Hardware Specification" in p_init["user_prompt"]
        assert "kernel_gemm" in p_init["user_prompt"]
        if backend == "riscv_combo_alien":
            assert '"FloatFMA": 16' in p_init["user_prompt"]
            assert '"data_latency": 40' in p_init["user_prompt"]
            # On combo_alien, Step 2 (-fp-contract=off) should beat Step 1 (-O1) and/or baseline
            assert summary["best_step"] == 2
        if frontend == "asm":
            assert summary["pass_at_1"] is False
            assert summary["best_step"] == 2
            # Verify Step 1 failure feedback was passed back into Step 2 messages
            assert len(client.recorded_calls) == 2
            step2_msgs = client.recorded_calls[1]["messages"]
            assert any("FAILED at stage `fuzz`" in m.get("content", "") for m in step2_msgs)
        else:
            # Verify run_opt probe was executed and fed back
            assert summary["pass_at_1"] is True
            lines = [json.loads(ln) for ln in (run_dir / "trajectory.jsonl").read_text(encoding="utf-8").splitlines()]
            assert lines[0]["opt_probes_used"] == 1
