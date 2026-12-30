"""Desktop environment preflight inspector (`tlc doctor`)."""

from __future__ import annotations

import json
import os
import platform
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from typing import Any

from tlc.backends.riscv_sim import sim_bench_so
from tlc.baselines import compile_c_to_so
from tlc.paths import (
    find_clang,
    find_llc,
    find_lld,
    find_llvm_objdump,
    find_llvm_readelf,
    find_opt,
    find_qemu_riscv64,
    find_repo_root,
    find_riscv_gcc,
    find_riscv_sysroot,
    harness_binary,
    list_sim_profiles,
    load_kernel_spec,
    oracle_binary,
    perfsim_plugin,
)


def _cmd_first_line(cmd: list[str]) -> str | None:
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, check=False, timeout=5)
        out = (proc.stdout or proc.stderr).strip()
        return out.splitlines()[0] if out else None
    except (OSError, subprocess.TimeoutExpired):
        return None


def _read_text(path: Path) -> str | None:
    try:
        return path.read_text(encoding="utf-8").strip()
    except OSError:
        return None


def _detect_caches() -> list[dict[str, str]]:
    caches: list[dict[str, str]] = []
    base = Path("/sys/devices/system/cpu/cpu0/cache")
    if not base.is_dir():
        return caches
    for idx in sorted(base.glob("index[0-9]*"), key=lambda p: int(p.name[5:])):
        level = _read_text(idx / "level")
        ctype = _read_text(idx / "type")
        size = _read_text(idx / "size")
        line = _read_text(idx / "coherency_line_size")
        if level and ctype and size:
            caches.append({
                "level": f"L{level}",
                "type": ctype,
                "size": size,
                "line_size": f"{line}B" if line else "unknown",
            })
    return caches


def _detect_cpu_info() -> dict[str, Any]:
    info: dict[str, Any] = {
        "machine": platform.machine(),
        "kernel": platform.release(),
        "model_name": "unknown",
        "logical_cpus": os.cpu_count() or 1,
        "physical_cores": [],
        "recommended_pin_core": 0,
        "caches": _detect_caches(),
        "isa_highlights": [],
    }
    cpuinfo = _read_text(Path("/proc/cpuinfo")) or ""
    m_model = re.search(r"^model name\s*:\s*(.+)$", cpuinfo, re.MULTILINE)
    if m_model:
        info["model_name"] = m_model.group(1).strip()

    m_flags = re.search(r"^flags\s*:\s*(.+)$", cpuinfo, re.MULTILINE)
    if m_flags:
        flags = set(m_flags.group(1).split())
        interesting = [
            "sse4_2", "avx", "avx2", "fma", "bmi2",
            "avx512f", "avx512vl", "avx512bw", "avx512dq", "avx512_vnni",
            "avx512_bf16", "avx512_fp16", "avx_vnni", "rdtscp",
        ]
        info["isa_highlights"] = [f for f in interesting if f in flags]

    seen_cores: set[tuple[str, str]] = set()
    phys_cpus: list[int] = []
    cpu_base = Path("/sys/devices/system/cpu")
    if cpu_base.is_dir():
        for entry in sorted(cpu_base.glob("cpu[0-9]*"), key=lambda p: int(p.name[3:])):
            cpu_id = int(entry.name[3:])
            pkg = _read_text(entry / "topology" / "physical_package_id") or "0"
            core = _read_text(entry / "topology" / "core_id") or str(cpu_id)
            key = (pkg, core)
            if key not in seen_cores:
                seen_cores.add(key)
                phys_cpus.append(cpu_id)
    info["physical_cores"] = phys_cpus
    non_zero = [c for c in phys_cpus if c != 0]
    info["recommended_pin_core"] = non_zero[0] if non_zero else (phys_cpus[0] if phys_cpus else 0)
    return info


def _probe_live_pmu(x86_runner: Path) -> dict[str, Any] | None:
    if not x86_runner.is_file():
        return None
    try:
        proc = subprocess.run(
            [str(x86_runner), "--mode", "probe-pmu"],
            capture_output=True,
            text=True,
            env={},
            timeout=5,
            check=False,
        )
        if proc.returncode == 0 and proc.stdout.strip():
            return json.loads(proc.stdout.strip().splitlines()[-1])
    except (OSError, subprocess.TimeoutExpired, json.JSONDecodeError):
        pass
    return None


def _probe_sim_smoke(repo_root: Path) -> dict[str, Any]:
    plugin = perfsim_plugin(root=repo_root)
    rv_runner = harness_binary("riscv64", root=repo_root)
    qemu = find_qemu_riscv64(root=repo_root)
    if not (plugin.is_file() and rv_runner.is_file() and qemu):
        return {"ok": False, "reason": "simulator_not_built"}
    try:
        spec = load_kernel_spec("gemm", root=repo_root)
        with tempfile.TemporaryDirectory(prefix="tlc_doc_sim_") as tmp:
            so = compile_c_to_so(spec["ref_c_path"], Path(tmp) / "gemm.so", arch="riscv64", opt_flags="-O2")
            res = sim_bench_so(
                so,
                kernel="gemm",
                profile="normal",
                dims={"ni": 8, "nj": 8, "nk": 8},
                root=repo_root,
            )
            return {
                "ok": res.ok and res.roi_entries == 1 and not res.tamper_detected and res.cycles > 0,
                "cycles": res.cycles,
                "instructions": res.instructions,
                "ipc": res.ipc,
                "roi_entries": res.roi_entries,
                "tamper_detected": res.tamper_detected,
                "failure_type": res.failure_type,
            }
    except Exception as exc:
        return {"ok": False, "reason": str(exc)}


def _detect_perf_status(x86_runner: Path) -> dict[str, Any]:
    paranoid_str = _read_text(Path("/proc/sys/kernel/perf_event_paranoid"))
    paranoid = int(paranoid_str) if paranoid_str and paranoid_str.lstrip("-").isdigit() else None
    gov = _read_text(Path("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"))
    amd_boost = _read_text(Path("/sys/devices/system/cpu/cpufreq/boost"))
    intel_no_turbo = _read_text(Path("/sys/devices/system/cpu/intel_pstate/no_turbo"))
    pmu_probe = _probe_live_pmu(x86_runner)

    pmu_ready = bool(pmu_probe and pmu_probe.get("has_pmu") and not pmu_probe.get("multiplexed"))

    advice: list[str] = []
    if pmu_probe is not None and not pmu_probe.get("has_pmu"):
        advice.append(
            f"perf_event_open denied (perf_event_paranoid={paranoid}); "
            "run 'sudo sysctl -w kernel.perf_event_paranoid=1' on your desktop "
            "(fallback rdtscp timer still works)."
        )
    elif pmu_probe is not None and pmu_probe.get("multiplexed"):
        advice.append(
            "4-counter PMU group experienced kernel multiplexing (time_enabled != time_running); "
            "check competing perf users or BIOS NMI watchdog."
        )
    if gov and gov != "performance":
        advice.append(
            f"CPU governor is '{gov}'; consider setting 'performance' for lower desktop timing variance."
        )
    return {
        "perf_event_paranoid": paranoid,
        "pmu_probe": pmu_probe,
        "pmu_non_multiplexed_ready": pmu_ready,
        "cpu_governor": gov,
        "amd_boost": amd_boost,
        "intel_no_turbo": intel_no_turbo,
        "advice": advice,
    }


def collect_doctor_report(root: Path | None = None) -> dict[str, Any]:
    repo_root = root or find_repo_root()
    clang = find_clang()
    opt = find_opt()
    llc = find_llc()
    lld = find_lld()
    rv_gcc = find_riscv_gcc()
    qemu = find_qemu_riscv64(root=repo_root)
    sysroot = find_riscv_sysroot()
    readelf = find_llvm_readelf()
    objdump = find_llvm_objdump()
    agy_bin = shutil.which("agy")

    qemu_plugins = False
    if qemu:
        help_out = subprocess.run([qemu, "--help"], capture_output=True, text=True, check=False)
        qemu_plugins = ("-plugin" in help_out.stdout) or ("-plugin" in help_out.stderr)

    x86_runner = harness_binary("x86_64", root=repo_root)
    rv_runner = harness_binary("riscv64", root=repo_root)
    oracle = oracle_binary(root=repo_root)
    plugin = perfsim_plugin(root=repo_root)
    sim_smoke = _probe_sim_smoke(repo_root) if qemu_plugins and plugin.is_file() else {"ok": False, "reason": "not_ready"}

    return {
        "repo_root": str(repo_root),
        "cpu": _detect_cpu_info(),
        "perf": _detect_perf_status(x86_runner),
        "tools": {
            "clang": {"path": clang, "version": _cmd_first_line([clang, "--version"]) if clang else None},
            "opt": {"path": opt, "version": _cmd_first_line([opt, "--version"]) if opt else None},
            "llc": {"path": llc, "version": _cmd_first_line([llc, "--version"]) if llc else None},
            "ld_lld": {"path": lld, "version": _cmd_first_line([lld, "--version"]) if lld else None},
            "llvm_readelf": {"path": readelf},
            "llvm_objdump": {"path": objdump},
            "riscv64_gcc": {"path": rv_gcc, "version": _cmd_first_line([rv_gcc, "--version"]) if rv_gcc else None},
            "riscv64_sysroot": sysroot,
            "agy": {"path": agy_bin, "version": _cmd_first_line([agy_bin, "--version"]) if agy_bin else None},
            "qemu_riscv64": {
                "path": qemu,
                "version": _cmd_first_line([qemu, "--version"]) if qemu else None,
                "tcg_plugins_enabled": qemu_plugins,
            },
        },
        "harness": {
            "kernel_runner_x86_64": {"path": str(x86_runner), "exists": x86_runner.is_file()},
            "kernel_runner_riscv64": {"path": str(rv_runner), "exists": rv_runner.is_file()},
            "ref_oracle_x86_64": {"path": str(oracle), "exists": oracle.is_file()},
        },
        "simulator": {
            "libperfsim": {"path": str(plugin), "exists": plugin.is_file()},
            "profiles": list_sim_profiles(root=repo_root),
            "smoke_test": sim_smoke,
        },
    }


def format_doctor_report(report: dict[str, Any]) -> str:
    cpu = report["cpu"]
    perf = report["perf"]
    tools = report["tools"]
    harness = report["harness"]
    sim = report["simulator"]

    cache_str = ", ".join(f"{c['level']} {c['type']}={c['size']}" for c in cpu.get("caches", [])) or "unknown"
    pmu = perf.get("pmu_probe") or {}
    pmu_summary = (
        f"open={pmu.get('has_pmu')}, members={pmu.get('num_members')}/4, multiplexed={pmu.get('multiplexed')}"
        if pmu else "not probed"
    )

    lines = [
        "=== test-llm-codegen (tlc doctor) ===",
        f"Repo root          : {report['repo_root']}",
        f"Host CPU           : {cpu['model_name']} ({cpu['machine']}, kernel {cpu['kernel']})",
        f"Physical cores     : {len(cpu['physical_cores'])} (recommended pin core: {cpu['recommended_pin_core']})",
        f"Cache hierarchy    : {cache_str}",
        f"ISA highlights     : {', '.join(cpu['isa_highlights']) or 'none detected'}",
        f"perf_event_paranoid: {perf['perf_event_paranoid']} | 4-PMC probe: {pmu_summary}",
        f"CPU governor       : {perf['cpu_governor'] or 'n/a'}",
        "",
        "Toolchain:",
    ]
    for name in ("clang", "opt", "llc", "ld_lld", "llvm_readelf", "llvm_objdump", "riscv64_gcc"):
        entry = tools[name]
        status = "OK" if entry.get("path") else "MISSING"
        ver = f" ({entry['version']})" if entry.get("version") else ""
        lines.append(f"  [{status:7s}] {name:13s}: {entry.get('path') or '-'}{ver}")

    q = tools["qemu_riscv64"]
    q_status = "OK" if q.get("path") else "MISSING"
    lines.append(
        f"  [{q_status:7s}] {'qemu_riscv64':13s}: {q.get('path') or '-'} "
        f"(TCG plugins: {q.get('tcg_plugins_enabled')})"
    )
    lines.append(f"  [{'OK' if tools['riscv64_sysroot'] else 'MISSING':7s}] {'rv64_sysroot':13s}: {tools['riscv64_sysroot'] or '-'}")
    agy_entry = tools.get("agy") or {}
    agy_status = "OK" if agy_entry.get("path") else "OPT"
    agy_ver = f" ({agy_entry['version']})" if agy_entry.get("version") else ""
    agy_detail = f"{agy_entry['path']}{agy_ver}" if agy_entry.get("path") else "- (optional; install for agy:<model>)"
    lines.append(f"  [{agy_status:7s}] {'agy':13s}: {agy_detail}")

    lines.append("")
    lines.append("Harness & Simulator:")
    for name, entry in harness.items():
        st = "OK" if entry["exists"] else "MISSING"
        lines.append(f"  [{st:7s}] {name:22s}: {entry['path']}")
    lp = sim["libperfsim"]
    lines.append(f"  [{'OK' if lp['exists'] else 'MISSING':7s}] {'libperfsim.so':22s}: {lp['path']}")
    lines.append(f"  [{'OK' if sim['profiles'] else 'MISSING':7s}] {'sim profiles':22s}: {', '.join(sim['profiles']) or '-'}")
    sm = sim["smoke_test"]
    if sm.get("ok"):
        lines.append(
            f"  [OK     ] {'sim PC-ROI smoke':22s}: cycles={sm['cycles']:,}, "
            f"insts={sm['instructions']:,}, ipc={sm['ipc']:.2f}, roi_entries={sm['roi_entries']}"
        )
    else:
        lines.append(f"  [FAIL   ] {'sim PC-ROI smoke':22s}: {sm}")

    if perf["advice"]:
        lines.append("")
        lines.append("Desktop Performance Notes:")
        for note in perf["advice"]:
            lines.append(f"  - {note}")

    return "\n".join(lines)
