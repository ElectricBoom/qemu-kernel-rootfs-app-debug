#!/usr/bin/env bash
set -euo pipefail
ROOTFS_DIR="$(realpath -m -- "${1:?usage: fix-permissions.sh ROOTFS}")"
[ -d "$ROOTFS_DIR/etc" ] || { printf 'invalid rootfs: %s\n' "$ROOTFS_DIR" >&2; exit 1; }

chmod 1777 "$ROOTFS_DIR/tmp" "$ROOTFS_DIR/var/tmp"

for file in etc/shadow etc/gshadow; do
	if [ -f "$ROOTFS_DIR/$file" ]; then
		chown root:shadow "$ROOTFS_DIR/$file"
		chmod 0640 "$ROOTFS_DIR/$file"
	fi
done

for file in usr/bin/sudo usr/bin/passwd usr/bin/su usr/bin/newgrp \
	usr/bin/chsh usr/bin/chfn usr/bin/gpasswd usr/bin/mount usr/bin/umount; do
	if [ -f "$ROOTFS_DIR/$file" ]; then
		chmod 4755 "$ROOTFS_DIR/$file"
	fi
done

for file in usr/bin/crontab usr/bin/wall usr/bin/write \
	usr/sbin/unix_chkpwd usr/sbin/pam_extrausers_chkpwd; do
	if [ -f "$ROOTFS_DIR/$file" ]; then
		chmod 2755 "$ROOTFS_DIR/$file"
	fi
done
