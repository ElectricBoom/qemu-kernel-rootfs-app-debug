#!/usr/bin/env bash
# shellcheck disable=SC2034  # Variables are the API consumed by callers.

qemu_ssh_init() {
	SSH_KEY="$OUTPUT_DIR/ssh/id_ed25519"
	qemu_need_file "$SSH_KEY"
	SSH_USER="${VM_USER:-$CONFIG_QEMU_ROOTFS_USERNAME}"
	SSH_HOST=127.0.0.1
	SSH_PORT="$CONFIG_QEMU_VM_SSH_PORT"
	KNOWN_HOSTS="$OUTPUT_DIR/ssh/known_hosts"
	CONTROL_PATH="$OUTPUT_DIR/ssh/control-%C"
	SSH_OPTS=(-i "$SSH_KEY" -p "$SSH_PORT" -o BatchMode=yes -o IdentitiesOnly=yes
		-o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new
		-o "UserKnownHostsFile=$KNOWN_HOSTS" -o ControlMaster=auto
		-o ControlPersist=60 -o "ControlPath=$CONTROL_PATH")
	SCP_OPTS=(-i "$SSH_KEY" -P "$SSH_PORT" -o BatchMode=yes -o IdentitiesOnly=yes
		-o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new
		-o "UserKnownHostsFile=$KNOWN_HOSTS" -o ControlMaster=auto
		-o ControlPersist=60 -o "ControlPath=$CONTROL_PATH")
}
