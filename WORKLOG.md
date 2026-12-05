# Worklog

最新记录放在顶部。

## 2026-12-05 — 默认 Ubuntu/QEMU 调试环境端到端打通

### Changes

- 实现平台抽象、x86/ARM64 参数、qemu-user 和交叉工具链探测。
- 实现 Ubuntu Base 解包、chroot 生命周期、APT、基础/额外包、用户创建、overlay 和 rootfs hook 接口。
- 实现内核 defconfig、平台/调试 fragment、交叉构建、必需配置检查和构建清单。
- 实现 GPT/ext4 镜像、qcow2 base/overlay、运行状态和资源清理。
- 实现 VM run/stop/reset/ssh/gdb、9P shares 和 Guest hooks。
- 增加 Kconfig 组合、自测、ShellCheck、路径安全和增量指纹检查。

### Debugging and Fixes

- 隔离顶层 KCONFIG_CONFIG 与内核 Kbuild，修复配置输出污染。
- 修复 Ubuntu 数字 release 与 APT codename 混用；APT 使用 jammy/noble/resolute。
- 处理 Ubuntu Base 初始 CA/bootstrap 和 APT 非交互安装。
- 强制启用并检查 virtio/ext4/DEVTMPFS/9P/configfs，解决 root mount 和 emergency mode。
- 使用 SSH ControlMaster 避免 QEMU hostfwd 多次短连接导致 banner 超时。
- 修复 QMP 异步停止竞态和 GDB safe-path 初始化顺序。

### Verification

- 默认 x86_64 路径的下载、构建、启动、SSH、共享读写、Guest 内编译、网络、hook、GDB、停止和 reset 均通过。
- 正式 `make run` 端到端通过。
- `make selftest`、`make shellcheck` 和 Git whitespace 检查通过。
- 详细结果和未验证项见 `docs/verification.md`。

### Next

按需验证 rootfs hook/overlay/额外包，并扩展到 ARM64 和其他受支持版本。

## 2026-12-05 — 建立独立 QEMU Lab 工程骨架与下载器

### Decisions

- QEMU 工具迁移到独立目录 `/home/carl/code/kernel/qemu`，不放在驱动项目中。
- 工具不包含抽象外设或其他业务逻辑，稳定后可作为子仓。
- 使用 Makefile + Kconfig + catalog + 单一职责脚本。
- 支持固定 Ubuntu 22.04.5/24.04.5/26.04.1 和 Linux 5.10.276/5.15.227/6.6.163/6.12.120/7.3.7。
- 所有下载有固定 URL 和 SHA256，缓存每次使用前重新校验。
- Host/Target 架构分离，异构时检查 qemu-user/binfmt 和交叉工具链。

### Changes

- 新建 Kconfig、Makefile、默认配置和忽略规则。
- 新建版本/哈希 catalog。
- 实现配置转换、配置摘要、依赖检查、host-deps 和下载器。
- 添加离线语法/catalog/路径安全测试和 ShellCheck 配置。
- 确认 Ubuntu 26.04 使用 qemu-user/qemu-user-binfmt 及 qemu-aarch64 静态 PIE 命名。

### Verification

- `make defconfig`、`make print-config` 通过。
- `make selftest`、`make shellcheck`、`make doctor` 通过。
- 默认 Ubuntu Base 和 Linux 源码下载成功，SHA256 与官方值一致。
- 重复下载命令正确复用并校验缓存。

### Next

实现 rootfs/chroot、内核构建、镜像和 QEMU 运行/GDB。

### Related Commits

具体提交号以本地 `git log` 为准。
