#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"

stage="${1:-all}"
qemu_load_config
qemu_validate_config

for command in bash make awk sed grep tar sha256sum realpath mountpoint findmnt python3; do
	qemu_need_cmd "$command"
done

case "$HOST_UBUNTU_VERSION" in
	22.04|24.04|26.04) ;;
	*) qemu_warn "untested Ubuntu host version: $HOST_UBUNTU_VERSION" ;;
esac

qemu_target_system() {
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' qemu-system-x86_64 ;;
		arm64) printf '%s\n' qemu-system-aarch64 ;;
	esac
}

qemu_target_cross_cc() {
	[ "$HOST_ARCH" != "$TARGET_ARCH" ] || return 0
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' x86_64-linux-gnu-gcc ;;
		arm64) printf '%s\n' aarch64-linux-gnu-gcc ;;
	esac
}

qemu_target_user() {
	[ "$HOST_ARCH" != "$TARGET_ARCH" ] || return 0
	case "$TARGET_ARCH" in
		x86_64)
			command -v qemu-x86_64-static || command -v qemu-x86_64
			;;
		arm64)
			command -v qemu-aarch64-static || command -v qemu-aarch64
			;;
	esac
}

case "$stage" in
	download)
		qemu_need_cmd curl
		;;
	kernel)
		for command in make gcc bc bison flex; do qemu_need_cmd "$command"; done
		cross_cc="$(qemu_target_cross_cc || true)"
		[ -z "$cross_cc" ] || qemu_need_cmd "$cross_cc"
		;;
	rootfs)
		for command in sudo chroot mount umount qemu-img sfdisk mkfs.ext4; do
			qemu_need_cmd "$command"
		done
		if [ "$HOST_ARCH" != "$TARGET_ARCH" ]; then
			qemu_target_user >/dev/null || qemu_die "missing qemu user emulator for $TARGET_ARCH"
		fi
		;;
	run|debug)
		qemu_need_cmd "$(qemu_target_system)"
		qemu_need_cmd qemu-img
		qemu_need_cmd ssh
		[ "$stage" != debug ] || qemu_need_cmd gdb
		if [ "${CONFIG_QEMU_VM_ACCEL_KVM:-n}" = y ]; then
			[ "$HOST_ARCH" = "$TARGET_ARCH" ] || qemu_die "KVM cannot accelerate a foreign architecture"
			[ -r /dev/kvm ] && [ -w /dev/kvm ] || qemu_die "/dev/kvm is not accessible"
		fi
		;;
	all)
		"$SCRIPT_DIR/preflight.sh" download
		"$SCRIPT_DIR/preflight.sh" kernel
		"$SCRIPT_DIR/preflight.sh" rootfs
		"$SCRIPT_DIR/preflight.sh" run
		"$SCRIPT_DIR/preflight.sh" debug
		;;
	*) qemu_die "unknown preflight stage: $stage" ;;
esac

qemu_log "preflight[$stage] passed: $HOST_ARCH host -> $TARGET_ARCH target"
