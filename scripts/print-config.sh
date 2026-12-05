#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
qemu_load_config
qemu_validate_config
cat <<EOF
Host:             Ubuntu $HOST_UBUNTU_VERSION ($HOST_UBUNTU_CODENAME), $HOST_ARCH
Target:           $TARGET_ARCH
Kernel:           $KERNEL_VERSION
Ubuntu Base:      $UBUNTU_VERSION ($TARGET_UBUNTU_ARCH)
Clean kernel:     ${CONFIG_QEMU_CLEAN_KERNEL:-n}
Clean rootfs:     ${CONFIG_QEMU_CLEAN_ROOTFS:-n}
Guest user:       $CONFIG_QEMU_ROOTFS_USERNAME (UID $CONFIG_QEMU_ROOTFS_UID)
Guest memory:     $CONFIG_QEMU_VM_MEMORY_MB MiB
Guest CPUs:       $CONFIG_QEMU_VM_SMP
SSH port:         $CONFIG_QEMU_VM_SSH_PORT
GDB port:         $CONFIG_QEMU_VM_GDB_PORT
Packages file:    ${CONFIG_QEMU_ROOTFS_EXTRA_PACKAGES_FILE:-<none>}
Rootfs hook:      ${CONFIG_QEMU_ROOTFS_HOOK:-<none>}
Shares file:      ${CONFIG_QEMU_VM_SHARES_FILE:-<none>}
Guest hooks file: ${CONFIG_QEMU_VM_GUEST_HOOKS_FILE:-<none>}
EOF
