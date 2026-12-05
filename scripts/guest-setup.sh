#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/shares.sh"
qemu_load_config

qemu_log "waiting for guest SSH"
ready=0
for _ in $(seq 1 120); do
	if "$SCRIPT_DIR/vm-ssh.sh" true >/dev/null 2>&1; then
		ready=1
		break
	fi
	sleep 1
done
[ "$ready" -eq 1 ] || qemu_die "guest SSH did not become ready"

guest_root() {
	printf '%s\n' "$CONFIG_QEMU_ROOTFS_PASSWORD" | \
		"$SCRIPT_DIR/vm-ssh.sh" sudo -S -p '' "$@"
}

qemu_load_shares "$CONFIG_QEMU_VM_SHARES_FILE"
for ((index=0; index<${#SHARE_HOSTS[@]}; index++)); do
	guest="${SHARE_GUESTS[$index]}"
	tag="${SHARE_TAGS[$index]}"
	mode="${SHARE_MODES[$index]}"
	guest_root mkdir -p -- "$guest"
	if guest_root mountpoint -q "$guest"; then
		qemu_log "already mounted: $guest"
		continue
	fi
	options="trans=virtio,version=9p2000.L"
	[ "$mode" != ro ] || options="$options,ro"
	guest_root mount -t 9p -o "$options" "$tag" "$guest"
	qemu_log "mounted ${SHARE_HOSTS[$index]} at $guest ($mode)"
done

hooks="$CONFIG_QEMU_VM_GUEST_HOOKS_FILE"
if [ -n "$hooks" ]; then
	qemu_need_file "$hooks"
	index=0
	while IFS= read -r line; do
		line="${line%%#*}"
		[ -n "${line//[[:space:]]/}" ] || continue
		IFS='|' read -r script user required <<< "$line"
		script="${script#"${script%%[![:space:]]*}"}"; script="${script%"${script##*[![:space:]]}"}"
		user="${user#"${user%%[![:space:]]*}"}"; user="${user%"${user##*[![:space:]]}"}"
		required="${required#"${required%%[![:space:]]*}"}"; required="${required%"${required##*[![:space:]]}"}"
		qemu_need_file "$script"
		remote="/tmp/qemu-lab-hook-$index.sh"
		"$SCRIPT_DIR/vm-scp.sh" "$script" "$remote"
		qemu_log "executing guest hook $script as $user"
		if [ "$user" = "$CONFIG_QEMU_ROOTFS_USERNAME" ]; then
			command=("$SCRIPT_DIR/vm-ssh.sh" /bin/bash -e "$remote")
			if ! "${command[@]}" </dev/null; then
				[ "$required" != true ] || qemu_die "required guest hook failed: $script"
				qemu_warn "optional guest hook failed: $script"
			fi
		else
			if ! printf '%s\n' "$CONFIG_QEMU_ROOTFS_PASSWORD" | \
				"$SCRIPT_DIR/vm-ssh.sh" sudo -S -p '' -u "$user" /bin/bash -e "$remote"; then
				[ "$required" != true ] || qemu_die "required guest hook failed: $script"
				qemu_warn "optional guest hook failed: $script"
			fi
		fi
		"$SCRIPT_DIR/vm-ssh.sh" rm -f -- "$remote"
		index=$((index + 1))
	done < "$hooks"
fi
