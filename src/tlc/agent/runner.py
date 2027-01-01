"""Iterative white-box LLM optimization runner producing self-contained runs/<run_id>/ bundles."""

from __future__ import annotations

import dataclasses
import datetime
import json
import shutil
import subprocess
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from tlc.agent.feedback import format_build_failure, format_eval_feedback
from tlc.agent.llm_client import BaseLLMClient, ToolCall
from tlc.agent.prompts import build_tool_schemas, build_whitebox_prompts
from tlc.backends.unified import (
    compute_backend_baselines,
    describe_backend_hardware,
    evaluate_candidate_so,
    resolve_backend,
)
from tlc.doctor import collect_doctor_report
from tlc.frontends.asm import build_asm_candidate
from tlc.frontends.llvm_opt import build_llvm_candidate, generate_base_ir, run_opt_tool
from tlc.paths import find_repo_root, load_kernel_spec


def _git_sha(root: Path) -> str:
    proc = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=root, capture_output=True, text=True, check=False)
    return proc.stdout.strip() if proc.returncode == 0 else "unknown"


@dataclass
class RunConfig:
    kernel: str
    frontend: str  # "asm" or "llvm_opt"
    backend: str   # e.g. "native_x86", "riscv_normal", "riscv_combo_alien"
    model: str
    max_steps: int = 15
    seed: int = 42
    llvm_mode: str = "interactive"  # "interactive" or "strict_pass_only"
    temperature: float = 0.2
    max_opt_probes_per_step: int = 5
    warmup: int = 5
    trials: int = 31
    core_id: int | None = None
    output_dir: Path | None = None
    run_id: str | None = None
    prompt_template: Path | None = None


def run_optimization_trajectory(
    cfg: RunConfig,
    client: BaseLLMClient,
    root: Path | None = None,
) -> dict[str, Any]:
    """Execute one full (model, kernel, frontend, backend, seed) trajectory and persist a self-contained run bundle."""
    repo_root = root or find_repo_root()
    backend_cfg = resolve_backend(cfg.backend)
    spec = load_kernel_spec(cfg.kernel, root=repo_root)

    ts = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    safe_model = cfg.model.replace(":", "_").replace("/", "_")
    run_id = cfg.run_id or f"{ts}_{cfg.kernel}_{cfg.frontend}_{cfg.backend}_{safe_model}_s{cfg.seed}"
    run_dir = (cfg.output_dir or (repo_root / "runs")) / run_id
    steps_dir = run_dir / "steps"
    best_dir = run_dir / "best"
    sandbox_dir = run_dir / "agy_sandbox"
    steps_dir.mkdir(parents=True, exist_ok=True)
    best_dir.mkdir(parents=True, exist_ok=True)
    client.prepare_run(sandbox_dir)

    # 1. Gather provenance, hardware spec, baselines, and base IR (if llvm_opt)
    doctor_report = collect_doctor_report(root=repo_root)
    hw_spec = describe_backend_hardware(backend_cfg, root=repo_root)
    baselines = compute_backend_baselines(
        kernel=cfg.kernel,
        backend=backend_cfg,
        warmup=min(cfg.warmup, 3),
        trials=min(cfg.trials, 11),
        core_id=-1 if cfg.core_id is None else cfg.core_id,
        root=repo_root,
    )
    best_baseline_cycles = int(baselines["best_baseline_cycles"])
    penalty_floor = float(baselines["penalty_floor_speedup"])

    base_ir: str | None = None
    if cfg.frontend == "llvm_opt":
        base_ir = generate_base_ir(spec["ref_c_path"], arch=backend_cfg.arch, out_ll=run_dir / "base.ll")

    metadata = {
        "run_id": run_id,
        "timestamp_utc": ts,
        "git_sha": _git_sha(repo_root),
        "config": {k: (str(v) if isinstance(v, Path) else v) for k, v in dataclasses.asdict(cfg).items()},
        "kernel_spec": spec,
        "hardware_spec": hw_spec,
        "baselines": baselines,
        "host_doctor": doctor_report,
    }
    (run_dir / "metadata.json").write_text(json.dumps(metadata, indent=2), encoding="utf-8")

    # 2. Build white-box prompts and tool schemas
    tmpl_path: Path | None = None
    if cfg.prompt_template is not None:
        tmpl_path = cfg.prompt_template if cfg.prompt_template.is_absolute() else (repo_root / cfg.prompt_template)

    system_prompt, initial_user_prompt = build_whitebox_prompts(
        kernel_spec=spec,
        backend=backend_cfg,
        hardware_spec=hw_spec,
        baselines=baselines,
        frontend=cfg.frontend,
        llvm_mode=cfg.llvm_mode,
        base_ir=base_ir,
        max_steps=cfg.max_steps,
        prompt_template_path=tmpl_path,
    )
    tools = build_tool_schemas(cfg.frontend, llvm_mode=cfg.llvm_mode)
    (run_dir / "prompt_init.json").write_text(
        json.dumps({"system_prompt": system_prompt, "user_prompt": initial_user_prompt, "tools": tools}, indent=2),
        encoding="utf-8",
    )

    messages: list[dict[str, Any]] = [{"role": "user", "content": initial_user_prompt}]
    traj_path = run_dir / "trajectory.jsonl"
    traj_path.write_text("", encoding="utf-8")

    best_cycles: int | None = None
    best_step: int | None = None
    pass_at_1 = False
    total_input_tokens = 0
    total_output_tokens = 0

    for step in range(1, cfg.max_steps + 1):
        step_dir = steps_dir / f"step_{step:02d}"
        step_dir.mkdir(parents=True, exist_ok=True)
        t_step_start = time.monotonic()

        opt_probes_used = 0
        submission_call: ToolCall | None = None
        last_text = ""

        # Allow interactive run_opt inspections within the step before a candidate submission
        while submission_call is None:
            resp = client.chat(
                system_prompt=system_prompt,
                messages=messages,
                tools=tools,
                temperature=cfg.temperature,
            )
            total_input_tokens += resp.input_tokens
            total_output_tokens += resp.output_tokens
            last_text = resp.text

            messages.append({
                "role": "assistant",
                "content": resp.text,
                "tool_calls": [
                    {"id": tc.id, "name": tc.name, "arguments": tc.arguments}
                    for tc in resp.tool_calls
                ],
            })

            if not resp.tool_calls:
                # Graceful fallback: if ASM frontend returned a raw fenced code block without tool call
                if cfg.frontend == "asm" and "```" in resp.text:
                    submission_call = ToolCall(id=f"fallback_{step}", name="submit_asm", arguments={"asm": resp.text})
                    break
                messages.append({
                    "role": "user",
                    "content": "Please call the submission tool (`submit_asm` or `submit_llvm`) with your candidate.",
                })
                opt_probes_used += 1
                if opt_probes_used > cfg.max_opt_probes_per_step:
                    break
                continue

            # Process run_opt probes first; capture first submit_* call
            handled_probe = False
            for tc in resp.tool_calls:
                if tc.name == "run_opt" and cfg.frontend == "llvm_opt":
                    handled_probe = True
                    opt_probes_used += 1
                    ir_in = base_ir or ""
                    if cfg.llvm_mode == "interactive" and tc.arguments.get("ir"):
                        ir_in = str(tc.arguments["ir"])
                    elif cfg.llvm_mode == "strict_pass_only" and tc.arguments.get("ir"):
                        messages.append({
                            "role": "tool",
                            "tool_call_id": tc.id,
                            "name": tc.name,
                            "content": "Error: strict_pass_only mode forbids passing custom 'ir' to run_opt.",
                        })
                        continue
                    ores = run_opt_tool(
                        ir_text=ir_in,
                        passes=str(tc.arguments.get("passes", "")),
                        opt_flags=tc.arguments.get("opt_flags"),
                    )
                    if ores.ok:
                        ir_snippet = ores.ir_text
                        if len(ir_snippet) > 12000:
                            ir_snippet = ir_snippet[:12000] + "\n; ... [truncated]"
                        tool_out = f"opt succeeded.\nRemarks: {ores.remarks or '(none)'}\n```llvm\n{ir_snippet}\n```"
                    else:
                        tool_out = f"opt failed:\n{ores.stderr}"
                    messages.append({"role": "tool", "tool_call_id": tc.id, "name": tc.name, "content": tool_out})
                elif tc.name in ("submit_asm", "submit_llvm"):
                    submission_call = tc
                    break
                else:
                    messages.append({
                        "role": "tool",
                        "tool_call_id": tc.id,
                        "name": tc.name,
                        "content": f"Unknown tool '{tc.name}'.",
                    })

            if submission_call is not None:
                break
            if not handled_probe or opt_probes_used >= cfg.max_opt_probes_per_step:
                messages.append({
                    "role": "user",
                    "content": "Probe limit reached for this step. Please call `submit_llvm` now.",
                })
                if opt_probes_used > cfg.max_opt_probes_per_step + 1:
                    break

        step_record: dict[str, Any] = {
            "step": step,
            "opt_probes_used": opt_probes_used,
            "ok": False,
            "stage": "no_submission",
            "wall_s": 0.0,
            "total_input_tokens": total_input_tokens,
            "total_output_tokens": total_output_tokens,
        }

        if submission_call is None:
            step_record["failure_type"] = "no_submission"
            step_record["wall_s"] = round(time.monotonic() - t_step_start, 3)
            with traj_path.open("a", encoding="utf-8") as fp:
                fp.write(json.dumps(step_record) + "\n")
            continue

        # 3. Build candidate.so through the selected frontend
        if cfg.frontend == "asm":
            build_res = build_asm_candidate(
                asm_source=str(submission_call.arguments.get("asm", "")),
                arch=backend_cfg.arch,
                out_dir=step_dir,
            )
        else:
            build_res = build_llvm_candidate(
                base_ir=base_ir or "",
                arch=backend_cfg.arch,
                out_dir=step_dir,
                mode=cfg.llvm_mode,
                ir_override=submission_call.arguments.get("ir"),
                passes=str(submission_call.arguments.get("passes", "")),
                opt_flags=submission_call.arguments.get("opt_flags"),
                llc_flags=submission_call.arguments.get("llc_flags"),
            )

        if not build_res.ok or build_res.so_path is None:
            fb_msg = format_build_failure(step, cfg.max_steps, build_res)
            step_record["stage"] = "build"
            step_record["failure_type"] = "build_failed"
            step_record["stderr"] = build_res.stderr[:2000]
            step_record["wall_s"] = round(time.monotonic() - t_step_start, 3)
        else:
            # 4. Evaluate candidate.so (hygiene -> out-of-process fuzz -> perf)
            ev = evaluate_candidate_so(
                so_path=build_res.so_path,
                kernel=cfg.kernel,
                backend=backend_cfg,
                seed=cfg.seed,
                warmup=cfg.warmup,
                trials=cfg.trials,
                core_id=cfg.core_id,
                root=repo_root,
            )
            fb_msg = format_eval_feedback(step, cfg.max_steps, ev, best_baseline_cycles, best_cycles)
            step_record.update({
                "ok": ev.ok,
                "stage": ev.stage,
                "failure_type": ev.failure_type,
                "signal_name": ev.signal_name,
                "cycles": ev.cycles,
                "instructions": ev.instructions,
                "ipc": ev.ipc,
                "l1d_hits": ev.l1d_hits,
                "l1d_misses": ev.l1d_misses,
                "l2_hits": ev.l2_hits,
                "l2_misses": ev.l2_misses,
                "dram_accesses": ev.dram_accesses,
                "branch_misses": ev.branch_misses,
                "text_size_bytes": ev.text_size_bytes,
                "speedup_vs_best_baseline": (
                    round(best_baseline_cycles / ev.cycles, 4)
                    if (ev.ok and ev.cycles > 0 and best_baseline_cycles > 0)
                    else None
                ),
                "rationale": submission_call.arguments.get("rationale", last_text[:300]),
                "wall_s": round(time.monotonic() - t_step_start, 3),
            })

            if ev.ok:
                if step == 1:
                    pass_at_1 = True
                if best_cycles is None or ev.cycles < best_cycles:
                    best_cycles = ev.cycles
                    best_step = step
                    shutil.copy2(build_res.so_path, best_dir / "candidate.so")
                    if build_res.source_path and build_res.source_path.is_file():
                        shutil.copy2(build_res.source_path, best_dir / build_res.source_path.name)

        # Feed back tool result cleanly
        if submission_call.id.startswith("fallback_"):
            messages.append({"role": "user", "content": fb_msg})
        else:
            messages.append({
                "role": "tool",
                "tool_call_id": submission_call.id,
                "name": submission_call.name,
                "content": fb_msg,
            })

        with traj_path.open("a", encoding="utf-8") as fp:
            fp.write(json.dumps(step_record) + "\n")

    passed_any = best_cycles is not None and best_cycles > 0
    best_speedup = (
        (best_baseline_cycles / best_cycles)
        if (passed_any and best_baseline_cycles > 0 and best_cycles)
        else penalty_floor
    )

    summary = {
        "run_id": run_id,
        "run_dir": str(run_dir),
        "kernel": cfg.kernel,
        "frontend": cfg.frontend,
        "llvm_mode": cfg.llvm_mode if cfg.frontend == "llvm_opt" else None,
        "backend": cfg.backend,
        "arch": backend_cfg.arch,
        "model": cfg.model,
        "seed": cfg.seed,
        "max_steps": cfg.max_steps,
        "pass_at_1": pass_at_1,
        "pass_at_t": passed_any,
        "best_step": best_step,
        "best_cycles": best_cycles,
        "best_baseline_cycles": best_baseline_cycles,
        "best_speedup": round(best_speedup, 4),
        "penalty_floor_applied": not passed_any,
        "best_so_path": str(best_dir / "candidate.so") if passed_any else None,
        "total_input_tokens": total_input_tokens,
        "total_output_tokens": total_output_tokens,
    }
    (run_dir / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    return summary
