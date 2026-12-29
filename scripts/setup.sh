#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLCHAIN_DIR="${ROOT_DIR}/.toolchain"
BIN_DIR="${TOOLCHAIN_DIR}/bin"
LIB_DIR="${TOOLCHAIN_DIR}/lib"

mkdir -p "${BIN_DIR}" "${LIB_DIR}"

echo "[setup] Building harness binaries into ${BIN_DIR}..."
make -C "${ROOT_DIR}/harness" OUT_DIR="${BIN_DIR}" all

if command -v uv >/dev/null 2>&1; then
    echo "[setup] Syncing Python environment with uv..."
    (cd "${ROOT_DIR}" && uv sync --extra dev)
else
    echo "[setup] WARNING: 'uv' not found on PATH. Install uv or use 'pip install -e .[dev]'."
fi

echo "[setup] Done. Run 'uv run tlc doctor' to verify your desktop environment."
