#!/usr/bin/env bash
# Copyright (c) 2026 The HPM Zephyr Module Contributors
# Copyright (c) 2026 Cody Gu <gujiaqi@iscas.ac.cn>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

# Find the GDB shipped with the Zephyr SDK installed in the official image.
# Fall back to the system multiarch GDB only if the SDK executable is absent.
if [[ -n "${ZEPHYR_SDK_INSTALL_DIR:-}" ]]; then
    candidate="${ZEPHYR_SDK_INSTALL_DIR}/riscv64-zephyr-elf/bin/riscv64-zephyr-elf-gdb"
    if [[ -x "${candidate}" ]]; then
        exec "${candidate}" "$@"
    fi
fi

candidate="$(find /opt/toolchains -type f \
    -path "*/riscv64-zephyr-elf/bin/riscv64-zephyr-elf-gdb" \
    -print -quit 2>/dev/null || true)"
if [[ -n "${candidate}" ]]; then
    exec "${candidate}" "$@"
fi

if command -v gdb-multiarch >/dev/null 2>&1; then
    exec gdb-multiarch "$@"
fi

echo "No RISC-V GDB found. Rebuild the image or install gdb-multiarch." >&2
exit 1
