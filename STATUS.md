# Status

## Current Phase

默认 x86_64 Host + x86_64 Guest 的初版已端到端可用。当前重点是扩展接口补验、跨架构/版本矩阵和长期维护，不是继续增加业务耦合。

## Verified Baseline

- Git 基线：`e5af0d2`（功能代码）；后续文档交接提交见 `git log`。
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

以上结果只代表记录时的默认 x86_64 环境。详细命令、现象和调试修复见 `docs/verification.md`；换电脑或换配置后需要重新验证。

## Next Tasks

按优先级执行：

1. **P0：扩展接口补验**
   - 实际验证 rootfs hook、overlay 和额外 APT 包。
   - 验证失败 hook、只读共享和重复执行的语义。
2. **P1：x86_64 Host -> ARM64 Guest**
   - 验证 qemu-user/binfmt chroot、ARM64 交叉内核构建、TCG 启动、共享和 GDB。
3. **P2：ARM64 Host -> x86_64 Guest**
   - 有对应硬件时验证反向异构；没有硬件时明确保持未验证。
4. **P3：版本矩阵**
   - 逐步验证 Linux 5.10.276、5.15.227、6.6.163、7.3.7。
   - 验证 Ubuntu Base 22.04.5、24.04.5。
   - 不需要每次提交都跑完整 30 组合，但不能把未运行组合写成通过。
5. **P4：工程质量**
   - 完善输入指纹、CI、自测、构建 manifest 和长期稳定性测试。
   - 评审多 VM/端口管理、断点续传和离线构建体验。
6. **P5：项目集成**
   - 工具稳定后作为独立子仓供其他项目使用。
   - 驱动项目通过 shares/hooks 接入，不修改 QEMU Lab 核心业务无关代码。

## Environment State

- VM 是否运行、QMP socket 和 overlay 状态只能通过当前机器实际检查，不从本文档继承。
- 历史记录时本机曾使用 `make run` 保持 Guest 运行；其他电脑应从 `make doctor` 和 `make run` 开始。
- 新环境恢复流程见 `docs/onboarding.md`。

## Notes

- 所有大型生成物位于 `dl/` 或 `output/`，不进入 Git。
- 远程 `origin` 已由用户配置；Agent 默认只做本地提交，不自行推送。
- QEMU Lab 不包含抽象外设或其他用户项目业务逻辑。
