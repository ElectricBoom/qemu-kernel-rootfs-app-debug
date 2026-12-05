# Status

## Current Phase

Q0/Q1 工程骨架、Kconfig/Makefile、依赖检查、固定版本下载与缓存校验已完成。Q2 rootfs/内核/QEMU 运行正在实现。

## Verified

- Host：Ubuntu 26.04 resolute，x86_64。
- `make defconfig`、`make print-config` 通过。
- `make selftest` 通过。
- `make shellcheck` 通过。
- `make doctor` 的全阶段依赖检查通过。
- 默认 Ubuntu Base 26.04.1 amd64 下载及 SHA256 校验通过。
- 默认 Linux 6.12.120 下载及 SHA256 校验通过。
- 第二次 `make download` 使用缓存并再次校验通过。
- 已安装 Kconfig 前端、x86/ARM64 QEMU system、qemu-user/binfmt、交叉编译器和 ShellCheck。

## Pending

- rootfs 解包、chroot 定制、用户创建和清理。
- qcow2 base/overlay。
- 调试内核 fragment 和构建。
- QEMU 启动、SSH、NAT、共享目录、用户 hook 和 GDB。
- ARM64 及其他版本的实际运行验证。

## Notes

- 所有大型生成物位于 `dl/` 或 `output/`，不进入 Git。
- 当前版本组合中，只有默认 x86_64 路径正在优先验证。
