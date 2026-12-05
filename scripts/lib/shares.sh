#!/usr/bin/env bash

SHARE_HOSTS=()
SHARE_GUESTS=()
SHARE_MODES=()
SHARE_TAGS=()

qemu_load_shares() {
	local file="$1"
	SHARE_HOSTS=(); SHARE_GUESTS=(); SHARE_MODES=(); SHARE_TAGS=()
	[ -n "$file" ] || return 0
	qemu_need_file "$file"
	local line host guest mode tag index=0
	while IFS= read -r line; do
		line="${line%%#*}"
		[ -n "${line//[[:space:]]/}" ] || continue
		IFS='|' read -r host guest mode <<< "$line"
		host="${host#"${host%%[![:space:]]*}"}"; host="${host%"${host##*[![:space:]]}"}"
		guest="${guest#"${guest%%[![:space:]]*}"}"; guest="${guest%"${guest##*[![:space:]]}"}"
		mode="${mode#"${mode%%[![:space:]]*}"}"; mode="${mode%"${mode##*[![:space:]]}"}"
		[ -n "$host" ] && [ -n "$guest" ] || qemu_die "invalid share entry: $line"
		[ -d "$host" ] || qemu_die "share host directory missing: $host"
		host="$(realpath -e -- "$host")"
		[[ "$guest" = /* ]] || qemu_die "guest share path must be absolute: $guest"
		case "$mode" in rw|ro) ;; *) qemu_die "share mode must be rw or ro: $line" ;; esac
		tag="share$index"
		SHARE_HOSTS+=("$host"); SHARE_GUESTS+=("$guest"); SHARE_MODES+=("$mode"); SHARE_TAGS+=("$tag")
		index=$((index + 1))
	done < "$file"
}
