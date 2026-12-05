#!/usr/bin/env bash

qemu_system_binary() {
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' qemu-system-x86_64 ;;
		arm64) printf '%s\n' qemu-system-aarch64 ;;
		*) qemu_die "unsupported target: $TARGET_ARCH" ;;
	esac
}

qemu_kernel_arch() {
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' x86 ;;
		arm64) printf '%s\n' arm64 ;;
	esac
}

qemu_kernel_defconfig() {
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' x86_64_defconfig ;;
		arm64) printf '%s\n' defconfig ;;
	esac
}

qemu_kernel_image() {
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' "$KERNEL_BUILD_DIR/arch/x86/boot/bzImage" ;;
		arm64) printf '%s\n' "$KERNEL_BUILD_DIR/arch/arm64/boot/Image" ;;
	esac
}

qemu_machine() {
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' q35 ;;
		arm64) printf '%s\n' virt ;;
	esac
}

qemu_cross_prefix() {
	[ "$HOST_ARCH" != "$TARGET_ARCH" ] || return 0
	case "$TARGET_ARCH" in
		x86_64) printf '%s\n' x86_64-linux-gnu- ;;
		arm64) printf '%s\n' aarch64-linux-gnu- ;;
	esac
}

qemu_cross_cc() {
	local prefix
	prefix="$(qemu_cross_prefix || true)"
	[ -n "$prefix" ] || return 0
	printf '%sgcc\n' "$prefix"
}

qemu_user_binary() {
	[ "$HOST_ARCH" != "$TARGET_ARCH" ] || return 0
	local candidate path
	case "$TARGET_ARCH" in
		x86_64) candidates=(qemu-x86_64-static qemu-x86_64) ;;
		arm64) candidates=(qemu-aarch64-static qemu-aarch64) ;;
	esac
	for candidate in "${candidates[@]}"; do
		if path="$(command -v "$candidate" 2>/dev/null)"; then
			if file -b "$path" | grep -Eq 'statically linked|static-pie linked'; then
				printf '%s\n' "$path"
				return 0
			fi
		fi
	done
	return 1
}

qemu_acceleration() {
	if [ "${CONFIG_QEMU_VM_ACCEL_KVM:-n}" = y ]; then
		[ "$HOST_ARCH" = "$TARGET_ARCH" ] || qemu_die "KVM cannot accelerate a foreign architecture"
		[ -r /dev/kvm ] && [ -w /dev/kvm ] || qemu_die "/dev/kvm is not accessible"
		printf '%s\n' kvm
		return 0
	fi
	if [ "${CONFIG_QEMU_VM_ACCEL_TCG:-n}" = y ]; then
		printf '%s\n' tcg
		return 0
	fi
	if [ "$HOST_ARCH" = "$TARGET_ARCH" ] && [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
		printf '%s\n' kvm
	else
		printf '%s\n' tcg
	fi
}
