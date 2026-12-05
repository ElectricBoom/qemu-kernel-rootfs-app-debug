#!/usr/bin/env bash
set -euo pipefail
printf 'QEMU Lab example rootfs hook: '
cat /etc/os-release | grep '^PRETTY_NAME='
