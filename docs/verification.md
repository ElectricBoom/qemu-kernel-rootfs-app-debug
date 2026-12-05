# 验证记录

## 2026-12-05 默认 x86_64 路径

验证基线：`e5af0d2 feat: build and boot configurable Ubuntu QEMU environment`。

该提交包含上述功能代码；之后的纯文档交接提交不改变此运行基线。换电脑、换内核/Ubuntu 版本或修改功能代码后，需要重新执行相关测试。

环境：

- Host：Ubuntu 26.04 resolute，x86_64
- QEMU：10.2.1，KVM
- GDB：17.1
- Host GCC：15.2.0
- Target：x86_64
- Kernel：6.12.120
- Ubuntu Base：26.04.1 amd64

### 构建与下载

- Kconfig defconfig、配置生成和打印通过。
- 基础及阶段特化 preflight 通过。
- Ubuntu Base 和 Linux 源码使用固定 URL 下载，SHA256 与官方清单一致。
- 重复下载时缓存校验通过。
- 调试内核构建通过，`vmlinux` 包含 DWARF 调试段，生成 `vmlinux-gdb.py`。
- Ubuntu rootfs 完成 APT、开发包、用户、sudo、SSH、网络和串口配置。
- GPT/ext4 raw 镜像和 qcow2 转换通过。
- `make selftest`、`make shellcheck`、Git whitespace 检查通过。

### 运行

- QEMU 使用 KVM、virtio-blk、virtio-net、user NAT、QMP、串口日志和本机 GDB stub 启动。
- Guest 挂载 `/dev/vda1`，systemd 进入 multi-user。
- SSH 使用项目专用 key 登录成功。
- 9P 共享目录从配置挂载到 `/work/test-share`。
- Guest hook 执行成功，输出 Guest 6.12.120 x86_64 和 dev 用户身份。
- Guest 内读取共享文件、编译并执行 C 程序成功。
- Guest 创建的文件在 Host 共享目录中立即可见。
- Guest 通过 HTTPS 访问 Ubuntu 镜像返回 200。
- GDB attach 能读取当前 RIP 和源码；正确初始化后 `lx-symbols` 可用。
- 正常 QMP system_powerdown 停止通过。
- 删除并重建工作 overlay 的 reset 流程通过。
- 正式 `make run` 完整路径通过；rootfs/image 最新时不再请求 sudo。

### 调试过程中修复

- 隔离顶层 KCONFIG_CONFIG 与内核 Kbuild，避免配置路径污染。
- 分离 Ubuntu 数字 release 与 APT codename（jammy/noble/resolute）。
- 支持 Ubuntu Base 初始 CA/bootstrap，并使用正确 APT suite。
- 强制启用并检查 PCI、virtio、ext4、DEVTMPFS、9P 和 configfs。
- 使用 SSH ControlMaster 复用连接，避免 QEMU hostfwd 短连接积累。
- QMP 停止统一等待异步退出。
- GDB safe-path 在加载 vmlinux 前设置。

### 尚未验证

- ARM64 Guest、ARM64 Host 和双向异构组合。
- 其他 Linux/Ubuntu 版本的实际构建与启动。
- rootfs hook、overlay 和额外包的真实端到端扩展。
- 业务驱动或具体用户项目测试。
