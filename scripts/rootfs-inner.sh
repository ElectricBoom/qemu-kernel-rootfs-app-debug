#!/usr/bin/env bash
# Executed as root inside the target rootfs by build-rootfs.sh.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# shellcheck disable=SC1091
. /opt/qemu-lab/config.sh

release="$CONFIG_QEMU_UBUNTU_CODENAME"
arch="$CONFIG_QEMU_UBUNTU_ARCH"
mirror="$CONFIG_QEMU_ROOTFS_APT_MIRROR"
if [ -z "$mirror" ]; then
	if [ "$arch" = amd64 ]; then
		mirror="https://mirrors.tuna.tsinghua.edu.cn/ubuntu"
	else
		mirror="https://mirrors.tuna.tsinghua.edu.cn/ubuntu-ports"
	fi
fi
bootstrap_mirror="${mirror/#https:\/\//http:\/\/}"

if [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then
	mv /etc/apt/sources.list.d/ubuntu.sources /etc/apt/sources.list.d/ubuntu.sources.qemu-lab-disabled
fi
cat > /etc/apt/sources.list <<EOF
deb $bootstrap_mirror $release main restricted universe multiverse
deb $bootstrap_mirror $release-updates main restricted universe multiverse
deb $bootstrap_mirror $release-security main restricted universe multiverse
EOF

mkdir -p /var/cache/apt/archives/partial
apt-get -o APT::Update::Error-Mode=any update
apt-get install -y ca-certificates
if [ "$bootstrap_mirror" != "$mirror" ]; then
	sed -i "s|$bootstrap_mirror|$mirror|g" /etc/apt/sources.list
	apt-get -o APT::Update::Error-Mode=any update
fi
if [ "${CONFIG_QEMU_ROOTFS_APT_UPGRADE:-n}" = y ]; then
	apt-get upgrade -y
fi

packages=(
	systemd systemd-sysv udev dbus sudo locales tzdata apt-utils ca-certificates
	bash-completion kmod openssh-server iproute2 iputils-ping curl wget
	build-essential gcc g++ make cmake ninja-build pkg-config git python3 gdb
	bc bison flex libssl-dev libelf-dev rsync dwarves file
	usbutils pciutils can-utils mmc-utils strace
)
if [ -f /opt/qemu-lab/extra-packages.txt ]; then
	while IFS= read -r package; do
		package="${package%%#*}"
		package="${package#"${package%%[![:space:]]*}"}"
		package="${package%"${package##*[![:space:]]}"}"
		[ -n "$package" ] && packages+=("$package")
	done < /opt/qemu-lab/extra-packages.txt
fi
apt-get install -y "${packages[@]}"

hostname="$CONFIG_QEMU_ROOTFS_HOSTNAME"
printf '%s\n' "$hostname" > /etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 %s\n' "$hostname" > /etc/hosts

username="$CONFIG_QEMU_ROOTFS_USERNAME"
uid="$CONFIG_QEMU_ROOTFS_UID"
if id -u "$username" >/dev/null 2>&1; then
	[ "$(id -u "$username")" = "$uid" ] || {
		printf 'user %s exists with a different UID\n' "$username" >&2
		exit 1
	}
else
	useradd -m -u "$uid" -s /bin/bash "$username"
fi
if [ "${CONFIG_QEMU_ROOTFS_USER_SUDO:-y}" = y ]; then
	usermod -aG sudo "$username"
fi
printf '%s:%s\n' "$username" "$CONFIG_QEMU_ROOTFS_PASSWORD" | chpasswd
if [ "${CONFIG_QEMU_ROOTFS_USER_NOPASSWD_SUDO:-n}" = y ]; then
	printf '%s ALL=(ALL) NOPASSWD:ALL\n' "$username" > /etc/sudoers.d/90-qemu-lab-user
	chmod 0440 /etc/sudoers.d/90-qemu-lab-user
else
	rm -f /etc/sudoers.d/90-qemu-lab-user
fi

if [ -f /opt/qemu-lab/authorized_keys ]; then
	home="$(getent passwd "$username" | cut -d: -f6)"
	install -d -m 0700 -o "$username" -g "$username" "$home/.ssh"
	install -m 0600 -o "$username" -g "$username" /opt/qemu-lab/authorized_keys \
		"$home/.ssh/authorized_keys"
fi

mkdir -p /etc/systemd/network
cat > /etc/systemd/network/20-wired.network <<'EOF'
[Match]
Name=en*

[Network]
DHCP=yes
EOF
if [ "$arch" = arm64 ]; then
	serial_console=ttyAMA0
else
	serial_console=ttyS0
fi
systemctl enable ssh.service systemd-networkd.service "serial-getty@$serial_console.service"
systemctl mask systemd-networkd-wait-online.service

locale="$CONFIG_QEMU_ROOTFS_LOCALE"
sed -i "s/^# *${locale} /${locale} /" /etc/locale.gen
locale-gen
update-locale LANG="$locale"
ln -sf "/usr/share/zoneinfo/$CONFIG_QEMU_ROOTFS_TIMEZONE" /etc/localtime
printf '%s\n' "$CONFIG_QEMU_ROOTFS_TIMEZONE" > /etc/timezone

cat > /etc/fstab <<'EOF'
/dev/vda1 / ext4 defaults,noatime 0 1
proc /proc proc defaults 0 0
devtmpfs /dev devtmpfs mode=0755 0 0
devpts /dev/pts devpts gid=5,mode=0620,ptmxmode=0666 0 0
tmpfs /dev/shm tmpfs nosuid,nodev,noexec 0 0
sysfs /sys sysfs defaults 0 0
debugfs /sys/kernel/debug debugfs defaults 0 0
configfs /sys/kernel/config configfs defaults 0 0
EOF

if [ -f /opt/qemu-lab/user-hook.sh ]; then
	printf 'Executing user rootfs hook\n'
	/bin/bash -e /opt/qemu-lab/user-hook.sh </dev/null
fi

dpkg-query -W -f='${Package}\t${Version}\n' > /opt/qemu-lab/packages.txt
apt-get clean
truncate -s 0 /etc/machine-id
