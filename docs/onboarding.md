# 新环境与跨电脑恢复指南

## 1. 新电脑获取项目

```bash
git clone git@github.com:ElectricBoom/qemu-kernel-rootfs-app-debug.git
cd qemu-kernel-rootfs-app-debug
```

如果已有工作区，先检查：

```bash
git status --short --branch
```

工作区干净且需要同步时：

```bash
git pull --ff-only origin main
```

不要在有未提交修改时强行 pull、reset 或 clean。

## 2. 阅读项目状态

新 Agent 会话至少阅读：

1. `AGENTS.md`
2. `STATUS.md`
3. `WORKLOG.md` 最新条目
4. `docs/design.md`
5. 与验证相关的 `docs/verification.md`

## 3. 安装宿主依赖

```bash
make host-deps
```

该目标使用 sudo 通过 APT 安装依赖，并可能要求用户在终端输入密码。不要通过 `sudo make ...` 运行整个项目，也不要把密码放入配置、脚本或日志。

只检查、不安装：

```bash
make doctor
```

首次执行时 `make doctor` 可能因为依赖尚未安装而失败，这是预期提示，应先执行 `host-deps`。

## 4. 生成或修改配置

全新克隆：

```bash
make defconfig
make menuconfig
```

`make defconfig` 会覆盖本地 `.config`。如果已经手工配置过，不要重复执行 defconfig，直接检查：

```bash
make print-config
make doctor
```

默认配置：

```text
Target:       x86_64
Kernel:       6.12.120
Ubuntu Base:  26.04.1 amd64
Guest user:   dev
Guest password: dev（本地开发默认值）
```

`.config` 被 Git 忽略，不会跨电脑同步。初始密码是公开的开发默认值，不应复用为任何真实系统密码。

## 5. 构建并启动

```bash
make run
```

`make run` 会按依赖顺序完成：

```text
preflight -> 下载/缓存校验 -> 内核 -> rootfs -> 镜像 -> QEMU
```

首次构建需要下载和编译，耗时取决于网络与机器性能。建议预留足够磁盘空间。后续输入未变化时复用下载缓存、rootfs 和镜像。

只构建不启动：

```bash
make all
```

只下载当前配置：

```bash
make download
```

## 6. 使用 Guest

```bash
make ssh       # SSH 登录
make gdb       # 连接本机 QEMU GDB stub
make stop      # 正常停止
make reset     # 删除工作 overlay，下次启动得到新的工作盘
```

默认后台运行时串口日志位于 `output/vm/` 下。`reset` 会丢失 overlay 中的 Guest 修改，执行前必须确认。

如果需要前台串口：

```bash
FOREGROUND=1 make run
```

前台模式不自动执行后台 Guest hook；自动化优先使用默认后台模式。

## 7. 自定义用户项目

通过 menuconfig 配置文件路径，而不是修改 QEMU Lab 业务无关核心：

- 额外 APT 包列表
- rootfs overlay 列表
- rootfs chroot hook
- Guest 9P shares
- Guest 启动 hooks
- 额外内核 Kconfig fragment

格式示例见 `examples/`。

## 8. 哪些内容可以复制到其他电脑

| 内容 | 是否进入 Git | 是否建议手工复制 |
|---|---:|---:|
| 脚本、Kconfig、catalog、文档 | 是 | 不需要，Git 同步 |
| `.config` | 否 | 按需自行重建，包含本地配置 |
| `dl/` 下载缓存 | 否 | 可选，复制后仍需 SHA256 校验 |
| `output/` | 否 | 不建议，直接重建 |
| qcow2/base/overlay | 否 | 不作为项目同步方式 |
| SSH 私钥/known_hosts | 否 | 不复制，重新生成 |
| VM PID/QMP/socket/日志 | 否 | 不复制，仅当前进程有效 |

## 9. 新环境验证顺序

```bash
make doctor
make selftest
make shellcheck
make run
make ssh
```

然后根据当前任务验证共享、hook 或 GDB。历史 `verification.md` 只说明某个基线曾在指定环境通过，不能替代当前机器结果。

## 10. 失败时保留现场

- 保存 `output/logs/`、串口日志和实际命令。
- 检查 chroot/loop/mount 是否全部清理。
- 不在宿主机关联目录执行递归删除。
- 内核 panic 时优先保留 QEMU/GDB 现场。
- 将失败现象、配置和未解决事项写入 `STATUS.md` 与 `WORKLOG.md`，便于其他会话继续。
