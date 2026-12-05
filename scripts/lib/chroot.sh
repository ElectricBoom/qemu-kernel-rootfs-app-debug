#!/usr/bin/env bash

CHROOT_MOUNTS=()
CHROOT_CLEANUP_STATUS=0

qemu_mount_record() {
	local source="$1" relative="$2" type="$3"
	local target="$ROOTFS_DIR/$relative"
	mkdir -p -- "$target"
	if mountpoint -q "$target"; then
		qemu_die "pre-existing chroot mount must be cleaned first: $target"
	fi
	case "$type" in
		bind) mount --bind "$source" "$target" ;;
		*) mount -t "$type" "$source" "$target" ;;
	esac
	CHROOT_MOUNTS+=("$target")
}

qemu_chroot_cleanup() {
	local index target
	trap - EXIT
	for ((index=${#CHROOT_MOUNTS[@]}-1; index>=0; index--)); do
		target="${CHROOT_MOUNTS[$index]}"
		if mountpoint -q "$target"; then
			qemu_log "unmounting $target"
			if ! umount "$target"; then
				qemu_warn "failed to unmount: $target"
				CHROOT_CLEANUP_STATUS=1
			fi
		fi
	done
	CHROOT_MOUNTS=()
	if [ -n "${ROOTFS_STAGE_DIR:-}" ]; then
		rm -rf -- "$ROOTFS_STAGE_DIR"
	fi
	if [ -n "${QEMU_USER_COPIED:-}" ]; then
		rm -f -- "$QEMU_USER_COPIED"
	fi
	if [ "$CHROOT_CLEANUP_STATUS" -ne 0 ]; then
		qemu_die "chroot cleanup failed; inspect mounts before deleting rootfs"
	fi
}

qemu_assert_no_chroot_mounts() {
	local relative
	for relative in proc sys dev/pts dev; do
		if mountpoint -q "$ROOTFS_DIR/$relative"; then
			qemu_die "active chroot mount blocks cleanup: $ROOTFS_DIR/$relative"
		fi
	done
}

qemu_chroot_setup() {
	CHROOT_MOUNTS=()
	CHROOT_CLEANUP_STATUS=0
	ROOTFS_STAGE_DIR="$ROOTFS_DIR/opt/qemu-lab"
	mkdir -p -- "$ROOTFS_STAGE_DIR"
	trap qemu_chroot_cleanup EXIT
	trap 'exit 130' INT
	trap 'exit 143' HUP TERM

	qemu_mount_record proc proc proc
	qemu_mount_record sys sys sysfs
	qemu_mount_record /dev dev bind
	qemu_mount_record /dev/pts dev/pts bind
}
