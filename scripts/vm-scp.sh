#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/ssh.sh"
qemu_load_config
qemu_ssh_init
[ "$#" -eq 2 ] || qemu_die "usage: vm-scp.sh LOCAL_FILE GUEST_PATH"
exec scp "${SCP_OPTS[@]}" "$1" "$SSH_USER@$SSH_HOST:$2"
