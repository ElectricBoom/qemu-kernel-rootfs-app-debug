#!/usr/bin/env bash

qemu_lab_strict_mode() {
	set -euo pipefail
	umask 022
}

qemu_log() {
	printf '[qemu-lab] %s\n' "$*"
}

qemu_warn() {
	printf '[qemu-lab] WARNING: %s\n' "$*" >&2
}

qemu_die() {
	printf '[qemu-lab] ERROR: %s\n' "$*" >&2
	exit 1
}

qemu_need_cmd() {
	command -v "$1" >/dev/null 2>&1 || qemu_die "missing command: $1"
}

qemu_need_file() {
	[ -f "$1" ] || qemu_die "missing file: $1"
}

qemu_need_dir() {
	[ -d "$1" ] || qemu_die "missing directory: $1"
}

qemu_abs_dir() {
	local path="$1"
	[ -n "$path" ] || qemu_die "empty directory path"
	[ "$path" != "/" ] || qemu_die "refusing root directory"
	realpath -m -- "$path"
}

qemu_safe_output_path() {
	local root="$1"
	local path
	path="$(realpath -m -- "$2")"
	case "$path" in
		"$root"|"$root"/*) printf '%s\n' "$path" ;;
		*) qemu_die "unsafe output path: $path" ;;
	esac
}

qemu_jobs() {
	if [ "${CONFIG_QEMU_BUILD_JOBS:-0}" -eq 0 ]; then
		nproc
	else
		printf '%s\n' "$CONFIG_QEMU_BUILD_JOBS"
	fi
}
