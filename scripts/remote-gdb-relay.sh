#!/usr/bin/env bash
# Copyright (c) 2026 The HPM Zephyr Module Contributors
# Copyright (c) 2026 Cody Gu <gujiaqi@iscas.ac.cn>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

# Relay a local TCP port to a GDB server reachable from this container.
#
# Usage:
#   remote-gdb-relay [bind-address] [listen-port] [target-host] [target-port]
#
# Defaults:
#   bind 127.0.0.1:3334 -> target 127.0.0.1:3333
BIND="${1:-${GDB_RELAY_BIND:-127.0.0.1}}"
LISTEN_PORT="${2:-${GDB_RELAY_PORT:-3334}}"
TARGET_HOST="${3:-${GDB_SERVER_HOST:-127.0.0.1}}"
TARGET_PORT="${4:-${GDB_SERVER_PORT:-3333}}"

if ! command -v socat >/dev/null 2>&1; then
    echo "socat is not installed" >&2
    exit 1
fi

echo "Relaying ${BIND}:${LISTEN_PORT} -> ${TARGET_HOST}:${TARGET_PORT}"
exec socat -d -d \
    "TCP-LISTEN:${LISTEN_PORT},bind=${BIND},reuseaddr,fork" \
    "TCP:${TARGET_HOST}:${TARGET_PORT}"
