#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/platform.sh"
. "$SCRIPT_DIR/lib/shares.sh"
qemu_load_config
qemu_validate_config

image="$(qemu_kernel_image)"
qemu_need_file "$image"
qemu_need_file "$KERNEL_BUILD_DIR/vmlinux"
qemu_need_file "$BASE_IMAGE"
qemu_need_cmd "$(qemu_system_binary)"
qemu_need_cmd qemu-img
mkdir -p -- "$VM_WORK_DIR"

if [ -f "$VM_WORK_DIR/qemu.pid" ]; then
	pid="$(cat "$VM_WORK_DIR/qemu.pid")"
	if kill -0 "$pid" 2>/dev/null; then
		qemu_log "VM already running with PID $pid"
		exit 0
	fi
	rm -f -- "$VM_WORK_DIR/qemu.pid"
fi
rm -f -- "$VM_WORK_DIR/qmp.sock" "$VM_WORK_DIR/monitor.sock"

if [ ! -f "$OVERLAY_IMAGE" ]; then
	qemu_log "creating VM overlay: $OVERLAY_IMAGE"
	qemu-img create -f qcow2 -b "$BASE_IMAGE" -F qcow2 "$OVERLAY_IMAGE.tmp"
	mv -- "$OVERLAY_IMAGE.tmp" "$OVERLAY_IMAGE"
fi

accel="$(qemu_acceleration)"
machine="$(qemu_machine)"
console=ttyS0
[ "$TARGET_ARCH" != arm64 ] || console=ttyAMA0

# shellcheck disable=SC2054  # Commas are QEMU option values, not array separators.
args=(-machine "$machine,accel=$accel" -m "$CONFIG_QEMU_VM_MEMORY_MB"
	-smp "$CONFIG_QEMU_VM_SMP" -kernel "$image"
	-append "root=/dev/vda1 rw console=$console nokaslr panic=-1"
	-drive "file=$OVERLAY_IMAGE,if=virtio,format=qcow2"
	-netdev "user,id=net0,hostfwd=tcp:127.0.0.1:$CONFIG_QEMU_VM_SSH_PORT-:22"
	-device virtio-net-pci,netdev=net0
	-gdb "tcp:127.0.0.1:$CONFIG_QEMU_VM_GDB_PORT"
	-qmp "unix:$VM_WORK_DIR/qmp.sock,server=on,wait=off"
	-monitor "unix:$VM_WORK_DIR/monitor.sock,server=on,wait=off"
	-pidfile "$VM_WORK_DIR/qemu.pid" -no-reboot)
if [ "$accel" = kvm ]; then args+=(-cpu host); else args+=(-cpu max); fi
[ "${CONFIG_QEMU_VM_WAIT_GDB:-n}" != y ] || args+=(-S)

qemu_load_shares "$CONFIG_QEMU_VM_SHARES_FILE"
for ((index=0; index<${#SHARE_HOSTS[@]}; index++)); do
	option="local,path=${SHARE_HOSTS[$index]},mount_tag=${SHARE_TAGS[$index]},security_model=mapped-xattr,multidevs=remap"
	[ "${SHARE_MODES[$index]}" != ro ] || option="$option,readonly=on"
	args+=(-virtfs "$option")
done

if [ "${FOREGROUND:-0}" = 1 ]; then
	qemu_log "starting VM in foreground; guest hooks require background mode"
	exec "$(qemu_system_binary)" "${args[@]}" -nographic
fi

if [ -f "$VM_WORK_DIR/serial.log" ]; then
	mv -f -- "$VM_WORK_DIR/serial.log" "$VM_WORK_DIR/serial.log.previous"
fi
args+=(-display none -serial "file:$VM_WORK_DIR/serial.log" -daemonize)
"$(qemu_system_binary)" "${args[@]}"
pid="$(cat "$VM_WORK_DIR/qemu.pid")"
kill -0 "$pid" 2>/dev/null || qemu_die "QEMU exited during startup"
qemu_log "VM running: PID $pid, SSH $CONFIG_QEMU_VM_SSH_PORT, GDB $CONFIG_QEMU_VM_GDB_PORT"
qemu_log "serial log: $VM_WORK_DIR/serial.log"

if [ "${CONFIG_QEMU_VM_WAIT_GDB:-n}" = y ]; then
	qemu_log "CPUs are paused; run 'make gdb' to continue"
	exit 0
fi
if [ -n "$CONFIG_QEMU_VM_SHARES_FILE" ] || [ -n "$CONFIG_QEMU_VM_GUEST_HOOKS_FILE" ]; then
	"$SCRIPT_DIR/guest-setup.sh"
fi
