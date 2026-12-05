#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
# Kbuild must never inherit the front-end configuration path of this project.
unset KCONFIG_CONFIG
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/platform.sh"
. "$SCRIPT_DIR/lib/catalog.sh"
qemu_load_config
qemu_validate_config

archive="$DL_DIR/linux/linux-$KERNEL_VERSION.tar.xz"
qemu_need_file "$archive"
qemu_linux_entry "$KERNEL_VERSION"
printf '%s  %s\n' "$LINUX_CATALOG_SHA256" "$archive" | sha256sum -c --status
qemu_safe_output_path "$OUTPUT_DIR" "$KERNEL_WORK_DIR" >/dev/null

if [ "${CONFIG_QEMU_CLEAN_KERNEL:-n}" = y ] && [ -d "$KERNEL_WORK_DIR" ]; then
	qemu_log "clean kernel requested: $KERNEL_WORK_DIR"
	rm -rf -- "$KERNEL_WORK_DIR"
fi

if [ ! -d "$KERNEL_SOURCE_DIR" ]; then
	qemu_log "extracting Linux $KERNEL_VERSION"
	mkdir -p -- "$KERNEL_WORK_DIR/source"
	tar -xJf "$archive" -C "$KERNEL_WORK_DIR/source"
fi
qemu_need_file "$KERNEL_SOURCE_DIR/Makefile"
mkdir -p -- "$KERNEL_BUILD_DIR"

kernel_arch="$(qemu_kernel_arch)"
cross_prefix="$(qemu_cross_prefix || true)"
make_args=(-C "$KERNEL_SOURCE_DIR" O="$KERNEL_BUILD_DIR" "ARCH=$kernel_arch")
[ -z "$cross_prefix" ] || make_args+=("CROSS_COMPILE=$cross_prefix")

if [ ! -f "$KERNEL_BUILD_DIR/.config" ]; then
	make "${make_args[@]}" "$(qemu_kernel_defconfig)"
fi

series="${KERNEL_VERSION%.*}"
fragments=("$ROOT/kernel-fragments/qemu-common.config" \
	"$ROOT/kernel-fragments/qemu-$TARGET_ARCH.config" \
	"$ROOT/kernel-fragments/debug-common.config" \
	"$ROOT/kernel-fragments/debug-$series.config")
if [ -n "$CONFIG_QEMU_KERNEL_EXTRA_FRAGMENT" ]; then
	qemu_need_file "$CONFIG_QEMU_KERNEL_EXTRA_FRAGMENT"
	fragments+=("$CONFIG_QEMU_KERNEL_EXTRA_FRAGMENT")
fi
for fragment in "${fragments[@]}"; do qemu_need_file "$fragment"; done

(
	cd "$KERNEL_SOURCE_DIR"
	./scripts/kconfig/merge_config.sh -m -O "$KERNEL_BUILD_DIR" \
		"$KERNEL_BUILD_DIR/.config" "${fragments[@]}"
)
make "${make_args[@]}" olddefconfig

for symbol in DEBUG_INFO GDB_SCRIPTS KALLSYMS KALLSYMS_ALL MAGIC_SYSRQ \
	EXT4_FS DEVTMPFS DEVTMPFS_MOUNT VIRTIO_PCI VIRTIO_BLK VIRTIO_NET \
	NET_9P NET_9P_VIRTIO 9P_FS CONFIGFS_FS; do
	grep -q "^CONFIG_${symbol}=y$" "$KERNEL_BUILD_DIR/.config" || \
		qemu_die "required kernel option did not survive configuration: $symbol"
done

jobs="$(qemu_jobs)"
qemu_log "building Linux $KERNEL_VERSION for $TARGET_ARCH with $jobs jobs"
make "${make_args[@]}" -j"$jobs"

image="$(qemu_kernel_image)"
qemu_need_file "$image"
qemu_need_file "$KERNEL_BUILD_DIR/vmlinux"
readelf -S "$KERNEL_BUILD_DIR/vmlinux" | grep -q '\.debug_info' || \
	qemu_die "vmlinux does not contain .debug_info"
cp -- "$KERNEL_BUILD_DIR/.config" "$KERNEL_WORK_DIR/kernel.config"
cat > "$KERNEL_WORK_DIR/build-info.txt" <<EOF
kernel=$KERNEL_VERSION
target_arch=$TARGET_ARCH
host_arch=$HOST_ARCH
kernel_arch=$kernel_arch
cross_prefix=$cross_prefix
image=$image
vmlinux=$KERNEL_BUILD_DIR/vmlinux
EOF
qemu_log "kernel ready: $image"
