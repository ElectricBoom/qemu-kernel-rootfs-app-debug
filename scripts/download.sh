#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/catalog.sh"
qemu_load_config
qemu_validate_config
qemu_need_cmd curl
qemu_need_cmd sha256sum

qemu_download_file() {
	local url="$1" destination="$2" expected="$3"
	local temporary="$destination.partial"

	mkdir -p -- "$(dirname -- "$destination")"
	if [ -f "$destination" ]; then
		if printf '%s  %s\n' "$expected" "$destination" | sha256sum -c --status; then
			qemu_log "cache verified: $(basename -- "$destination")"
			return 0
		fi
		qemu_warn "checksum mismatch; replacing cached file: $destination"
		rm -f -- "$destination"
	fi

	[ "${QEMU_LAB_OFFLINE:-0}" != "1" ] || qemu_die "offline mode and cache missing: $destination"
	qemu_log "downloading: $url"
	rm -f -- "$temporary"
	if ! curl --fail --location --retry 3 --output "$temporary" "$url"; then
		rm -f -- "$temporary"
		qemu_die "download failed: $url"
	fi
	printf '%s  %s\n' "$expected" "$temporary" | sha256sum -c --status || {
		rm -f -- "$temporary"
		qemu_die "checksum verification failed: $url"
	}
	mv -- "$temporary" "$destination"
	qemu_log "verified download: $destination"
}

download_ubuntu() {
	local version="$1" arch="$2"
	qemu_ubuntu_entry "$version" "$arch"
	qemu_download_file "$UBUNTU_CATALOG_URL" "$DL_DIR/ubuntu/$UBUNTU_CATALOG_FILE" \
		"$UBUNTU_CATALOG_SHA256"
}

download_linux() {
	local version="$1"
	qemu_linux_entry "$version"
	qemu_download_file "$LINUX_CATALOG_URL" "$DL_DIR/linux/$LINUX_CATALOG_FILE" \
		"$LINUX_CATALOG_SHA256"
}

print_selected() {
	qemu_ubuntu_entry "$UBUNTU_VERSION" "$TARGET_UBUNTU_ARCH"
	qemu_linux_entry "$KERNEL_VERSION"
	printf '%s\n%s\n' "$UBUNTU_CATALOG_URL" "$LINUX_CATALOG_URL"
}

case "${1:-selected}" in
	selected)
		download_ubuntu "$UBUNTU_VERSION" "$TARGET_UBUNTU_ARCH"
		download_linux "$KERNEL_VERSION"
		;;
	ubuntu) download_ubuntu "$UBUNTU_VERSION" "$TARGET_UBUNTU_ARCH" ;;
	kernel) download_linux "$KERNEL_VERSION" ;;
	all)
		while IFS='|' read -r version _release _amd64 _arm64; do
			[[ "$version" =~ ^#.*$ || -z "$version" ]] && continue
			download_ubuntu "$version" amd64
			download_ubuntu "$version" arm64
		done < "$ROOT/catalog/ubuntu.tsv"
		while IFS='|' read -r version _major _hash; do
			[[ "$version" =~ ^#.*$ || -z "$version" ]] && continue
			download_linux "$version"
		done < "$ROOT/catalog/linux.tsv"
		;;
	print-selected) print_selected ;;
	*) qemu_die "usage: download.sh [selected|ubuntu|kernel|all|print-selected]" ;;
esac
