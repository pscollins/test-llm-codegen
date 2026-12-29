#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLCHAIN_DIR="${ROOT_DIR}/.toolchain"
BIN_DIR="${TOOLCHAIN_DIR}/bin"
LIB_DIR="${TOOLCHAIN_DIR}/lib"
INC_DIR="${TOOLCHAIN_DIR}/include"

SKIP_SIM=0
for arg in "$@"; do
    case "${arg}" in
        --skip-sim) SKIP_SIM=1 ;;
    esac
done

mkdir -p "${BIN_DIR}" "${LIB_DIR}" "${INC_DIR}"

echo "[setup] Building harness & oracle binaries into ${BIN_DIR}..."
make -C "${ROOT_DIR}/harness" OUT_DIR="${BIN_DIR}" all

if [[ "${SKIP_SIM}" -eq 0 ]]; then
    echo "[setup] Building SHA256-pinned repo-local qemu-riscv64 (with TCG plugins)..."
    "${ROOT_DIR}/scripts/build-qemu.sh"
    echo "[setup] Building libperfsim.so into ${LIB_DIR}..."
    make -C "${ROOT_DIR}/sim" OUT_LIB="${LIB_DIR}/libperfsim.so" QEMU_INC="${INC_DIR}" all
else
    echo "[setup] Skipping QEMU + libperfsim.so build (--skip-sim)."
fi

if command -v uv >/dev/null 2>&1; then
    echo "[setup] Syncing Python environment with uv..."
    (cd "${ROOT_DIR}" && uv sync --extra dev)
else
    echo "[setup] WARNING: 'uv' not found on PATH. Install uv or use 'pip install -e .[dev]'."
fi

echo "[setup] Done. Run 'uv run tlc doctor' to verify your desktop environment."
