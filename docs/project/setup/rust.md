# macOS Rust 环境安装指南

> 适用平台：`macOS 26.1 / Apple Silicon (arm64)`  
> 目标读者：第一次安装 Rust 的初学者  
> 推荐方案：使用官方推荐的 `rustup` 安装 Rust 工具链

## 1. 先看结论

在 macOS 上，最推荐的 Rust 安装方式是：

1. 先确保系统有 Apple 的命令行开发工具。
2. 再使用官方 `rustup` 脚本安装 Rust。
3. 让终端重新加载环境变量。
4. 用 `rustc` 和 `cargo` 验证安装是否成功。

如果你只想先装起来，直接按下面这组命令执行即可：

```bash
# 1) 检查并安装 Apple 命令行开发工具
xcode-select -p >/dev/null 2>&1 || xcode-select --install

# 2) 使用官方脚本安装 Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# 3) 让当前终端立即识别 cargo / rustc
source "$HOME/.cargo/env"

# 4) 验证版本
rustc --version
cargo --version
rustup --version
```

## 2. 这几个工具分别是什么

- `rustup`：Rust 工具链管理器。它负责安装、升级、切换 Rust 版本。
- `rustc`：Rust 编译器。把 `.rs` 源码编译成可执行文件。
- `cargo`：Rust 官方构建与包管理工具。你会用它来创建项目、下载依赖、编译和运行程序。

对初学者来说，你可以简单理解为：**先装 `rustup`，它会帮你把 `rustc` 和 `cargo` 一起装好。**

## 3. 安装前准备

### 3.1 打开终端

可以使用：

- `Terminal`
- `iTerm2`

下面所有命令都在终端里执行。

### 3.2 安装 Apple 命令行开发工具

Rust 在 macOS 上通常依赖 Apple 的编译工具链。先执行下面这条命令：

```bash
xcode-select -p >/dev/null 2>&1 || xcode-select --install
```

说明：

- 如果已经装过，这条命令不会重复安装。
- 如果没装过，系统会弹出安装提示，按提示完成即可。

安装完成后，可以再检查一次：

```bash
xcode-select -p
```

如果看到类似下面的路径，说明这一步已经成功：

```bash
/Library/Developer/CommandLineTools
```

## 4. 使用官方方式安装 Rust

执行下面这条官方安装命令：

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
```

运行后通常会看到安装选项。初学者直接选择默认选项即可，一般输入：

```text
1
```

默认安装会帮你安装稳定版 Rust 工具链，这对初学者最合适。

## 5. 让安装结果立即生效

安装完成后，`cargo`、`rustc` 等命令通常位于：

```bash
$HOME/.cargo/bin
```

为了让当前终端立刻识别这些命令，执行：

```bash
source "$HOME/.cargo/env"
```

如果你不想执行 `source`，也可以直接关闭终端后重新打开。

## 6. 验证是否安装成功

先检查版本：

```bash
rustc --version
cargo --version
rustup --version
```

正常情况下，你会看到类似输出：

```bash
rustc 1.xx.x (...)
cargo 1.xx.x (...)
rustup 1.xx.x (...)
```

在 Apple Silicon 机器上，默认目标通常会是：

```bash
aarch64-apple-darwin
```

你可以用下面的命令确认：

```bash
rustc -vV
```

如果输出里包含 `host: aarch64-apple-darwin`，说明当前工具链已经识别到你的 ARM Mac 环境。

## 7. 用一个示例项目做最终验证

只看到版本号还不够，最好真正跑一次项目：

```bash
cargo new hello_rust
cd hello_rust
cargo run
```

第一次运行时，`cargo` 会完成编译。成功后你应该看到：

```text
Hello, world!
```

这一步成功，基本就说明你的 Rust 开发环境已经可以正常使用。

## 8. 如果你想少敲命令，可以直接运行这个脚本

下面这个脚本把“检查依赖、安装 Rust、加载环境、校验版本、创建示例项目”串在一起了。适合第一次搭环境时使用。

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "==> 检查 Apple 命令行开发工具"
if ! xcode-select -p >/dev/null 2>&1; then
  echo "未检测到 Command Line Tools，正在触发安装界面..."
  xcode-select --install
  echo "请先完成弹窗安装，然后重新运行本脚本。"
  exit 1
fi

echo "==> 安装 Rust（官方 rustup）"
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

echo "==> 加载当前 shell 环境"
source "$HOME/.cargo/env"

echo "==> 检查版本"
rustup --version
rustc --version
cargo --version
rustc -vV

WORKDIR="${HOME}/rust-quickstart"
echo "==> 创建示例项目: ${WORKDIR}"
rm -rf "$WORKDIR"
cargo new "$WORKDIR"
cd "$WORKDIR"
cargo run

echo "==> Rust 环境已准备完成"
```

使用方式：

1. 把脚本保存为 `setup-rust.sh`
2. 执行 `chmod +x setup-rust.sh`
3. 执行 `./setup-rust.sh`

注意：

- 这个脚本里用了 `-y`，表示默认接受 `rustup` 的默认安装配置。
- 脚本会删除并重建 `${HOME}/rust-quickstart` 目录，只建议在你确认目录无重要内容时使用。

## 9. 安装完成后建议再做两件事

安装常用组件：

```bash
rustup component add rustfmt clippy
```

升级到最新稳定版：

```bash
rustup update
```

说明：

- `rustfmt` 用来格式化代码。
- `clippy` 用来做静态检查，能帮助初学者尽早发现问题。

## 10. 常见问题

### 10.1 执行 `cargo --version` 提示 command not found

通常是当前终端还没有加载环境变量。先执行：

```bash
source "$HOME/.cargo/env"
```

如果还不行，检查下面的目录是否存在：

```bash
ls "$HOME/.cargo/bin"
```

### 10.2 安装时提示缺少编译工具

通常是 Apple 命令行开发工具没有装好。重新执行：

```bash
xcode-select -p >/dev/null 2>&1 || xcode-select --install
```

完成后重新安装 Rust。

### 10.3 版本正常，但项目编译失败

优先检查：

1. 当前网络是否正常。
2. 是否在公司网络、代理或镜像环境下。
3. Apple 命令行开发工具是否安装完整。

可以先重新确认：

```bash
rustc -vV
cargo -V
xcode-select -p
```

## 11. 如何卸载 Rust

如果你后面想彻底卸载，可以执行：

```bash
rustup self uninstall
```

这会移除通过 `rustup` 安装的 Rust 工具链和相关配置。

## 12. 参考资料

- Rust 官方安装页：https://www.rust-lang.org/tools/install
- Rustup 官方文档：https://rust-lang.github.io/rustup/
- Rust 官方文档首页：https://doc.rust-lang.org/
