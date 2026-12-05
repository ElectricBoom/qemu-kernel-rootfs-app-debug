#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
qemu_load_config
qemu_validate_config

packages=(bash make coreutils tar xz-utils curl ca-certificates util-linux findutils
	python3 kconfig-frontends qemu-utils openssh-client gdb e2fsprogs
	build-essential bc bison flex libssl-dev libelf-dev rsync)

case "$TARGET_ARCH" in
	x86_64) packages+=(qemu-system-x86) ;;
	arm64) packages+=(qemu-system-arm) ;;
esac

if [ "$HOST_ARCH" != "$TARGET_ARCH" ]; then
	if apt-cache show qemu-user-static >/dev/null 2>&1; then
		packages+=(qemu-user-static)
	else
		packages+=(qemu-user)
	fi
	if apt-cache show qemu-user-binfmt >/dev/null 2>&1; then
		packages+=(qemu-user-binfmt)
	fi
	packages+=(binfmt-support)
	case "$TARGET_ARCH" in
		x86_64) packages+=(gcc-x86-64-linux-gnu) ;;
		arm64) packages+=(gcc-aarch64-linux-gnu) ;;
	esac
fi

qemu_log "installing host dependencies for $HOST_ARCH -> $TARGET_ARCH"
sudo -v
sudo apt-get update
sudo apt-get install -y "${packages[@]}"
