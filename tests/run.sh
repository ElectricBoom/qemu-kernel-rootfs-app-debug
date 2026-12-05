#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "bash syntax: $script"
done < <(find "$ROOT/scripts" "$ROOT/tests" -type f -name '*.sh' -print0)

while IFS='|' read -r version _release amd64 arm64; do
	[[ "$version" =~ ^#.*$ || -z "$version" ]] && continue
	[[ "$amd64" =~ ^[0-9a-f]{64}$ ]] || fail "Ubuntu amd64 hash: $version"
	[[ "$arm64" =~ ^[0-9a-f]{64}$ ]] || fail "Ubuntu arm64 hash: $version"
done < "$ROOT/catalog/ubuntu.tsv"

while IFS='|' read -r version major hash; do
	[[ "$version" =~ ^#.*$ || -z "$version" ]] && continue
	[[ "$major" =~ ^v[567]\.x$ ]] || fail "Linux major directory: $version"
	[[ "$hash" =~ ^[0-9a-f]{64}$ ]] || fail "Linux hash: $version"
done < "$ROOT/catalog/linux.tsv"

export QEMU_LAB_DIR="$ROOT"
# shellcheck disable=SC1091
. "$ROOT/scripts/lib/common.sh"
path="$(qemu_safe_output_path "$ROOT/output" "$ROOT/output/test/file")"
[ "$path" = "$ROOT/output/test/file" ] || fail "safe output normalization"
if (qemu_safe_output_path "$ROOT/output" / >/dev/null 2>&1); then
	fail "unsafe path accepted"
fi

printf 'All offline tests passed.\n'
