# AGENTS.md

## 项目边界

QEMU Lab 是独立、通用的 Ubuntu/QEMU 开发环境工具。不要加入抽象外设、具体驱动、板卡或某个用户态项目的业务逻辑。用户项目只能通过包列表、overlay、rootfs hook、共享目录、Guest hook 和额外内核 fragment 接入。

## 硬约束

- 项目根目录固定为 `/home/carl/code/kernel/qemu`；所有生成物放在本目录的 `dl/` 或 `output/`。
- 宿主机只支持 Ubuntu；通过 `/etc/os-release` 检测，不扩展其他发行版分支。
- 支持目标 x86_64/ARM64，Host 与 Target 架构必须分开处理。
- Makefile 负责编排，Kconfig 负责配置，catalog 负责版本/URL/SHA256，脚本负责单一动作。
- 支持的版本必须固定到完整版本号；禁止浮动 latest 和无哈希下载。
- `dl/` 中的缓存每次使用前都校验 SHA256。
- rootfs/kernel 的每次构建前清理选项默认关闭。
- 大型源码、rootfs、镜像、日志、`.config` 和本地凭据不得提交。
- 初始用户名和密码按项目决定使用本地明文配置；打印配置和日志不得显示密码。
- 不保存用户提供的宿主机 sudo 密码，不使用 `sudo make` 运行整个项目。
- root 操作必须限定在明确的主机包安装、rootfs 和镜像阶段。
- 不修改宿主环境中的无关文件，不执行 apt autoremove，不配置宿主机免密 sudo。
- chroot、loop、mount 必须有逆序、幂等、失败可执行的清理路径。
- 不把当前未验证的平台或版本组合描述为运行通过。

## 会话开始

1. 执行 `git status --short --branch`，保留并识别用户已有修改。
2. 阅读 `STATUS.md` 和 `WORKLOG.md` 最新记录。
3. 根据任务阅读 `README.md` 和 `docs/design.md`。
4. 不删除来源不明的文件；大型生成物只在明确目标和路径检查后清理。

## 工程要求

- 所有 shell 脚本至少通过 `bash -n`；提交前运行 `make selftest` 和 `make shellcheck`。
- 不为通过检查而屏蔽真实错误；动态 source 等确有原因的 ShellCheck 例外写入配置并注释。
- 用户输入路径必须检查，不使用 shell `eval` 执行配置内容。
- 所有下载使用临时文件，校验成功后原子重命名。
- 正在运行的 VM 使用的镜像不得覆盖或删除。
- 实际测试需区分构建、启动、SSH、挂载、hook 和 GDB 结果。

## Git

- 只做本地提交，不添加远程，不推送。
- 使用原子逻辑提交，设计、状态和 Worklog 随实现更新。
- 不修改全局 Git 配置，不强推或改写已有历史。

## 完成检查

1. 更新 `STATUS.md` 和 `WORKLOG.md`。
2. 执行适用的构建/运行测试并记录未验证项。
3. 检查 Git diff，确认没有大型产物、密码或无关文件。
4. 创建本地提交并报告验证结果。
