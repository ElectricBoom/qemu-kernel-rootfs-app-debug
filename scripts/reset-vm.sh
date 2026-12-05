#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
qemu_load_config

if [ -f "$VM_WORK_DIR/qemu.pid" ]; then
	pid="$(cat "$VM_WORK_DIR/qemu.pid")"
	kill -0 "$pid" 2>/dev/null && qemu_die "stop the VM before reset"
fi
path="$(qemu_safe_output_path "$OUTPUT_DIR" "$OVERLAY_IMAGE")"
rm -f -- "$path"
rm -f -- "$VM_WORK_DIR/qemu.pid" "$VM_WORK_DIR/qmp.sock" "$VM_WORK_DIR/monitor.sock"
qemu_log "VM overlay reset; the next run creates a fresh disk"
