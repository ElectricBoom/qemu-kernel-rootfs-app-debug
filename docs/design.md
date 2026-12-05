# QEMU Lab 设计

## 1. 分层

```text
Kconfig        用户配置和受支持组合
Makefile       阶段依赖和命令入口
catalog        固定版本、URL、SHA256
scripts/lib    日志、配置、路径、安全、挂载等公共能力
scripts/*      单一动作
output/stamps  增量构建和输入指纹（随实现加入）
```

QEMU Lab 不理解挂载目录或用户脚本中的业务内容。

## 2. Host 与 Target

- Host OS 从 `/etc/os-release` 获取。
- Host Arch 从 `uname -m` 获取。
- Target Arch、Kernel、Ubuntu Base 由 Kconfig 选择。
- Host 与 Target 相同时使用原生 chroot/编译，并在 KVM 可用时加速。
- Host 与 Target 不同时使用 qemu-user/binfmt 进行 chroot，使用交叉工具链构建内核，并以 TCG 运行 Guest。
- qemu-system 由 Target 决定，qemu-user 和交叉工具链由 Host/Target 差异决定。

## 3. 构建阶段

```text
preflight
  -> download + cache verification
  -> rootfs extract
  -> chroot setup + packages + user + optional hook
  -> permission fixup + cleanup
  -> image
  -> kernel defconfig + fragments + build
  -> VM run + optional shares/hooks
  -> optional GDB
```

每个阶段先检查基础依赖，再检查该阶段和目标架构的特化依赖。缺失依赖在下载或耗时构建开始前报告。

## 4. rootfs 生命周期

chroot 使用统一资源上下文，登记本次成功创建的 proc/sysfs/dev/devpts/run 等挂载，并在 EXIT/HUP/INT/TERM 路径逆序清理。异构目标在进入后先执行最小命令验证 qemu-user，再执行 APT。

初始用户在 chroot 内以 root 创建，用户名、明文密码、UID 和 sudo 权限来自本地 `.config`。不默认设置 root 密码。用户 rootfs hook 以 root 在 chroot 内执行，是显式信任的代码。

## 5. 产物策略

- `dl/`：持久下载缓存，普通 clean 不删除。
- `output/`：可重建的 rootfs、内核、镜像和运行状态。
- base qcow2 保持只读；VM 使用工作 overlay。
- 镜像先写临时文件再发布；运行中的 VM 不得覆盖其镜像。
- 每次构建保存配置、下载哈希和 APT 包清单。

## 6. 可重复性边界

Ubuntu Base 和 Linux 源码使用固定版本及 SHA256，因此下载内容可验证、缓存可复用。APT 包默认来自当前仓库，版本会随时间变化；项目承诺流程可重复，不承诺 bit-for-bit 镜像一致。每次构建记录包清单，后续需要严格复现时可引入 snapshot 仓库。

## 7. 验证

- 离线自测：语法、catalog、哈希格式、路径安全和配置生成。
- 默认真实路径：x86_64 Host + x86_64 Guest。
- 后续矩阵：其他内核/Ubuntu、x86_64 ↔ ARM64 异构 chroot 和 TCG。
- 用户脚本、共享目录和 GDB 必须分别记录验证结果。

## 8. 路径与跨电脑可移植性

项目根目录必须由 Makefile 或脚本位置推导。仓库文档可以给出当前开发机示例路径，但功能实现不能依赖 `/home/carl` 或某台电脑的固定目录。

`dl/` 和 `output/` 总是位于项目根目录。其他电脑只同步 Git 内容，不同步本地配置、缓存、镜像、密钥和 VM 进程状态。

## 9. 配置作用域

- Target 配置影响平台、Ubuntu 包架构、QEMU 程序和内核构建。
- Rootfs 配置只影响 rootfs 与基础镜像。
- Kernel 配置只影响内核源码、fragment 和构建输出。
- VM 配置只影响运行参数、共享、hook、端口和运行状态。
- 构建指纹只纳入对应组件输入，修改 SSH/GDB 端口不得导致 rootfs 重建。

## 10. 扩展接口契约

- packages 文件：一行一个 APT 包，支持空行和 `#` 注释。
- overlays 文件：一行一个目录，按顺序覆盖到 rootfs。
- shares 文件：`host_path|guest_path|rw|ro`，不使用 shell eval。
- Guest hooks 文件：`host_script|guest_user|required`，required hook 失败使启动流程失败。
- rootfs hook：在 chroot 中以 root 执行，是用户明确信任的代码。
- Guest hook：在启动后的 Guest 中执行，记录退出码和日志。

新增参数时优先扩展这些文件格式或提供新通用入口，不把某个项目的包名、路径和测试命令写进核心脚本。

## 11. 版本维护

新增或升级 Ubuntu/Kernel 版本是一个原子维护动作：

1. 固定完整版本和下载 URL。
2. 添加所有受支持架构的官方 SHA256。
3. 添加 Kconfig 选择项和派生版本/codename。
4. 评审内核版本专属 fragment 和配置兼容性。
5. 更新离线组合测试和构建矩阵。
6. 实际构建/启动后更新 verification；未运行组合保持未验证。

## 12. 远程与运行状态

远程 `origin` 由维护者管理。Agent 可以读取远程状态，在工作区干净时使用 fast-forward pull，但默认不 push。

STATUS 记录可交付状态和后续任务，WORKLOG 记录历史过程。VM PID、运行中状态和 socket 不属于仓库状态，不能从旧文档推断新机器上的实际进程。
