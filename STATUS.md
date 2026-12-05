# Status

## Current Phase

默认 x86_64 Host + x86_64 Guest 的初版已端到端可用。QEMU Lab 已能下载、校验、构建 rootfs/内核/镜像，启动 Ubuntu，并通过 SSH、9P、Guest hook 和 GDB 使用。

## Verified

- Host：Ubuntu 26.04 resolute，x86_64。
- 默认目标：Linux 6.12.120 + Ubuntu Base 26.04.1 amd64。
- `make defconfig`、`make print-config`、全阶段 preflight 通过。
- `make selftest`、`make shellcheck` 通过。
- 固定下载、缓存 SHA256 复验通过。
- 调试内核、Ubuntu rootfs、GPT/ext4/qcow2 构建通过。
- `make run` 正式入口通过；Guest 进入 multi-user。
- SSH、9P 共享读写、Guest 内 C 编译执行和 HTTPS 网络通过。
- Guest hook 执行通过。
- GDB attach、源码定位、RIP 和 `lx-symbols` 通过。
- QMP 停止和 overlay reset 通过。
- rootfs/image 最新时，增量 `make run` 不要求 sudo。

详细记录见 `docs/verification.md`。

## Pending

- ARM64 以及 Host/Target 异构组合的实际构建和启动。
- 其他 Linux/Ubuntu 版本的构建矩阵。
- rootfs hook、overlay 和额外包的端到端验证。
- 更完整的镜像输入指纹、CI 和长期稳定性测试。

## Current VM

默认 VM 当前保持运行，使用 `make ssh` 登录、`make stop` 停止。运行状态和日志在 `output/vm/`，不进入 Git。

## Notes

- 所有大型生成物位于 `dl/` 或 `output/`。
- QEMU Lab 不包含抽象外设或其他用户项目业务逻辑。
- 项目目前只有本地 Git 提交，不添加或推送远程。
