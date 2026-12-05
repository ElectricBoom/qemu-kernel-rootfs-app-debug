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
if [ "$#" -eq 0 ]; then
	exec ssh "${SSH_OPTS[@]}" "$SSH_USER@$SSH_HOST"
fi
printf -v remote_command '%q ' "$@"
exec ssh "${SSH_OPTS[@]}" "$SSH_USER@$SSH_HOST" "$remote_command"
