"""Offline tests for the sandboxed Antigravity CLI (`agy`) provider, fixed prompt template, and agy sweep configs."""

from __future__ import annotations

import json
import os
import stat
import subprocess
import sys
from pathlib import Path
from typing import Any

from tlc.agent.llm_client import AgyCLIClient, create_llm_client
from tlc.agent.prompts import build_whitebox_prompts
from tlc.agent.runner import RunConfig, run_optimization_trajectory
from tlc.backends.unified import compute_backend_baselines, describe_backend_hardware, resolve_backend
from tlc.eval.sweep import execute_sweep
from tlc.paths import find_clang, find_repo_root, load_kernel_spec

REPO_ROOT = find_repo_root()


def _make_fake_agy(
    tmp_path: Path,
    responses: list[dict[str, Any]],
    *,
    pretty_json: bool = False,
) -> tuple[Path, Path]:
    """Create a fake executable `agy` script that logs argv/cwd/schema and emits JSON envelopes."""
    resp_file = tmp_path / "fake_agy_responses.json"
    state_file = tmp_path / "fake_agy_state.txt"
    log_file = tmp_path / "fake_agy_log.jsonl"
    resp_file.write_text(json.dumps(responses), encoding="utf-8")
    state_file.write_text("0", encoding="utf-8")

    script = f"""#!{sys.executable}
import json
import os
import sys
from pathlib import Path

argv = sys.argv[1:]
idx_path = Path({str(state_file)!r})
idx = int(idx_path.read_text(encoding="utf-8").strip())
idx_path.write_text(str(idx + 1), encoding="utf-8")

schema_contents = None
if "--json-schema" in argv:
    s_pos = argv.index("--json-schema") + 1
    schema_contents = json.loads(Path(argv[s_pos]).read_text(encoding="utf-8"))

log_entry = {{
    "call_index": idx,
    "cwd": os.getcwd(),
    "argv": argv,
    "schema": schema_contents,
}}
with Path({str(log_file)!r}).open("a", encoding="utf-8") as fp:
    fp.write(json.dumps(log_entry) + "\\n")

responses = json.loads(Path({str(resp_file)!r}).read_text(encoding="utf-8"))
resp = responses[idx] if idx < len(responses) else responses[-1]
if {pretty_json!r}:
    print(json.dumps(resp, indent=2))
else:
    print(json.dumps(resp))
"""
    bin_path = tmp_path / "fake_agy"
    bin_path.write_text(script, encoding="utf-8")
    bin_path.chmod(bin_path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    return bin_path, log_file


def _compile_ref_to_riscv_asm(kernel: str, out_s: Path) -> str:
    spec = load_kernel_spec(kernel, root=REPO_ROOT)
    clang = find_clang()
    assert clang
    proc = subprocess.run(
        [
            clang,
            "--target=riscv64-linux-gnu",
            "-march=rv64gc",
            "-mabi=lp64d",
            "-O2",
            "-fPIC",
            "-S",
            str(spec["ref_c_path"]),
            "-o",
            str(out_s),
        ],
        capture_output=True,
        text=True,
        check=False,
    )
    assert proc.returncode == 0, proc.stderr
    return out_s.read_text(encoding="utf-8")


def test_fixed_whitebox_prompt_template_renders_cleanly() -> None:
    tmpl = REPO_ROOT / "configs" / "prompts" / "fixed_whitebox.md"
    assert tmpl.is_file()
    spec = load_kernel_spec("gemm", root=REPO_ROOT)

    for backend_name, frontend, llvm_mode in (
        ("native_x86", "asm", "interactive"),
        ("riscv_combo_alien", "llvm_opt", "interactive"),
        ("riscv_normal", "llvm_opt", "strict_pass_only"),
    ):
        backend = resolve_backend(backend_name)
        hw = describe_backend_hardware(backend, root=REPO_ROOT)
        baselines = compute_backend_baselines("gemm", backend, warmup=1, trials=3, root=REPO_ROOT)
        base_ir = "define void @kernel_gemm() { ret void }\n" if frontend == "llvm_opt" else None
        sys_p, user_p = build_whitebox_prompts(
            kernel_spec=spec,
            backend=backend,
            hardware_spec=hw,
            baselines=baselines,
            frontend=frontend,
            llvm_mode=llvm_mode,
            base_ir=base_ir,
            max_steps=10,
            prompt_template_path=tmpl,
        )
        assert "{{" not in user_p and "}}" not in user_p, f"Unreplaced placeholder in {backend_name}/{frontend}"
        assert "# Fixed White-Box Codegen Experiment Prompt" in user_p
        assert "kernel_gemm" in user_p
        assert "kernel_gemm" in sys_p
        if frontend == "llvm_opt":
            assert "base.ll" in user_p
            if llvm_mode == "strict_pass_only":
                assert "Strict Pass-Only Mode" in user_p
            else:
                assert "Interactive Mode" in user_p


def test_agy_cli_asm_trajectory_sandbox_and_conversation_resume(tmp_path: Path) -> None:
    valid_asm = _compile_ref_to_riscv_asm("gemm", tmp_path / "gemm_ref.s")
    responses = [
        {
            "conversation_id": "conv-asm-001",
            "status": "SUCCESS",
            "response": "step 1 invalid asm",
            "structured_output": {
                "rationale": "deliberate syntax error on step 1",
                "asm": ".text\n.globl kernel_gemm\nkernel_gemm:\n  totally_invalid_opcode x0, x1\n",
            },
            "duration_seconds": 1.2,
            "num_turns": 1,
            "usage": {"input_tokens": 500, "output_tokens": 80, "total_tokens": 580},
        },
        {
            "conversation_id": "conv-asm-001",
            "status": "SUCCESS",
            "response": "step 2 fixed asm",
            "structured_output": {
                "rationale": "fixed valid rv64gc assembly",
                "asm": valid_asm,
            },
            "duration_seconds": 1.4,
            "num_turns": 2,
            "usage": {"input_tokens": 600, "output_tokens": 220, "total_tokens": 820},
        },
    ]
    fake_agy, log_file = _make_fake_agy(tmp_path, responses, pretty_json=True)

    client = create_llm_client(
        "agy:gemini-4-neon-high@high",
        agy_sandbox=True,
        agy_timeout="3m",
        agy_mode="default",
        agy_bin=str(fake_agy),
    )
    assert isinstance(client, AgyCLIClient)

    cfg = RunConfig(
        kernel="gemm",
        frontend="asm",
        backend="riscv_normal",
        model="agy:gemini-4-neon-high@high",
        max_steps=2,
        seed=42,
        output_dir=tmp_path / "runs",
        run_id="test_agy_asm",
        prompt_template=Path("configs/prompts/fixed_whitebox.md"),
    )
    summary = run_optimization_trajectory(cfg, client=client, root=REPO_ROOT)

    assert summary["pass_at_1"] is False
    assert summary["pass_at_t"] is True
    assert summary["best_step"] == 2
    assert summary["total_input_tokens"] == 1100
    assert summary["total_output_tokens"] == 300

    logs = [json.loads(line) for line in log_file.read_text(encoding="utf-8").splitlines()]
    assert len(logs) == 2

    expected_sandbox = str((tmp_path / "runs" / "test_agy_asm" / "agy_sandbox").resolve())
    for entry in logs:
        assert str(Path(entry["cwd"]).resolve()) == expected_sandbox
        assert str(Path(entry["cwd"]).resolve()) != str(REPO_ROOT.resolve())
        argv = entry["argv"]
        assert "--sandbox" in argv
        assert "--output-format" in argv and argv[argv.index("--output-format") + 1] == "json"
        assert "--model" in argv and argv[argv.index("--model") + 1] == "gemini-4-neon-high"
        assert "--effort" in argv and argv[argv.index("--effort") + 1] == "high"
        assert "--print-timeout" in argv and argv[argv.index("--print-timeout") + 1] == "3m"
        assert "--mode" in argv and argv[argv.index("--mode") + 1] == "default"
        assert set(entry["schema"]["properties"].keys()) == {"rationale", "asm"}
        assert entry["schema"]["required"] == ["rationale", "asm"]

    # Turn 1 starts fresh conversation with fixed whitebox prompt; Turn 2 resumes --conversation
    assert "--conversation" not in logs[0]["argv"]
    turn1_prompt = logs[0]["argv"][logs[0]["argv"].index("-p") + 1]
    assert "# Fixed White-Box Codegen Experiment Prompt" in turn1_prompt

    assert "--conversation" in logs[1]["argv"]
    assert logs[1]["argv"][logs[1]["argv"].index("--conversation") + 1] == "conv-asm-001"
    turn2_prompt = logs[1]["argv"][logs[1]["argv"].index("-p") + 1]
    assert "BUILD FAILED" in turn2_prompt


def test_agy_cli_llvm_opt_interactive_and_strict_pass_only(tmp_path: Path) -> None:
    # 1) Interactive mode: run_opt probe followed by submit_llvm
    inter_dir = tmp_path / "inter"
    inter_dir.mkdir()
    inter_responses = [
        {
            "conversation_id": "conv-llvm-inter",
            "status": "SUCCESS",
            "structured_output": {
                "action": "run_opt",
                "passes": "default<O2>",
                "opt_flags": [],
            },
            "usage": {"input_tokens": 300, "output_tokens": 40},
        },
        {
            "conversation_id": "conv-llvm-inter",
            "status": "SUCCESS",
            "structured_output": {
                "action": "submit_llvm",
                "rationale": "apply O3 pipeline",
                "passes": "default<O3>",
                "opt_flags": [],
                "llc_flags": ["-O3"],
            },
            "usage": {"input_tokens": 350, "output_tokens": 55},
        },
    ]
    fake_agy_i, log_i = _make_fake_agy(inter_dir, inter_responses)
    client_i = create_llm_client("agy:gemini-helium-high", agy_sandbox=True, agy_bin=str(fake_agy_i))
    cfg_i = RunConfig(
        kernel="gemm",
        frontend="llvm_opt",
        llvm_mode="interactive",
        backend="riscv_combo_alien",
        model="agy:gemini-helium-high",
        max_steps=1,
        seed=42,
        output_dir=inter_dir / "runs",
        run_id="llvm_inter",
        prompt_template=Path("configs/prompts/fixed_whitebox.md"),
    )
    sum_i = run_optimization_trajectory(cfg_i, client=client_i, root=REPO_ROOT)
    assert sum_i["pass_at_1"] is True
    logs_i = [json.loads(l) for l in log_i.read_text(encoding="utf-8").splitlines()]
    assert len(logs_i) == 2
    assert "ir" in logs_i[0]["schema"]["properties"]
    assert "--conversation" not in logs_i[0]["argv"]
    assert logs_i[1]["argv"][logs_i[1]["argv"].index("--conversation") + 1] == "conv-llvm-inter"
    assert "opt succeeded" in logs_i[1]["argv"][logs_i[1]["argv"].index("-p") + 1]

    # 2) Strict pass-only mode: schema excludes "ir"
    strict_dir = tmp_path / "strict"
    strict_dir.mkdir()
    strict_responses = [
        {
            "conversation_id": "conv-llvm-strict",
            "status": "SUCCESS",
            "structured_output": {
                "action": "submit_llvm",
                "rationale": "disable FMA contraction for alien ALU",
                "passes": "default<O3>",
                "opt_flags": [],
                "llc_flags": ["-O3", "-fp-contract=off"],
            },
            "usage": {"input_tokens": 250, "output_tokens": 35},
        }
    ]
    fake_agy_s, log_s = _make_fake_agy(strict_dir, strict_responses)
    client_s = create_llm_client("agy:gemini-helium-high", agy_sandbox=True, agy_bin=str(fake_agy_s))
    cfg_s = RunConfig(
        kernel="gemm",
        frontend="llvm_opt",
        llvm_mode="strict_pass_only",
        backend="riscv_combo_alien",
        model="agy:gemini-helium-high",
        max_steps=1,
        seed=42,
        output_dir=strict_dir / "runs",
        run_id="llvm_strict",
        prompt_template=Path("configs/prompts/fixed_whitebox.md"),
    )
    sum_s = run_optimization_trajectory(cfg_s, client=client_s, root=REPO_ROOT)
    assert sum_s["pass_at_1"] is True
    logs_s = [json.loads(l) for l in log_s.read_text(encoding="utf-8").splitlines()]
    assert len(logs_s) == 1
    assert "ir" not in logs_s[0]["schema"]["properties"]


def test_agy_configs_dry_run_permissions_and_offline_sweep(tmp_path: Path) -> None:
    # 1) Verify permissions example JSON structure
    perm_path = REPO_ROOT / "configs" / "agy_permissions.example.json"
    perm_data = json.loads(perm_path.read_text(encoding="utf-8"))
    assert "permissions" in perm_data and len(perm_data["permissions"]["deny"]) >= 10

    # 2) Dry-run pilot (6 runs) and full 2x3 (252 runs) configs
    pilot_plan = execute_sweep(REPO_ROOT / "configs" / "agy_pilot_gemm.yaml", dry_run=True, root=REPO_ROOT)
    assert pilot_plan["total_runs"] == 6
    assert pilot_plan["agy"]["sandbox"] is True
    assert pilot_plan["prompt_template"].endswith("configs/prompts/fixed_whitebox.md")

    full_plan = execute_sweep(REPO_ROOT / "configs" / "agy_2x3.yaml", dry_run=True, root=REPO_ROOT)
    assert full_plan["total_runs"] == 252
    assert full_plan["agy"]["sandbox"] is True

    # 3) End-to-end 1-run offline sweep with agy:default + Tier 3 held-out verification
    fake_agy, log_file = _make_fake_agy(
        tmp_path,
        [
            {
                "conversation_id": "conv-sweep-1",
                "status": "SUCCESS",
                "structured_output": {
                    "action": "submit_llvm",
                    "rationale": "standard O2",
                    "passes": "default<O2>",
                    "opt_flags": [],
                    "llc_flags": ["-O2"],
                },
                "usage": {"input_tokens": 200, "output_tokens": 30},
            }
        ],
    )
    sweep_cfg = tmp_path / "mini_agy_sweep.yaml"
    sweep_cfg.write_text(
        f"""name: mini_agy_sweep
output_dir: {tmp_path / 'sweep_runs'}
prompt_template: configs/prompts/fixed_whitebox.md
models:
  - agy:default
agy:
  sandbox: true
  timeout: 2m
kernels:
  - gemm
frontends:
  - name: llvm_opt
    llvm_mode: interactive
backends:
  - riscv_normal
seeds: [42]
max_steps: 1
""",
        encoding="utf-8",
    )
    res = execute_sweep(sweep_cfg, dry_run=False, verify_heldout=True, agy_bin_override=str(fake_agy), root=REPO_ROOT)
    assert res["total_runs"] == 1
    s = res["summaries"][0]
    assert s["pass_at_t"] is True
    assert s["tier3_passed"] is True

    logs = [json.loads(l) for l in log_file.read_text(encoding="utf-8").splitlines()]
    assert len(logs) == 1
    assert "--sandbox" in logs[0]["argv"]
    assert "--model" not in logs[0]["argv"]  # agy:default omits --model
    assert logs[0]["argv"][logs[0]["argv"].index("--print-timeout") + 1] == "2m"


def test_agy_cli_retries_transient_network_errors(tmp_path: Path) -> None:
    fake_agy, log_file = _make_fake_agy(
        tmp_path,
        [
            {
                "status": "ERROR",
                "error": "There was a network issue connecting to the server, please try again.",
            },
            {
                "conversation_id": "conv-retry-1",
                "status": "SUCCESS",
                "structured_output": {
                    "rationale": "recovered after transient error",
                    "asm": ".text\n.globl kernel_gemm\nkernel_gemm:\n  ret\n",
                },
                "usage": {"input_tokens": 100, "output_tokens": 25},
            },
        ],
    )
    client = AgyCLIClient(
        model="gemini-helium-xhigh",
        agy_bin=str(fake_agy),
        sandbox_dir=tmp_path / "sbx",
        max_retries=2,
        retry_delay_s=0.0,
    )
    resp = client.chat(
        system_prompt="sys",
        messages=[{"role": "user", "content": "hello"}],
        tools=[{"name": "submit_asm", "description": "", "parameters": {}}],
    )
    assert client.conversation_id == "conv-retry-1"
    assert len(resp.tool_calls) == 1
    assert resp.tool_calls[0].name == "submit_asm"
    logs = [json.loads(l) for l in log_file.read_text(encoding="utf-8").splitlines()]
    assert len(logs) == 2
