# HPM Zephyr Development Environment

这个仓库提供一套可直接复用的 VS Code Dev Container 和引导脚本。克隆本仓库
即可创建干净、可复现的 HPM5361/Zephyr 开发工作区，不需要手工克隆 Zephyr、
HPM SDK、`hpm-zephyr` 模块、manifest 或 OpenOCD。

环境默认使用公开 HTTPS 地址，不要求外部开发者预先配置 GitHub SSH 凭据。
镜像和工具链中不包含 Magpie、Codex、`.codex`、`.magpie`、`.cc-switch`
或其他 AI 工具及个人状态。

## 快速开始

前置条件：

- Linux 主机及可用的 Docker；
- VS Code 和 Dev Containers 扩展；
- 能访问 GitHub 和 GitHub Container Registry；
- 如需容器直接访问调试器或串口，宿主机必须正确配置 USB 和 udev 权限。

```bash
git clone https://github.com/discodyer/hpm-zephyr-devenv.git
code hpm-zephyr-devenv
```

在 VS Code 中执行 **Dev Containers: Reopen in Container**。首次创建容器时会
自动执行：

1. 从 `hpm-zephyr-manifest` 初始化 west 工作区；
2. 执行 `west update`，拉取 Zephyr、HPM SDK、模块和 OpenOCD；
3. 执行 `west zephyr-export`；
4. 执行 `west openocd-setup`，构建 manifest 固定的 HPM OpenOCD；
5. 将工作区调试配置复制到 `zephyr-workspace/.vscode/`。

第一次初始化需要下载较多 Git 仓库并编译 OpenOCD，耗时取决于网络和主机
性能。完成后，VS Code 的 Explorer 根目录是 `/workdir/zephyr-workspace`。

首次提交代码前，请设置自己的 Git 身份：

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

## 仓库结构

```text
.
├── .devcontainer/
│   ├── Dockerfile
│   ├── devcontainer.json
│   ├── gitconfig
│   └── sshconfig
├── scripts/
│   ├── check-remote-gdb.sh
│   ├── remote-gdb-relay.sh
│   ├── setup-workspace.sh
│   ├── ttyhpm-hotplug
│   └── zephyr-gdb.sh
├── workspace-template/
│   └── .vscode/launch.json
├── .dockerignore
├── .gitattributes
├── .gitignore
├── LICENSE
└── README.md
```

宿主机仓库会挂载到容器的 `/workdir`。脚本生成的 west 工作区位于
`/workdir/zephyr-workspace`，并且不会提交到本仓库。

## 工作区配置

默认配置：

| 变量 | 默认值 |
|---|---|
| `MANIFEST_URL` | `https://github.com/discodyer/hpm-zephyr-manifest.git` |
| `MANIFEST_REV` | `main` |
| `ZEPHYR_WORKSPACE` | `/workdir/zephyr-workspace` |

使用自己的 manifest 或固定修订版本：

```bash
MANIFEST_URL=https://github.com/example/hpm-zephyr-manifest.git \
MANIFEST_REV=<commit-sha> \
bash /workdir/scripts/setup-workspace.sh /workdir
```

脚本可以安全地重复执行。已有工作区只会执行更新，不会覆盖工作区中的已有
文件。若要跳过某一步：

```bash
WEST_UPDATE=0 bash /workdir/scripts/setup-workspace.sh /workdir
OPENOCD_SETUP=0 bash /workdir/scripts/setup-workspace.sh /workdir
```

## 构建和烧录

进入容器终端后：

```bash
cd /workdir/zephyr-workspace
west build -b <board> <application>
west flash --verify
```

manifest 会选择 Zephyr、HPM SDK 和 HPM 模块的版本。OpenOCD 安装在工作区
本地的 `.tools/openocd-hpm/`，并由 `west openocd-setup` 写入 west 的 CMake
参数，因此正常的 `west build` 和 `west flash` 会自动使用它。

检查 OpenOCD：

```bash
west openocd-setup --check
.tools/openocd-hpm/bin/openocd --version
```

强制重新构建：

```bash
west openocd-setup --force
```

## USB、串口和调试器

Dev Container 使用 host network，并挂载 `/dev/bus/usb` 和 `/run/udev`。容器内
可以直接访问 USB 调试器和串口。宿主机用户通常需要属于 `plugdev` 和
`dialout` 组，并安装 OpenOCD/FTDI udev 规则。

检查设备：

```bash
lsusb
ls -l /dev/ttyUSB* /dev/serial/by-id/ 2>/dev/null
```

HPM5300EVK 的 FT2232 接口 1 会自动映射为 `/dev/ttyHPM`。映射日志位于：

```bash
cat /tmp/ttyhpm-hotplug.log
```

使用串口：

```bash
picocom -b 115200 /dev/ttyHPM
```

如果容器运行在 WSL2 中，需要先通过 `usbipd-win` 将 USB 设备转发到 WSL2，
再启动 Dev Container。使用远程 Docker 主机时，也可以把 OpenOCD 和调试器
留在另一台机器，通过 SSH 反向隧道连接 GDB Server。

## 远程 GDB

检查 GDB Server TCP 端口：

```bash
check-remote-gdb 127.0.0.1 3333
```

OpenOCD 的 GDB Remote Serial Protocol 没有身份认证。不要把端口暴露到公网，
仅使用 SSH 隧道或受信任的私有网络。

host network 不可用时，可以通过 `remote-gdb-relay` 转发：

```bash
remote-gdb-relay 0.0.0.0 3334 <docker-host-address> 3333
```

然后使用 `.vscode/launch.json` 或以下命令连接：

```bash
zephyr-gdb \
  -ex "set architecture riscv:rv32" \
  -ex "target remote 127.0.0.1:3333" \
  ./build/zephyr/zephyr.elf
```

## 镜像版本

基础镜像固定为：

```text
ghcr.io/zephyrproject-rtos/zephyr-build:v0.29.4
sha256:ea36f06d4a272d5efd4720ba213a32bf71d19c57b3d487e408dc03497208b117
```

升级基础镜像时，应同时更新 tag 和 digest，并重新验证 west 初始化、
`west build`、`west flash --verify` 和 USB/串口访问。

## 清理和重建

`zephyr-workspace/` 是生成目录，可以从宿主机删除后重新创建：

```bash
rm -rf zephyr-workspace
```

然后在 VS Code 中重新打开容器或手工执行：

```bash
bash /workdir/scripts/setup-workspace.sh /workdir
```

只清理 OpenOCD 构建产物：

```bash
rm -rf /workdir/zephyr-workspace/.tools/build/openocd-hpm
west openocd-setup --force
```

## 安全说明

该开发容器为嵌入式开发进行了高权限配置，包括 host network、USB 设备访问
和免密 sudo。不要用它运行不受信任的代码，也不要在共享主机上向不可信用户
开放容器控制权限。

## 许可证

本仓库使用 Apache License 2.0，详见 [LICENSE](LICENSE)。Zephyr、HPM SDK
及其他由 west 拉取的第三方项目继续使用各自许可证。
