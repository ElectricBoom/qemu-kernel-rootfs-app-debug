QEMU_LAB_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
export KCONFIG_CONFIG := $(QEMU_LAB_DIR)/.config

KCONFIG_CONF ?= kconfig-conf
KCONFIG_MCONF ?= kconfig-mconf

.PHONY: all menuconfig defconfig savedefconfig olddefconfig print-config \
	doctor host-deps preflight download download-all kernel rootfs image \
	run ssh gdb stop reset clean clean-kernel clean-rootfs distclean \
	selftest shellcheck help

all: preflight download kernel rootfs image

menuconfig:
	@command -v "$(KCONFIG_MCONF)" >/dev/null || { \
		echo "Missing $(KCONFIG_MCONF); run: make -C qemu host-deps" >&2; \
		exit 1; \
	}
	@$(KCONFIG_MCONF) "$(QEMU_LAB_DIR)/Kconfig"
	@$(KCONFIG_CONF) --silentoldconfig "$(QEMU_LAB_DIR)/Kconfig"
	@$(QEMU_LAB_DIR)/scripts/config-to-shell.sh

defconfig:
	@command -v "$(KCONFIG_CONF)" >/dev/null || { \
		echo "Missing $(KCONFIG_CONF); run: make -C qemu host-deps" >&2; \
		exit 1; \
	}
	@$(KCONFIG_CONF) --defconfig="$(QEMU_LAB_DIR)/configs/default" \
		"$(QEMU_LAB_DIR)/Kconfig"
	@$(QEMU_LAB_DIR)/scripts/config-to-shell.sh

savedefconfig:
	@$(KCONFIG_CONF) --savedefconfig="$(QEMU_LAB_DIR)/configs/savedefconfig" \
		"$(QEMU_LAB_DIR)/Kconfig"

olddefconfig:
	@$(KCONFIG_CONF) --olddefconfig "$(QEMU_LAB_DIR)/Kconfig"
	@$(QEMU_LAB_DIR)/scripts/config-to-shell.sh

print-config:
	@$(QEMU_LAB_DIR)/scripts/print-config.sh

doctor:
	@$(QEMU_LAB_DIR)/scripts/doctor.sh all

host-deps:
	@$(QEMU_LAB_DIR)/scripts/host-deps.sh

preflight:
	@$(QEMU_LAB_DIR)/scripts/preflight.sh all

download:
	@$(QEMU_LAB_DIR)/scripts/preflight.sh download
	@$(QEMU_LAB_DIR)/scripts/download.sh selected

download-all:
	@$(QEMU_LAB_DIR)/scripts/download.sh all

kernel:
	@$(QEMU_LAB_DIR)/scripts/preflight.sh kernel
	@$(QEMU_LAB_DIR)/scripts/download.sh kernel
	@$(QEMU_LAB_DIR)/scripts/build-kernel.sh

rootfs:
	@$(QEMU_LAB_DIR)/scripts/preflight.sh rootfs
	@$(QEMU_LAB_DIR)/scripts/download.sh ubuntu
	@$(QEMU_LAB_DIR)/scripts/build-rootfs.sh

image: rootfs
	@$(QEMU_LAB_DIR)/scripts/preflight.sh rootfs
	@$(QEMU_LAB_DIR)/scripts/build-image.sh

run: all
	@$(QEMU_LAB_DIR)/scripts/preflight.sh run
	@$(QEMU_LAB_DIR)/scripts/run-vm.sh

ssh:
	@$(QEMU_LAB_DIR)/scripts/vm-ssh.sh

gdb:
	@$(QEMU_LAB_DIR)/scripts/attach-gdb.sh

stop:
	@$(QEMU_LAB_DIR)/scripts/stop-vm.sh $(if $(FORCE),--force,)

reset: stop
	@$(QEMU_LAB_DIR)/scripts/reset-vm.sh

clean:
	@$(QEMU_LAB_DIR)/scripts/clean.sh all

clean-kernel:
	@$(QEMU_LAB_DIR)/scripts/clean.sh kernel

clean-rootfs:
	@$(QEMU_LAB_DIR)/scripts/clean.sh rootfs

distclean:
	@$(QEMU_LAB_DIR)/scripts/clean.sh distclean

selftest:
	@$(QEMU_LAB_DIR)/tests/run.sh

shellcheck:
	@shellcheck -x $$(find "$(QEMU_LAB_DIR)/scripts" "$(QEMU_LAB_DIR)/tests" \
		-type f -name '*.sh' -print)

help:
	@sed -n 's/^## //p' "$(QEMU_LAB_DIR)/Makefile"

## menuconfig       Configure target, versions, rootfs and VM
## defconfig        Reset local configuration to the tested defaults
## doctor           Check host and target-specific dependencies
## host-deps        Install missing Ubuntu host dependencies using sudo
## download         Download and verify the selected Ubuntu/kernel archives
## all              Build kernel, rootfs and base image without starting QEMU
## run              Build as needed and start the configured VM
## ssh              SSH into the running VM
## gdb              Attach host GDB to the running VM
## stop             Stop the running VM
## reset            Recreate the disposable VM overlay
## selftest         Run offline unit and syntax tests
## clean            Remove output/, preserving dl/ and .config
## distclean        Remove output/ and .config, preserving dl/
