#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "bash syntax: $script"
done < <(find "$ROOT/scripts" "$ROOT/tests" -type f -name '*.sh' -print0)

while IFS='|' read -r version _release codename amd64 arm64; do
	[[ "$version" =~ ^#.*$ || -z "$version" ]] && continue
	case "$codename" in jammy|noble|resolute) ;; *) fail "Ubuntu codename: $version" ;; esac
	[[ "$amd64" =~ ^[0-9a-f]{64}$ ]] || fail "Ubuntu amd64 hash: $version"
	[[ "$arm64" =~ ^[0-9a-f]{64}$ ]] || fail "Ubuntu arm64 hash: $version"
done < "$ROOT/catalog/ubuntu.tsv"

while IFS='|' read -r version major hash; do
	[[ "$version" =~ ^#.*$ || -z "$version" ]] && continue
	[[ "$major" =~ ^v[567]\.x$ ]] || fail "Linux major directory: $version"
	[[ "$hash" =~ ^[0-9a-f]{64}$ ]] || fail "Linux hash: $version"
done < "$ROOT/catalog/linux.tsv"

mkdir -p "$ROOT/output"
kconfig_tmp="$(mktemp -d "$ROOT/output/selftest.XXXXXX")"
trap 'rm -rf -- "$kconfig_tmp"' EXIT
kconfig_config="$kconfig_tmp/.config"

kconfig_update() {
	KCONFIG_CONFIG="$kconfig_config" kconfig-conf --olddefconfig "$ROOT/Kconfig" >/dev/null
}

kconfig_expect() {
	local symbol="$1" expected="$2"
	grep -q "^${symbol}=\"${expected}\"$" "$kconfig_config" || \
		fail "$symbol expected $expected"
}

KCONFIG_CONFIG="$kconfig_config" kconfig-conf --alldefconfig "$ROOT/Kconfig" >/dev/null
kconfig-tweak --file "$kconfig_config" \
	--disable QEMU_TARGET_X86_64 --disable QEMU_TARGET_ARM64 \
	--enable QEMU_TARGET_ARM64
kconfig_update
kconfig_expect CONFIG_QEMU_TARGET_ARCH arm64
kconfig_expect CONFIG_QEMU_UBUNTU_ARCH arm64

for symbol in QEMU_KERNEL_5_10_276 QEMU_KERNEL_5_15_227 QEMU_KERNEL_6_6_163 \
	QEMU_KERNEL_6_12_120 QEMU_KERNEL_7_3_7; do
	kconfig-tweak --file "$kconfig_config" \
		--disable QEMU_KERNEL_5_10_276 --disable QEMU_KERNEL_5_15_227 \
		--disable QEMU_KERNEL_6_6_163 --disable QEMU_KERNEL_6_12_120 \
		--disable QEMU_KERNEL_7_3_7 --enable "$symbol"
	kconfig_update
	grep -q "^CONFIG_${symbol}=y$" "$kconfig_config" || fail "kernel choice: $symbol"
done

kconfig-tweak --file "$kconfig_config" \
	--disable QEMU_UBUNTU_22_04_5 --disable QEMU_UBUNTU_24_04_5 \
	--disable QEMU_UBUNTU_26_04_1 --enable QEMU_UBUNTU_22_04_5
kconfig_update
kconfig_expect CONFIG_QEMU_UBUNTU_CODENAME jammy

rm -rf -- "$kconfig_tmp"
trap - EXIT

export QEMU_LAB_DIR="$ROOT"
# shellcheck disable=SC1091
. "$ROOT/scripts/lib/common.sh"
path="$(qemu_safe_output_path "$ROOT/output" "$ROOT/output/test/file")"
[ "$path" = "$ROOT/output/test/file" ] || fail "safe output normalization"
if (qemu_safe_output_path "$ROOT/output" / >/dev/null 2>&1); then
	fail "unsafe path accepted"
fi

printf 'All offline tests passed.\n'
