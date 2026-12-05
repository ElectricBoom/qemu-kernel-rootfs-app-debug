#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
if [ "$EUID" -ne 0 ]; then exec sudo "$0" "$@"; fi

export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
qemu_load_config
qemu_validate_config

mode="${1:-all}"
if [ -f "$VM_WORK_DIR/qemu.pid" ]; then
	pid="$(cat "$VM_WORK_DIR/qemu.pid")"
	kill -0 "$pid" 2>/dev/null && qemu_die "stop the VM before cleaning"
fi

safe_remove() {
	local path
	path="$(qemu_safe_output_path "$OUTPUT_DIR" "$1")"
	[ ! -e "$path" ] || rm -rf -- "$path"
}

case "$mode" in
	kernel) safe_remove "$KERNEL_WORK_DIR" ;;
	rootfs)
		for relative in proc sys dev/pts dev; do
			if mountpoint -q "$ROOTFS_DIR/$relative"; then
				qemu_die "active chroot mount: $ROOTFS_DIR/$relative"
			fi
		done
		safe_remove "$ROOTFS_WORK_DIR"
		safe_remove "$IMAGE_WORK_DIR"
		;;
	all)
		for relative in proc sys dev/pts dev; do
			if mountpoint -q "$ROOTFS_DIR/$relative"; then
				qemu_die "active chroot mount: $ROOTFS_DIR/$relative"
			fi
		done
		for directory in kernel rootfs images vm logs manifests; do
			safe_remove "$OUTPUT_DIR/$directory"
		done
		;;
	distclean)
		for relative in proc sys dev/pts dev; do
			if mountpoint -q "$ROOTFS_DIR/$relative"; then
				qemu_die "active chroot mount: $ROOTFS_DIR/$relative"
			fi
		done
		safe_remove "$OUTPUT_DIR"
		rm -f -- "$ROOT/.config" "$ROOT/.config.old"
		;;
	*) qemu_die "usage: clean.sh [kernel|rootfs|all|distclean]" ;;
esac
