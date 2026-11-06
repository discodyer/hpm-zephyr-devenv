#!/usr/bin/env bash
# Copyright (c) 2026 The HPM Zephyr Module Contributors
# Copyright (c) 2026 Cody Gu <gujiaqi@iscas.ac.cn>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

# Probe a GDB Remote Serial Protocol endpoint. This validates TCP reachability,
# not the RSP handshake itself.
HOST="${1:-${GDB_SERVER_HOST:-127.0.0.1}}"
PORT="${2:-${GDB_SERVER_PORT:-3333}}"

echo "Checking ${HOST}:${PORT} ..."
if command -v nc >/dev/null 2>&1; then
    nc -vz -w 3 "${HOST}" "${PORT}"
elif command -v socat >/dev/null 2>&1; then
    timeout 5 socat -u /dev/null "TCP:${HOST}:${PORT}"
else
    timeout 5 bash -c "exec 3<>/dev/tcp/${HOST}/${PORT}" 2>/dev/null
fi

echo "TCP endpoint is reachable."
echo "GDB RSP is binary; no text banner is expected."
echo "Next: zephyr-gdb -ex \"target remote ${HOST}:${PORT}\" ./zephyr.elf"
