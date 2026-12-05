#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/platform.sh"
qemu_load_config
qemu_need_file "$KERNEL_BUILD_DIR/vmlinux"

# Load safe-path rules before opening vmlinux. A positional vmlinux argument
# would trigger auto-loading before any -ex command is evaluated.
args=(-q -nx)
if [ -f "$KERNEL_BUILD_DIR/vmlinux-gdb.py" ]; then
	args+=(-ex "add-auto-load-safe-path $KERNEL_SOURCE_DIR/scripts/gdb/vmlinux-gdb.py")
fi
args+=(-ex "file $KERNEL_BUILD_DIR/vmlinux")
args+=(-ex "target remote 127.0.0.1:$CONFIG_QEMU_VM_GDB_PORT")
printf 'Use lx-symbols after module loading when kernel GDB scripts are available.\n'
exec gdb "${args[@]}"
