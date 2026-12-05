# QEMU Lab

QEMU Lab 是一个独立、通用的 Ubuntu + QEMU 内核/跨架构开发环境构建工具。它使用 Makefile 编排流程、Kconfig 管理配置，并提供固定版本下载、哈希校验、Ubuntu rootfs、调试内核、虚拟机、共享目录和用户 hook。

本项目不包含任何具体业务驱动、用户态服务或外设测试逻辑。稳定后可作为其他项目的子仓使用。

## 支持范围

- Host：Ubuntu，自动检测宿主机版本和架构
- Target：x86_64、ARM64
- Linux：5.10.276、5.15.227、6.6.163、6.12.120、7.3.7
- Ubuntu Base：22.04.5、24.04.5、26.04.1
- x86_64 和 ARM64 使用对应 Ubuntu Base 架构包
- 异构目标使用 qemu-user/binfmt 和交叉工具链

当前首先验证 x86_64 Host + x86_64 Guest；其他组合通过相同 catalog 和阶段实现，验证状态见 `STATUS.md`。

## 新电脑快速开始

```bash
git clone git@github.com:ElectricBoom/qemu-kernel-rootfs-app-debug.git
cd qemu-kernel-rootfs-app-debug
make host-deps
make defconfig
make menuconfig
make doctor
make run
```

已有工作区不要使用 defconfig 覆盖已有 `.config`；先执行 `make print-config`。完整恢复和同步说明见 `docs/onboarding.md`。

## 基本使用

```bash
make defconfig      # 仅在需要恢复默认配置时执行
make menuconfig
make doctor
make run            # 构建所有必需组件并启动 QEMU
```

也可以分阶段执行：

```bash
make download
make kernel
make rootfs
make image
make run
```

其他目标：

```bash
make ssh
make gdb
make stop
make reset
make clean-kernel
make clean-rootfs
make selftest
make shellcheck
```

`make all` 只构建，不启动 QEMU；`make run` 才启动虚拟机。

## 配置

- `make menuconfig` 修改本地 `.config`。
- `.config` 包含开发用初始用户名和明文密码，因此被 Git 忽略。
- `configs/default` 是仓库提供的默认配置。
- 自定义 APT 包、rootfs overlay、rootfs hook、共享目录和 Guest hook 均通过菜单中的文件路径配置。
- 版本和哈希必须同时进入 Kconfig/catalog，不能使用浮动的 latest。

## 目录

```text
catalog/           固定版本、下载规则和 SHA256
configs/           默认配置
kernel-fragments/  通用和版本专属调试配置
platforms/         目标平台参数
scripts/           单一职责构建与运行脚本
dl/                持久下载缓存，不进入 Git
output/            rootfs、内核、镜像、日志，全部不进入 Git
```

普通 clean 不删除 `dl/`。

## 权限

- 下载、内核构建、QEMU 和 GDB 使用普通用户。
- 仅主机包安装、rootfs chroot 和磁盘镜像操作使用 sudo。
- 不支持把 sudo 密码放入配置、脚本或日志。
- 不在开发过程中自动配置宿主机 NOPASSWD。

## 文档与协作

- `AGENTS.md`：Agent 工作规则、约束和 Git 同步策略
- `STATUS.md`：当前已验证基线和按优先级排列的后续任务
- `WORKLOG.md`：每次工作的历史和遗留问题
- `docs/design.md`：架构与长期维护约束
- `docs/onboarding.md`：新电脑、新会话和环境恢复流程
- `docs/verification.md`：实际验证结果及未验证范围

远程 `origin` 由维护者管理。Agent 默认只做本地提交，不自行推送。
