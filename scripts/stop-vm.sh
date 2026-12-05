#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
qemu_load_config

pid_file="$VM_WORK_DIR/qemu.pid"
[ -f "$pid_file" ] || exit 0
pid="$(cat "$pid_file")"
if ! kill -0 "$pid" 2>/dev/null; then
	rm -f -- "$pid_file"
	exit 0
fi

qmp="$VM_WORK_DIR/qmp.sock"
if [ "${1:-}" = --force ]; then
	python3 "$SCRIPT_DIR/qmp.py" "$qmp" quit
else
	python3 "$SCRIPT_DIR/qmp.py" "$qmp" system_powerdown
fi
for _ in $(seq 1 30); do
	kill -0 "$pid" 2>/dev/null || break
	sleep 1
done
if kill -0 "$pid" 2>/dev/null; then
	qemu_die "VM is still running; use 'make stop' with FORCE=1 or stop-vm.sh --force"
fi
rm -f -- "$pid_file" "$qmp" "$VM_WORK_DIR/monitor.sock"
