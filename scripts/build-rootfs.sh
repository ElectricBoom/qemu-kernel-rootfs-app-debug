#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

export QEMU_LAB_DIR="$ROOT"
. "$SCRIPT_DIR/lib/common.sh"
. "$SCRIPT_DIR/lib/config.sh"
. "$SCRIPT_DIR/lib/platform.sh"
. "$SCRIPT_DIR/lib/catalog.sh"
. "$SCRIPT_DIR/lib/chroot.sh"
qemu_load_config
qemu_validate_config

qemu_safe_output_path "$OUTPUT_DIR" "$ROOTFS_DIR" >/dev/null
archive="$DL_DIR/ubuntu/ubuntu-base-$UBUNTU_VERSION-base-$TARGET_UBUNTU_ARCH.tar.gz"
qemu_need_file "$archive"
qemu_ubuntu_entry "$UBUNTU_VERSION" "$TARGET_UBUNTU_ARCH"
printf '%s  %s\n' "$UBUNTU_CATALOG_SHA256" "$archive" | sha256sum -c --status

fingerprint="$(
	{
		grep -E '^CONFIG_QEMU_(ROOTFS_|UBUNTU_|TARGET_)' "$OUTPUT_DIR/config.sh"
		sha256sum -- "$SCRIPT_DIR/build-rootfs.sh" "$SCRIPT_DIR/rootfs-inner.sh" \
			"$SCRIPT_DIR/fix-permissions.sh" "$SCRIPT_DIR/lib/chroot.sh"
		[ -z "$CONFIG_QEMU_ROOTFS_EXTRA_PACKAGES_FILE" ] || \
			cat -- "$CONFIG_QEMU_ROOTFS_EXTRA_PACKAGES_FILE"
		[ -z "$CONFIG_QEMU_ROOTFS_HOOK" ] || cat -- "$CONFIG_QEMU_ROOTFS_HOOK"
		if [ -n "$CONFIG_QEMU_ROOTFS_OVERLAYS_FILE" ]; then
			cat -- "$CONFIG_QEMU_ROOTFS_OVERLAYS_FILE"
			while IFS= read -r overlay; do
				overlay="${overlay%%#*}"
				overlay="${overlay#"${overlay%%[![:space:]]*}"}"
				overlay="${overlay%"${overlay##*[![:space:]]}"}"
				[ -n "$overlay" ] || continue
				qemu_need_dir "$overlay"
				find "$overlay" -type f -exec sha256sum -- {} + | sort
			done < "$CONFIG_QEMU_ROOTFS_OVERLAYS_FILE"
		fi
	} | sha256sum | awk '{print $1}'
)"

if [ "${CONFIG_QEMU_CLEAN_ROOTFS:-n}" != y ] && \
	[ -f "$ROOTFS_WORK_DIR/input.sha256" ] && \
	[ "$(cat "$ROOTFS_WORK_DIR/input.sha256")" = "$fingerprint" ]; then
	qemu_log "rootfs inputs unchanged; reusing $ROOTFS_DIR"
	exit 0
fi

if [ "$EUID" -ne 0 ]; then
	exec sudo "$0"
fi

if [ "${CONFIG_QEMU_CLEAN_ROOTFS:-n}" = y ] && [ -e "$ROOTFS_DIR" ]; then
	qemu_assert_no_chroot_mounts
	qemu_log "clean rootfs requested: $ROOTFS_DIR"
	rm -rf -- "$ROOTFS_DIR"
fi

if [ ! -d "$ROOTFS_DIR/bin" ]; then
	qemu_log "extracting Ubuntu Base $UBUNTU_VERSION ($TARGET_UBUNTU_ARCH)"
	qemu_assert_no_chroot_mounts
	rm -rf -- "$ROOTFS_DIR"
	mkdir -p -- "$ROOTFS_DIR"
	tar --numeric-owner -xpf "$archive" -C "$ROOTFS_DIR"
else
	qemu_log "reusing existing rootfs; set Clean rootfs to force re-extraction"
fi

qemu_need_file "$ROOTFS_DIR/etc/os-release"
"$SCRIPT_DIR/fix-permissions.sh" "$ROOTFS_DIR"

if [ -n "$CONFIG_QEMU_ROOTFS_OVERLAYS_FILE" ]; then
	qemu_need_file "$CONFIG_QEMU_ROOTFS_OVERLAYS_FILE"
	while IFS= read -r overlay; do
		overlay="${overlay%%#*}"
		overlay="${overlay#"${overlay%%[![:space:]]*}"}"
		overlay="${overlay%"${overlay##*[![:space:]]}"}"
		[ -n "$overlay" ] || continue
		qemu_need_dir "$overlay"
		qemu_log "applying rootfs overlay: $overlay"
		cp -a -- "$overlay/." "$ROOTFS_DIR/"
	done < "$CONFIG_QEMU_ROOTFS_OVERLAYS_FILE"
fi

qemu_chroot_setup
cp -- "$SCRIPT_DIR/rootfs-inner.sh" "$ROOTFS_STAGE_DIR/rootfs-inner.sh"
cp -- "$OUTPUT_DIR/config.sh" "$ROOTFS_STAGE_DIR/config.sh"
chmod 0600 "$ROOTFS_STAGE_DIR/config.sh"

if [ -n "$CONFIG_QEMU_ROOTFS_EXTRA_PACKAGES_FILE" ]; then
	qemu_need_file "$CONFIG_QEMU_ROOTFS_EXTRA_PACKAGES_FILE"
	cp -- "$CONFIG_QEMU_ROOTFS_EXTRA_PACKAGES_FILE" "$ROOTFS_STAGE_DIR/extra-packages.txt"
fi
if [ -n "$CONFIG_QEMU_ROOTFS_HOOK" ]; then
	qemu_need_file "$CONFIG_QEMU_ROOTFS_HOOK"
	cp -- "$CONFIG_QEMU_ROOTFS_HOOK" "$ROOTFS_STAGE_DIR/user-hook.sh"
fi
ssh_pubkey="${CONFIG_QEMU_ROOTFS_SSH_PUBKEY_FILE:-}"
if [ -z "$ssh_pubkey" ]; then
	ssh_dir="$OUTPUT_DIR/ssh"
	mkdir -p -- "$ssh_dir"
	chmod 0700 "$ssh_dir"
	if [ ! -f "$ssh_dir/id_ed25519" ]; then
		ssh-keygen -q -t ed25519 -N '' -C qemu-lab -f "$ssh_dir/id_ed25519"
	fi
	if [ "${SUDO_UID:-0}" != 0 ]; then
		chown -R "$SUDO_UID:$SUDO_GID" "$ssh_dir"
	fi
	ssh_pubkey="$ssh_dir/id_ed25519.pub"
fi
qemu_need_file "$ssh_pubkey"
cp -- "$ssh_pubkey" "$ROOTFS_STAGE_DIR/authorized_keys"

# resolv.conf may be a symlink into an initially nonexistent systemd path.
rm -f -- "$ROOTFS_DIR/etc/resolv.conf"
cp --dereference /etc/resolv.conf "$ROOTFS_DIR/etc/resolv.conf"
qemu_need_file /etc/ssl/certs/ca-certificates.crt
install -d -m 0755 "$ROOTFS_DIR/etc/ssl/certs"
install -m 0644 /etc/ssl/certs/ca-certificates.crt "$ROOTFS_DIR/etc/ssl/certs/ca-certificates.crt"

QEMU_USER_COPIED=""
if [ "$HOST_ARCH" != "$TARGET_ARCH" ]; then
	qemu_user="$(qemu_user_binary)" || qemu_die "no static qemu user emulator for $TARGET_ARCH"
	QEMU_USER_COPIED="$ROOTFS_DIR/usr/bin/$(basename -- "$qemu_user")"
	cp -p -- "$qemu_user" "$QEMU_USER_COPIED"
fi

cat "$ROOTFS_STAGE_DIR/rootfs-inner.sh" | chroot "$ROOTFS_DIR" /bin/bash -e /dev/stdin
mkdir -p -- "$OUTPUT_DIR/manifests"
cp -- "$ROOTFS_STAGE_DIR/packages.txt" \
	"$OUTPUT_DIR/manifests/ubuntu-$UBUNTU_VERSION-$TARGET_ARCH-packages.txt"
touch "$ROOTFS_WORK_DIR/rootfs-ready"
printf '%s\n' "$fingerprint" > "$ROOTFS_WORK_DIR/input.sha256"

qemu_chroot_cleanup
trap - EXIT HUP INT TERM
"$SCRIPT_DIR/fix-permissions.sh" "$ROOTFS_DIR"
qemu_log "rootfs ready: $ROOTFS_DIR"
