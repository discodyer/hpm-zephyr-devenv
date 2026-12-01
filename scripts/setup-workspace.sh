#!/usr/bin/env bash
# Copyright (c) 2026 The HPM Zephyr Module Contributors
# Copyright (c) 2026 Cody Gu <gujiaqi@iscas.ac.cn>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

usage() {
    cat <<'EOF'
Usage: setup-workspace.sh [workspace-root]

Initialize or update the west workspace described by hpm-zephyr-manifest.

Environment variables:
  WORKSPACE_ROOT  Directory containing the generated west workspace.
  ZEPHYR_WORKSPACE
                  Explicit west workspace path.
  MANIFEST_URL    Manifest Git URL (default: public HTTPS repository).
  MANIFEST_REV    Manifest revision (default: main).
  WEST_UPDATE     Set to 0 to skip west update (default: 1).
  OPENOCD_SETUP   Set to 0 to skip OpenOCD setup (default: 1).

The script is safe to rerun. Existing workspace files are not overwritten.
EOF
}

log() {
    printf '[setup-workspace] %s\n' "$*"
}

die() {
    printf '[setup-workspace] error: %s\n' "$*" >&2
    exit 1
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi

ROOT="${1:-${WORKSPACE_ROOT:-/workdir}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "${SCRIPT_DIR}")"
ZEPHYR_WORKSPACE="${ZEPHYR_WORKSPACE:-${ROOT}/zephyr-workspace}"
MANIFEST_URL="${MANIFEST_URL:-https://github.com/discodyer/hpm-zephyr-manifest.git}"
MANIFEST_REV="${MANIFEST_REV:-main}"
WEST_UPDATE="${WEST_UPDATE:-1}"
OPENOCD_SETUP="${OPENOCD_SETUP:-1}"
WORKSPACE_TEMPLATE="${WORKSPACE_TEMPLATE:-${REPO_ROOT}/workspace-template}"

command -v git >/dev/null 2>&1 || die "git is required"
command -v west >/dev/null 2>&1 || die "west is required"

mkdir -p "${ZEPHYR_WORKSPACE}"

if [[ ! -d "${ZEPHYR_WORKSPACE}/.west" ]]; then
    shopt -s nullglob dotglob
    existing=("${ZEPHYR_WORKSPACE}"/*)
    shopt -u nullglob dotglob
    if ((${#existing[@]})); then
        die "${ZEPHYR_WORKSPACE} is not empty and is not a west workspace"
    fi

    log "Initializing west workspace from ${MANIFEST_URL} (${MANIFEST_REV})"
    (
        cd "${ROOT}"
        west init -m "${MANIFEST_URL}" --mr "${MANIFEST_REV}" \
            "${ZEPHYR_WORKSPACE}"
    )
else
    log "Using existing west workspace at ${ZEPHYR_WORKSPACE}"
fi

cd "${ZEPHYR_WORKSPACE}"

if [[ "$(west topdir)" != "$(realpath "${ZEPHYR_WORKSPACE}")" ]]; then
    die "unexpected west topdir: $(west topdir)"
fi

if [[ "${WEST_UPDATE}" == "1" ]]; then
    log "Fetching projects; the first update can take a long time"
    west update
    west zephyr-export
else
    log "Skipping west update"
fi

if [[ "${OPENOCD_SETUP}" == "1" ]]; then
    log "Building or validating the pinned HPM OpenOCD backport"
    west openocd-setup
else
    log "Skipping OpenOCD setup"
fi

if [[ -d "${WORKSPACE_TEMPLATE}" ]]; then
    while IFS= read -r -d '' source; do
        relative="${source#"${WORKSPACE_TEMPLATE}/"}"
        destination="${ZEPHYR_WORKSPACE}/${relative}"
        if [[ -e "${destination}" || -L "${destination}" ]]; then
            log "Keeping existing ${relative}"
            continue
        fi
        mkdir -p "$(dirname "${destination}")"
        cp -a "${source}" "${destination}"
    done < <(find "${WORKSPACE_TEMPLATE}" -type f -print0)
fi

log "Workspace is ready"
if [[ -d "${ZEPHYR_WORKSPACE}/zephyr/.git" ]]; then
    west list -f '{name}: {revision} ({path})' \
        manifest zephyr hal_hpmicro hpm-zephyr openocd-zephyr
else
    log "Project revisions are available after a successful west update"
fi

printf '\n'
printf 'Workspace: %s\n' "${ZEPHYR_WORKSPACE}"
printf 'Manifest:  %s\n' \
    "${ZEPHYR_WORKSPACE}/$(west config manifest.path)/west.yml"
printf 'OpenOCD:   %s\n' "${ZEPHYR_WORKSPACE}/.tools/openocd-hpm/bin/openocd"
