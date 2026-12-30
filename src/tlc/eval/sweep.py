"""Experiment matrix sweep planner and resumable runner (src/tlc/eval/sweep.py)."""

from __future__ import annotations

import dataclasses
import json
from pathlib import Path
from typing import Any

import yaml

from tlc.agent.llm_client import BaseLLMClient, create_llm_client
from tlc.agent.runner import RunConfig, run_optimization_trajectory
from tlc.eval.heldout_verify import run_heldout_verification
from tlc.paths import find_repo_root, list_kernels


def expand_sweep_plan(config_path: Path | str, root: Path | None = None) -> tuple[dict[str, Any], list[RunConfig]]:
    """Expand a YAML matrix config into deterministic RunConfig entries without executing any runs."""
    repo_root = root or find_repo_root()
    cfg_raw = yaml.safe_load(Path(config_path).read_text(encoding="utf-8"))

    kernels = cfg_raw.get("kernels", "all")
    if kernels == "all":
        kernels = list_kernels(root=repo_root)

    models: list[str] = list(cfg_raw.get("models", []))
    frontends: list[dict[str, Any] | str] = list(cfg_raw.get("frontends", ["asm", "llvm_opt"]))
    backends: list[str] = list(cfg_raw.get("backends", ["native_x86", "riscv_normal", "riscv_combo_alien"]))
    seeds: list[int] = [int(s) for s in cfg_raw.get("seeds", [42, 43, 44])]
    max_steps = int(cfg_raw.get("max_steps", 15))
    temperature = float(cfg_raw.get("temperature", 0.2))
    warmup = int(cfg_raw.get("warmup", 5))
    trials = int(cfg_raw.get("trials", 31))
    out_dir = Path(cfg_raw.get("output_dir", str(repo_root / "runs" / cfg_raw.get("name", "sweep"))))
    if not out_dir.is_absolute():
        out_dir = repo_root / out_dir

    tmpl_raw = cfg_raw.get("prompt_template")
    prompt_tmpl: Path | None = None
    if tmpl_raw:
        p = Path(str(tmpl_raw))
        prompt_tmpl = p if p.is_absolute() else (repo_root / p)

    plan: list[RunConfig] = []
    for model in models:
        safe_model = model.replace(":", "_").replace("/", "_")
        for kernel in kernels:
            for fe_item in frontends:
                if isinstance(fe_item, dict):
                    fe_name = str(fe_item["name"])
                    llvm_mode = str(fe_item.get("llvm_mode", "interactive"))
                else:
                    fe_name = str(fe_item)
                    llvm_mode = "interactive"
                fe_tag = f"{fe_name}_{llvm_mode}" if fe_name == "llvm_opt" and llvm_mode != "interactive" else fe_name
                for backend in backends:
                    for seed in seeds:
                        run_id = f"{safe_model}__{kernel}__{fe_tag}__{backend}__s{seed}"
                        plan.append(
                            RunConfig(
                                kernel=kernel,
                                frontend=fe_name,
                                backend=backend,
                                model=model,
                                max_steps=max_steps,
                                seed=seed,
                                llvm_mode=llvm_mode,
                                temperature=temperature,
                                warmup=warmup,
                                trials=trials,
                                output_dir=out_dir,
                                run_id=run_id,
                                prompt_template=prompt_tmpl,
                            )
                        )
    return cfg_raw, plan


def execute_sweep(
    config_path: Path | str,
    dry_run: bool = False,
    skip_existing: bool = True,
    verify_heldout: bool = True,
    client_override: BaseLLMClient | None = None,
    agy_bin_override: str | None = None,
    root: Path | None = None,
) -> dict[str, Any]:
    """Execute (or dry-run) all runs in a YAML experiment matrix config."""
    repo_root = root or find_repo_root()
    cfg_raw, plan = expand_sweep_plan(config_path, root=repo_root)
    agy_cfg = cfg_raw.get("agy") or {}

    if dry_run:
        return {
            "name": cfg_raw.get("name", "sweep"),
            "dry_run": True,
            "prompt_template": str(plan[0].prompt_template) if plan and plan[0].prompt_template else None,
            "agy": agy_cfg or None,
            "total_runs": len(plan),
            "runs": [
                {
                    "run_id": r.run_id,
                    "model": r.model,
                    "kernel": r.kernel,
                    "frontend": r.frontend,
                    "llvm_mode": r.llvm_mode if r.frontend == "llvm_opt" else None,
                    "backend": r.backend,
                    "seed": r.seed,
                }
                for r in plan
            ],
        }

    clients: dict[str, BaseLLMClient] = {}
    summaries: list[dict[str, Any]] = []
    for rcfg in plan:
        assert rcfg.output_dir is not None and rcfg.run_id is not None
        summary_file = rcfg.output_dir / rcfg.run_id / "summary.json"
        if skip_existing and summary_file.is_file():
            summaries.append(json.loads(summary_file.read_text(encoding="utf-8")))
            continue

        client = client_override
        if client is None:
            if rcfg.model not in clients:
                clients[rcfg.model] = create_llm_client(
                    rcfg.model,
                    root=repo_root,
                    agy_sandbox=bool(agy_cfg.get("sandbox", True)),
                    agy_timeout=str(agy_cfg.get("timeout", "5m")),
                    agy_mode=agy_cfg.get("mode"),
                    agy_bin=agy_bin_override or agy_cfg.get("bin"),
                )
            client = clients[rcfg.model]

        summary = run_optimization_trajectory(rcfg, client=client, root=repo_root)
        if verify_heldout and summary.get("best_so_path"):
            hv = run_heldout_verification(
                so_path=summary["best_so_path"],
                kernel=rcfg.kernel,
                backend_name=rcfg.backend,
                root=repo_root,
            )
            summary["heldout"] = dataclasses.asdict(hv)
            if not hv.ok:
                # Apply penalty floor if Tier 3 held-out verification or cliff check fails
                meta = json.loads((Path(summary["run_dir"]) / "metadata.json").read_text(encoding="utf-8"))
                floor = float(meta["baselines"]["penalty_floor_speedup"])
                summary["tier3_passed"] = False
                summary["effective_speedup"] = round(floor, 4)
            else:
                summary["tier3_passed"] = True
                summary["effective_speedup"] = summary["best_speedup"]
            summary_file.write_text(json.dumps(summary, indent=2), encoding="utf-8")
        summaries.append(summary)

    return {
        "name": cfg_raw.get("name", "sweep"),
        "dry_run": False,
        "total_runs": len(summaries),
        "summaries": summaries,
    }
