# Worklog

最新记录放在顶部。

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
