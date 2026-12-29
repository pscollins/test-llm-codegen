"""Desktop environment preflight inspector (`tlc doctor`)."""

from __future__ import annotations

import os
import platform
import re
import shutil
import subprocess
from pathlib import Path
from typing import Any

from tlc.paths import (
    find_clang,
    find_llc,
    find_opt,
    find_qemu_riscv64,
    find_repo_root,
    find_riscv_gcc,
    find_riscv_sysroot,
    harness_binary,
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


def _detect_cpu_info() -> dict[str, Any]:
    info: dict[str, Any] = {
        "machine": platform.machine(),
        "kernel": platform.release(),
        "model_name": "unknown",
        "logical_cpus": os.cpu_count() or 1,
        "physical_cores": [],
        "recommended_pin_core": 0,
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

    # Discover one representative logical CPU per physical core (avoiding SMT siblings)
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


def _detect_perf_status() -> dict[str, Any]:
    paranoid_str = _read_text(Path("/proc/sys/kernel/perf_event_paranoid"))
    paranoid = int(paranoid_str) if paranoid_str and paranoid_str.lstrip("-").isdigit() else None
    gov = _read_text(Path("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"))
    amd_boost = _read_text(Path("/sys/devices/system/cpu/cpufreq/boost"))
    intel_no_turbo = _read_text(Path("/sys/devices/system/cpu/intel_pstate/no_turbo"))

    advice: list[str] = []
    if paranoid is not None and paranoid > 1:
        advice.append(
            f"perf_event_paranoid={paranoid} restricts hardware PMU counters; "
            "run 'sudo sysctl -w kernel.perf_event_paranoid=1' on your desktop "
            "(fallback rdtscp timer still works)."
        )
    if gov and gov != "performance":
        advice.append(
            f"CPU governor is '{gov}'; consider setting 'performance' for lower desktop timing variance."
        )
    return {
        "perf_event_paranoid": paranoid,
        "pmu_likely_available": (paranoid is not None and paranoid <= 1),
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
    rv_gcc = find_riscv_gcc()
    qemu = find_qemu_riscv64(root=repo_root)
    sysroot = find_riscv_sysroot()
    readelf = shutil.which("readelf")

    qemu_plugins = False
    if qemu:
        help_out = subprocess.run([qemu, "--help"], capture_output=True, text=True, check=False)
        qemu_plugins = ("-plugin" in help_out.stdout) or ("-plugin" in help_out.stderr)

    x86_runner = harness_binary("x86_64", root=repo_root)
    rv_runner = harness_binary("riscv64", root=repo_root)

    return {
        "repo_root": str(repo_root),
        "cpu": _detect_cpu_info(),
        "perf": _detect_perf_status(),
        "tools": {
            "clang": {"path": clang, "version": _cmd_first_line([clang, "--version"]) if clang else None},
            "opt": {"path": opt, "version": _cmd_first_line([opt, "--version"]) if opt else None},
            "llc": {"path": llc, "version": _cmd_first_line([llc, "--version"]) if llc else None},
            "riscv64_gcc": {"path": rv_gcc, "version": _cmd_first_line([rv_gcc, "--version"]) if rv_gcc else None},
            "riscv64_sysroot": sysroot,
            "readelf": {"path": readelf},
            "qemu_riscv64": {
                "path": qemu,
                "version": _cmd_first_line([qemu, "--version"]) if qemu else None,
                "tcg_plugins_enabled": qemu_plugins,
            },
        },
        "harness": {
            "kernel_runner_x86_64": {"path": str(x86_runner), "exists": x86_runner.is_file()},
            "kernel_runner_riscv64": {"path": str(rv_runner), "exists": rv_runner.is_file()},
        },
    }


def format_doctor_report(report: dict[str, Any]) -> str:
    cpu = report["cpu"]
    perf = report["perf"]
    tools = report["tools"]
    harness = report["harness"]

    lines = [
        "=== test-llm-codegen (tlc doctor) ===",
        f"Repo root          : {report['repo_root']}",
        f"Host CPU           : {cpu['model_name']} ({cpu['machine']}, kernel {cpu['kernel']})",
        f"Physical cores     : {len(cpu['physical_cores'])} (recommended pin core: {cpu['recommended_pin_core']})",
        f"ISA highlights     : {', '.join(cpu['isa_highlights']) or 'none detected'}",
        f"perf_event_paranoid: {perf['perf_event_paranoid']} (PMU ready: {perf['pmu_likely_available']})",
        f"CPU governor       : {perf['cpu_governor'] or 'n/a'}",
        "",
        "Toolchain:",
    ]
    for name in ("clang", "opt", "llc", "riscv64_gcc", "readelf"):
        entry = tools[name]
        status = "OK" if entry.get("path") else "MISSING"
        ver = f" ({entry['version']})" if entry.get("version") else ""
        lines.append(f"  [{status:7s}] {name:12s}: {entry.get('path') or '-'}{ver}")

    q = tools["qemu_riscv64"]
    q_status = "OK" if q.get("path") else "MISSING"
    lines.append(
        f"  [{q_status:7s}] {'qemu_riscv64':12s}: {q.get('path') or '-'} "
        f"(TCG plugins: {q.get('tcg_plugins_enabled')})"
    )
    lines.append(f"  [{'OK' if tools['riscv64_sysroot'] else 'MISSING':7s}] {'rv64_sysroot':12s}: {tools['riscv64_sysroot'] or '-'}")

    lines.append("")
    lines.append("Harness Binaries:")
    for name, entry in harness.items():
        st = "OK" if entry["exists"] else "MISSING"
        lines.append(f"  [{st:7s}] {name}: {entry['path']}")

    if perf["advice"]:
        lines.append("")
        lines.append("Desktop Performance Notes:")
        for note in perf["advice"]:
            lines.append(f"  - {note}")

    if not q.get("tcg_plugins_enabled"):
        lines.append("")
        lines.append("Simulator Note (Phase 2):")
        lines.append(
            "  - System qemu-riscv64 lacks TCG plugin support; Phase 2's setup will build a "
            "repo-local qemu-riscv64 --enable-plugins into .toolchain/bin/."
        )

    return "\n".join(lines)
