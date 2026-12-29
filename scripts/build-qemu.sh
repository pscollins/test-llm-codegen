#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLCHAIN_DIR="${ROOT_DIR}/.toolchain"
SRC_DIR="${TOOLCHAIN_DIR}/src"
BIN_DIR="${TOOLCHAIN_DIR}/bin"
INC_DIR="${TOOLCHAIN_DIR}/include"

QEMU_VERSION="9.1.2"
QEMU_SHA256="19fd9d7535a54d6e044e186402aa3b3b1bdfa87c392ec8884855592c8510c96f"
QEMU_TARBALL="${SRC_DIR}/qemu-${QEMU_VERSION}.tar.xz"
QEMU_URL="https://download.qemu.org/qemu-${QEMU_VERSION}.tar.xz"
QEMU_OUT="${BIN_DIR}/qemu-riscv64"
PLUGIN_HDR_OUT="${INC_DIR}/qemu-plugin.h"

FORCE=0
if [[ "${1:-}" == "--force" ]]; then
    FORCE=1
fi

if [[ "${FORCE}" -eq 0 && -x "${QEMU_OUT}" && -f "${PLUGIN_HDR_OUT}" ]]; then
    if "${QEMU_OUT}" --version 2>/dev/null | grep -q "${QEMU_VERSION}" && \
       "${QEMU_OUT}" --help 2>&1 | grep -q -- "-plugin"; then
        echo "[qemu] Repo-local qemu-riscv64 ${QEMU_VERSION} (with TCG plugins) already built."
        exit 0
    fi
fi

mkdir -p "${SRC_DIR}" "${BIN_DIR}" "${INC_DIR}"

if [[ ! -f "${QEMU_TARBALL}" ]]; then
    echo "[qemu] Downloading QEMU ${QEMU_VERSION}..."
    curl -fSL "${QEMU_URL}" -o "${QEMU_TARBALL}"
fi

echo "[qemu] Verifying SHA256..."
echo "${QEMU_SHA256}  ${QEMU_TARBALL}" | sha256sum -c -

UNPACK_DIR="${SRC_DIR}/qemu-${QEMU_VERSION}"
if [[ ! -d "${UNPACK_DIR}" ]]; then
    echo "[qemu] Extracting ${QEMU_TARBALL}..."
    tar -xf "${QEMU_TARBALL}" -C "${SRC_DIR}"
fi

BUILD_DIR="${UNPACK_DIR}/build-riscv64-user"
rm -rf "${BUILD_DIR}"
mkdir -p "${BUILD_DIR}"

echo "[qemu] Configuring riscv64-linux-user with --enable-plugins..."
(
    cd "${BUILD_DIR}"
    "${UNPACK_DIR}/configure" \
        --target-list=riscv64-linux-user \
        --enable-plugins \
        --disable-system \
        --disable-docs \
        --disable-tools \
        --disable-werror \
        --disable-gtk \
        --disable-sdl \
        --disable-vnc \
        --disable-curses \
        --disable-capstone \
        --disable-fdt \
        --disable-guest-agent
)

JOBS="$(nproc 2>/dev/null || echo 4)"
echo "[qemu] Building qemu-riscv64 with ${JOBS} jobs..."
ninja -C "${BUILD_DIR}" -j "${JOBS}" qemu-riscv64

cp "${BUILD_DIR}/qemu-riscv64" "${QEMU_OUT}"
chmod +x "${QEMU_OUT}"
cp "${UNPACK_DIR}/include/qemu/qemu-plugin.h" "${PLUGIN_HDR_OUT}"

echo "[qemu] Verifying plugin support..."
"${QEMU_OUT}" --version
"${QEMU_OUT}" --help | grep -E -- "-plugin" | head -n 3
echo "[qemu] Installed ${QEMU_OUT} and ${PLUGIN_HDR_OUT}."
