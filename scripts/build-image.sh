#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
qemu_load_config
qemu_validate_config

qemu_safe_output_path "$OUTPUT_DIR" "$IMAGE_WORK_DIR" >/dev/null
qemu_need_file "$ROOTFS_WORK_DIR/input.sha256"
if [ -f "$BASE_IMAGE" ] && [ "$BASE_IMAGE" -nt "$ROOTFS_WORK_DIR/input.sha256" ]; then
	qemu_log "base image is up to date: $BASE_IMAGE"
	exit 0
fi
if [ -f "$VM_WORK_DIR/qemu.pid" ]; then
	pid="$(cat "$VM_WORK_DIR/qemu.pid")"
	if kill -0 "$pid" 2>/dev/null; then
		qemu_die "cannot replace image while VM is running (PID $pid)"
	fi
fi
if [ -e "$OVERLAY_IMAGE" ]; then
	qemu_die "rootfs changed but VM overlay exists; stop the VM and run 'make reset' first"
fi
if [ "$EUID" -ne 0 ]; then exec sudo "$0"; fi

mkdir -p -- "$IMAGE_WORK_DIR"
raw="$IMAGE_WORK_DIR/rootfs.raw.tmp"
mount_dir="$IMAGE_WORK_DIR/mount.tmp"
loop=""
mounted=0
cleanup() {
	local status=0
	trap - EXIT
	if [ "$mounted" -eq 1 ]; then
		umount "$mount_dir" || status=1
	fi
	if [ -n "$loop" ]; then
		losetup -d "$loop" || status=1
	fi
	rm -rf -- "$mount_dir"
	rm -f -- "$raw"
	[ "$status" -eq 0 ] || qemu_die "image resource cleanup failed"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' HUP TERM

rm -f -- "$raw"
rm -rf -- "$mount_dir"
mkdir -p -- "$mount_dir"
qemu_log "creating raw rootfs disk: $CONFIG_QEMU_ROOTFS_IMAGE_SIZE"
qemu-img create -f raw "$raw" "$CONFIG_QEMU_ROOTFS_IMAGE_SIZE"
printf 'label: gpt\nstart=2048, type=L\n' | sfdisk -- "$raw"
loop="$(losetup --find --show --partscan "$raw")"
partition="${loop}p1"
[ -b "$partition" ] || qemu_die "loop partition not found: $partition"
mkfs.ext4 -F "$partition"
mount "$partition" "$mount_dir"
mounted=1
cp -a -- "$ROOTFS_DIR/." "$mount_dir/"
sync
umount "$mount_dir"
mounted=0
losetup -d "$loop"
loop=""

qemu_log "converting raw rootfs to qcow2"
qemu-img convert -f raw -O qcow2 "$raw" "$BASE_IMAGE.tmp"
mv -- "$BASE_IMAGE.tmp" "$BASE_IMAGE"
chmod 0644 "$BASE_IMAGE"
cat > "$IMAGE_WORK_DIR/image-info.txt" <<EOF
ubuntu=$UBUNTU_VERSION
target_arch=$TARGET_ARCH
size=$CONFIG_QEMU_ROOTFS_IMAGE_SIZE
base_image=$BASE_IMAGE
EOF
qemu_log "base image ready: $BASE_IMAGE"
