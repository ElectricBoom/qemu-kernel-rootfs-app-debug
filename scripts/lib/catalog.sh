#!/usr/bin/env bash
# shellcheck disable=SC2034  # Variables form the API returned to callers.

qemu_ubuntu_entry() {
	local version="$1" arch="$2"
	local v r codename amd64 arm64
	while IFS='|' read -r v r codename amd64 arm64; do
		[[ "$v" =~ ^#.*$ || -z "$v" ]] && continue
		[ "$v" = "$version" ] || continue
		UBUNTU_CATALOG_RELEASE="$r"
		if [ "$arch" = "amd64" ]; then
			UBUNTU_CATALOG_SHA256="$amd64"
		else
			UBUNTU_CATALOG_SHA256="$arm64"
		fi
		UBUNTU_CATALOG_FILE="ubuntu-base-$version-base-$arch.tar.gz"
		UBUNTU_CATALOG_URL="https://cdimage.ubuntu.com/ubuntu-base/releases/$r/release/$UBUNTU_CATALOG_FILE"
		return 0
	done < "$QEMU_LAB_DIR/catalog/ubuntu.tsv"
	qemu_die "no Ubuntu catalog entry: $version $arch"
}

qemu_linux_entry() {
	local version="$1"
	local v major hash
	while IFS='|' read -r v major hash; do
		[[ "$v" =~ ^#.*$ || -z "$v" ]] && continue
		[ "$v" = "$version" ] || continue
		LINUX_CATALOG_MAJOR_DIR="$major"
		LINUX_CATALOG_SHA256="$hash"
		LINUX_CATALOG_FILE="linux-$version.tar.xz"
		LINUX_CATALOG_URL="https://cdn.kernel.org/pub/linux/kernel/$major/$LINUX_CATALOG_FILE"
		return 0
	done < "$QEMU_LAB_DIR/catalog/linux.tsv"
	qemu_die "no Linux catalog entry: $version"
}
