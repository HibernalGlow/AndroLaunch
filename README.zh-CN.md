# AndroLaunch — 适用于 macOS、Windows 和 Linux 的 Android 设备管理工具

<p align="center">
  <img src="https://github.com/user-attachments/assets/1da15d00-ab8a-4afb-8d26-fd23ae3a3cda" alt="AndroLaunch" width="150">
</p>

<p align="center">
  <a href="README.md">English</a> | 简体中文
</p>

**AndroLaunch** 基于 ADB 和 scrcpy，把 Android 设备和桌面端连起来。你可以通过原生的 macOS、Windows 和 KDE Plasma 界面完成投屏、应用管理和文件传输；需要调试时，开发者工具也随时可用，不会打扰日常操作。

## 🚀 核心功能一览

| 场景 | 可用功能 |
| :-- | :-- |
| 连接 | 检测 USB 设备、授权调试，以及通过二维码或配对码无线配对。 |
| 控制 | 启动设备应用、调整受支持的 Android 系统设置，以及管理已安装的 APK。 |
| 投屏 | 镜像屏幕或摄像头，按画质预设一键切换，需要时也可微调高级参数。 |
| 文件传输 | 浏览设备文件、上传和下载。Windows 端支持传输队列、实际进度估算、取消传输、冲突处理以及失败项重试。 |
| Windows 录屏与截图 | 保存 PNG 截图、复制到剪贴板，或录制 MP4 视频（带明确的停止与保存控制）。 |
| Windows 快捷入口 | 用 **Ctrl+K** 搜索操作，收藏常用应用/操作/命令，快速回到最近使用记录。 |
| macOS 连续性体验 | 按硬件序列号为每台手机保留唯一身份：配置跨 USB、Wi-Fi 和 Bonjour 跟随设备，多链路竞速与故障切换，休眠唤醒后自动重连。 |
| macOS 菜单栏面板 | 原生 Liquid Glass 菜单栏面板，集成 **应用 / 通知 / 存储 / 设备 / 设置** 五个标签页：实时 USB 与 Wi-Fi 配对、支持 Frame Mode 窗口的应用列表、手机状态、快捷工具与偏好设置，支持简体中文 / English 实时切换。 |
| 在 Mac 上接管手机 | 来电接听/拒接（尽力而为）、媒体播放控制、带快捷回复的通知操作、手机存储浏览、APK/APKS/APKM/XAPK 安装包解析与安装、摄像头预览以及触控板手势。 |
| AI 操作手机 | **Android Use**：内置本地 stdio MCP 服务，提供 15 个手机控制工具、操作日志与随时停止开关，支持 Codex、Claude Code、Cursor 等 MCP 客户端。 |
| 日常联动 | 按设备开启剪贴板共享（带伴侣端检测）、拖拽传文件、Android 通知镜像、Glance 桌面看板以及访达（Finder）**发送到 Android** 服务。 |
| 开发调试 | 直接打开 ADB Shell、Logcat、常用命令、多种重启模式以及可选的 Android 模拟器管理。 |

各平台能力存在差异；下文提到的 Windows 录屏、快捷入口与传输队列等特性，并不代表 macOS 或 KDE 端具有完全一致的实现。

## 🧪 验证 macOS 构建与测试

```bash
./scripts/verify-milestone.sh
```

该脚本会编译 macOS 应用、运行 Foundation 逻辑测试套件、构建 Android 伴侣端、将面板与平台快照渲染到 `build/`、启动一次应用，并通过 stdio 验证本地 MCP 服务。对应的独立脚本包括 `scripts/build-macos.sh`、`scripts/test-macos-logic.sh`、`scripts/render-hub-snapshots.sh`、`scripts/test-macos-brightness.sh` 与 `android/build.sh`。

其中，亮度控制与菜单拖拽交互可通过以下命令单独验证：

```bash
./scripts/test-macos-brightness.sh
```

## 🛠️ 安装与上手

AndroLaunch 需要 `adb` 与 Android 设备通信；如果要使用投屏功能，还需要 `scrcpy`。

### macOS 安装

需要 **macOS 15.3 (Sequoia) 或更高版本**。

**方式 A — Homebrew（推荐）**

```bash
brew install --cask aman-senpai/apps/androlaunch
```

该命令会把 `AndroLaunch.app` 安装到 `/Applications`，若缺少 `adb` 和 `scrcpy` 也会自动补全。

建议始终使用带 tap 前缀的完整名称。添加 tap（`brew tap aman-senpai/apps`）后虽然也能运行简写的 `brew install --cask androlaunch`，但如果本地还保留着旧名称的 tap，会触发 *"Cask androlaunch exists in multiple taps"* 报错，此时执行 `brew untap aman-senpai/tap` 即可。

Homebrew 5+ 首次使用第三方 tap 时会要求确认信任：按提示确认，或运行 `brew trust aman-senpai/apps`（脚本与 CI 环境需要）。

> **说明**：应用采用 ad-hoc 签名（未经过 Apple 公证），首次打开时 macOS 可能会拦截。可在 `/Applications` 中右键 AndroLaunch → **打开**，或执行 `xattr -dr com.apple.quarantine /Applications/AndroLaunch.app`。

**方式 B — 手动下载**

1. **启动**：下载 [macOS v0.3.9 构建版本](https://github.com/aman-senpai/AndroLaunch/releases/download/v0.3.9/v0.3.9-macos.zip)，将 `AndroLaunch.app` 拖入「应用程序」并运行。这是目前最新的已发布 macOS 二进制包；v0.4.0 及本地分支包含了 macOS 源码改进（如中文本地化、面板亮度调节、多格式安装包解析等），尚未重新打包发布。

2. **引导向导**：首次启动时，AndroLaunch 会通过交互式引导窗口带你完成依赖检查：
   - 自动检测已安装的 ADB 与 scrcpy
   - 一键通过 **Homebrew 安装** 缺失依赖
   - 实时显示安装进度
   - 也支持先跳过，后续在设置里再配置

   > **说明**：完整功能需要 scrcpy v4.0+。

3. **命令行手动安装**（可选）：习惯自己装的话，可以直接跑：
   ```bash
   brew install --cask android-platform-tools
   brew install scrcpy
   ```

### Windows 安装

1. **安装 AndroLaunch 0.4.0**：运行 [Windows x64 安装包](https://github.com/aman-senpai/AndroLaunch/releases/download/v0.4.0/AndroLaunch-0.4.0-windows-x64-setup.exe)（无需管理员权限），或解压完整的 [绿色版 ZIP](https://github.com/aman-senpai/AndroLaunch/releases/download/v0.4.0/v0.4.0-windows.zip) 后运行 `AndroLaunch/AndroLaunch.WinUI.exe`（注意保持同目录伴侣文件完整）。
2. **打开 Setup** 检测 ADB 与 scrcpy。缺失依赖可通过内置的 **winget** 按钮安装，或使用页面提供的官方下载链接；同时支持检测 Scoop 和 Chocolatey 安装的工具。
3. **连接设备**：按后文的 USB 调试步骤连接手机后刷新 Setup。未授权（Unauthorized）或离线（Offline）设备会给出恢复指引。完成引导需要一台已授权设备，也可以显式选择 **Skip for now**。
4. **使用 scrcpy 4.0+ 投屏**：Setup 会校验实际可执行文件的版本（包括自定义覆盖路径）。即使没有 scrcpy 或版本不符，常规的 ADB 应用与文件管理依然可用。

Windows 版基于 **WinUI 3** 构建：原生导航、菜单、对话框、系统浅色/深色主题自适应以及 Mica 背景材质。包含设备控制、投屏配置、应用管理与 APK 安装/导出、文件浏览器、Android 模拟器管理、二维码/手动无线配对、常用命令、偏好设置和依赖引导。仅 AVD 模拟器管理需要 Android SDK 命令行工具和 emulator，可在设置中配置路径。原生 Windows 标题栏会随系统应用模式同步切换浅色/深色。

Windows 10 (1809+) / Windows 11 x64 包已内置 .NET 与 Windows App SDK，无需额外安装运行时。系统托盘图标与 macOS 菜单栏采用同一款单色 Android 标识（内置浅色/深色变体）。Windows 初期可能会将其收进**隐藏的图标**，可手动拖到任务栏固定。关闭主窗口后 AndroLaunch 会保留在托盘运行，右键选择 **Exit** 才会彻底退出。

[发布说明](https://github.com/aman-senpai/AndroLaunch/releases/tag/v0.4.0) · [SHA-256 校验文件](https://github.com/aman-senpai/AndroLaunch/releases/download/v0.4.0/SHA256SUMS.txt)

在 PowerShell 中校验下载文件可执行 `Get-FileHash .\AndroLaunch-0.4.0-windows-x64-setup.exe -Algorithm SHA256`（或替换为 ZIP 文件名），并与 `SHA256SUMS.txt` 对比。

#### Windows 0.4.0 工作流特性

- **设备页**：投屏、应用、文件和录制入口保持置顶；快捷设置、后台剪贴板桥接、摄像头配置以及开发/电源操作按需展开。未授权或离线设备会禁用设备操作；同一型号的多台手机会按各自 ADB 序列号独立区分。
- **投屏预设**：提供 Balanced（均衡）、Best quality（高画质）、Low bandwidth（低带宽）和 Presentation（演示）预设，并明确说明画质与带宽权衡；预设和自定义投屏/摄像头参数按设备保存，手动修改后自动切换为 Custom。
- **文件传输**：通过传输队列上传文件/文件夹或下载选中项。目标已存在时会询问 **覆盖（Overwrite）**、**跳过（Skip）** 或 **重命名（Rename）**。传输先写入目标旁的暂存区再提交；取消操作会保留已完成项并清理未完成的暂存数据（若清理失败会提示残留路径）。
- **文件夹覆盖为替换而非合并**。拒绝包含符号链接的上传源或下载目录树。仅重试失败项不会重复执行已成功、跳过或取消的条目。进度优先显示实测字节/速率/ETA，回退至 adb 百分比或不确定状态；支持 **在文件夹中显示（Show in folder）**。
- **屏幕录制与截图**：支持自定义保存目录和文件名前缀，并通过时间戳与唯一后缀避免重名。截图保存为 PNG，可直接复制或打开；录屏会启动 scrcpy 窗口并保存为 MP4，点击 **Stop and save recording** 或关闭录屏窗口即可完成封装（保存前请勿拔线，受保护内容可能无法录制，录屏不会开启剪贴板共享）。
- **快捷操作**：**Ctrl+K** 可搜索页面导航、当前设备操作、常用命令与收藏应用；勾选 **Include installed apps** 可搜索全部已安装应用。收藏与最近记录保存在本地。多设备连接时需先选定目标设备。
- **快捷键**：**Ctrl+1/2/3** 切换设备/应用/文件页；**Ctrl+M** 投屏当前已授权设备；**Ctrl+Shift+S** 打开录屏与截图页；**Ctrl+F** 在应用页聚焦搜索框。
- **设置**：Android SDK/模拟器路径和手动工具路径覆盖默认折叠；管理真机无需安装 SDK。

**在 Windows 上自行构建**：需安装 .NET 8 SDK、Visual Studio 的 Windows App SDK/WinUI 构建组件以及 Inno Setup 6，然后运行：

```powershell
dotnet build windows/AndroLaunch.WinUI/AndroLaunch.WinUI.csproj -c Release
./scripts/publish-windows.ps1 -Iscc 'C:/Program Files (x86)/Inno Setup 6/ISCC.exe'
```

构建产物按版本号输出在 `build/windows/v<version>/` 下：未打包的 `AndroLaunch/` 目录、便携版 ZIP 以及单用户安装包。发布脚本会自动读取项目版本号，且不会覆盖已存在的发布目录。

Windows 发布包目前未进行代码签名，启动时可能会触发 Windows SmartScreen 提示。

### Linux 安装（KDE Plasma 6）

一条命令即可安装依赖、`androlaunch` CLI 与 Plasma 面板微件，并自动将微件添加到面板：

```bash
curl -fsSL https://raw.githubusercontent.com/aman-senpai/AndroLaunch/master/install.sh | bash
```

系统要求：KDE Plasma 6（`plasma-workspace`）。若缺少 `android-tools`（adb）、`scrcpy` 和 `python3`，脚本会调用系统包管理器（`dnf`、`apt-get`、`pacman`、`zypper`、`apk`）自动安装。对于仓库中未收录 scrcpy 的发行版（如 Fedora 44 及 RPM Fusion），安装脚本会从 [scrcpy releases](https://github.com/Genymobile/scrcpy/releases) 下载静态 **x86_64** 构建到 `~/.local/share/scrcpy`（对照 `SHA256SUMS.txt` 校验，并在 `~/.local/bin/scrcpy` 创建包装脚本）；由于上游未提供 Linux aarch64 预编译包，ARM64 环境下需手动安装 scrcpy。所有组件均安装在用户目录：后端位于 `~/.local/bin/androlaunch`，微件位于 `~/.local/share/plasma/plasmoids/org.androlaunch.plasma`。使用 `--uninstall` 可卸载。

**Linux 端特性**：
- 原生面板（菜单栏）微件：设备/电量状态、带标签页的弹出面板（快捷开关、投屏、应用管理、文件浏览、无线配对、ADB Shell 与 AVD 控制）
- 支持二维码或 6 位配对码进行无线配对
- 完整 CLI（`androlaunch devices|state|mirror|toggle|apps|files|shell|...`）

详见 [`kde/README.md`](kde/README.md) 中的详细说明、CLI 参考与排查指南。

### 配置 Android 设备

1. 在手机上打开 **设置 → 关于手机**，连续点击 **版本号** 七次开启开发者选项（不同厂商路径略有差异）。
2. 在开发者选项中开启 **USB 调试**。使用支持数据传输的 USB 线连接电脑，解锁手机并允许电脑的 RSA 调试授权弹窗。
3. 在 AndroLaunch 中刷新设备列表。若未出现授权弹窗，可重新插拔数据线；必要时撤销 USB 调试授权后重试。
4. Android 11+ 使用无线调试时，请确保手机与电脑处于同一受信任局域网，使用 **无线配对**，并填写配对界面显示的配对端口与配对码（注意不是外层的连接端口）。

ADB 拥有极高的设备控制权限，请仅对信任的电脑授权，不用时及时关闭调试。部分系统设置会受手机厂商或 Android 版本限制，无法生效的操作建议直接在手机上调整。

-----

## ✨ 功能详解

### 📱 设备与系统管理

直接从 Mac 菜单栏或面板管理手机核心功能：

- **实时设备列表**：查看所有已连接的 Android 设备及其状态（如 *已连接*、*未授权*）。
- **快捷开关**：一键切换 Wi-Fi、蓝牙、移动数据、定位等系统设置。
- **电源控制**：快速将设备 **重启** 到系统、Bootloader 或 Recovery 模式。
- **音量与亮度调节**：无需拿起手机即可滑块调节设备音量与屏幕亮度。macOS 端新增 `DeviceBrightness` 与 `BrightnessMenuItemView`，支持读取硬件背光上限与自动亮度状态，在菜单栏和面板顶部（☀️ 图标）提供流畅的实时拖拽调节，并能在读取受限时给出估算范围或异常状态提示。

### 🔌 无缝连接

- **自动发现工具**：自动从 Homebrew、Android Studio 等常见路径查找 ADB 并托管守护进程。
- **无线配对**：通过 Android 无线调试的二维码或配对码流程快速配对。
- **ADB Shell**：一键为当前选中的设备打开独立终端执行 ADB 命令。

### 📂 应用控制与安装包安装

轻松管理手机上的应用与安装包：

- **应用列表与搜索**：按名称或包名快速检索已安装应用。
- **快速启动**：在菜单或面板中直接打开任意应用。
- **独立应用窗口（Frame Mode）**：在 Android 14+ 上通过 scrcpy 虚拟显示器将单个应用打开为可调整大小的 Mac 独立窗口；Android 12–13 会自动改为在前台镜像屏幕中打开，避免系统 SystemUI 在虚拟显示器上崩溃锁屏。
- **应用卸载与清除数据**：确认目标后卸载应用，或彻底清除本地数据（清除数据不可撤销）。
- **多格式安装包解析与安装**：支持选择或拖拽 `APK`、`APKS`、`APKM`、`XAPK` 安装包到设备。macOS 端新增 `Packages` 模块，可自动定位 `aapt2` 读取包名、版本号、最低/目标 SDK 与权限信息，并在解压安装前校验压缩包相对路径，防止路径穿越风险。

### 🖥️ 全屏投屏（基于 Scrcpy）

支持丰富参数的 Android 屏幕镜像：

- **完整镜像**：启动独立窗口实时显示设备屏幕。
- **无边框模式**：提供更干净、融入桌面的无边框观感。
- **摄像头镜像**：在独立窗口中预览手机前/后置摄像头，支持自定义帧率与分辨率。
- **音频转发**：选择是否将手机音频同步转发到 Mac。
- **画质预设与高级参数**：优先选择结果预设，需要时再调整分辨率、帧率与码率。
- **虚拟显示器与窗口行为**：支持无边框展示、宽高比控制以及按系统版本适配的虚拟显示器尺寸。

具体高级参数因平台和 scrcpy 版本而异，成功启动也依赖设备授权、编码器及摄像头权限。

### 🔗 连续性层（macOS）

macOS 端将同一部手机视为一台设备，而不是各自孤立的 ADB 传输通道：

- **单设备单身份**：偏好设置、投屏预设与剪贴板授权均按硬件序列号保存。拔掉 USB 改用 Wi-Fi 重连后，设备配置依然保留；首次启动会自动迁移旧版 v0.3/v0.4 偏好。
- **多链路竞速与故障转移**：记住设备出现过的所有连接方式——USB、Bonjour 服务名、记忆中的局域网 IP 或手动添加的地址（Tailscale、ZeroTier、SSH 端口转发）——并在无线链路间竞速重连，优先级为 USB → Bonjour → 记忆 IP。拔线或切网时自动切换不断连，9 秒存在性检测会在睡眠唤醒或短暂断网后自动恢复（用户主动断开时不会强行重连）。
- **剪贴板联动**：Android → Mac 尽量复用已打开的投屏会话，否则维护单个后台会话；Mac → Android 通过真实剪贴板变更事件触发（而非轮询文本），经由自带的第一方伴侣应用 **AndroLaunch Comp** 投递。在剪贴板菜单点击 **安装 AndroLaunch Comp** 即可通过 ADB 安装，无需任何第三方应用或 Play 商店。AndroLaunch Comp 采用 Jetpack Compose + Material 3 打造（支持 Material You 动态取色与深浅色），通过 `adb forward` 后的本地回环 socket 提供剪贴板写入、通知解析以及来电状态感知（悬浮横幅与状态栏菜单支持接听/拒接，通话音频保留在手机端）。v5 协议还支持通知快捷操作与内联回复、媒体控制、响铃找手机、存储空间信息、剪贴板图片、真实应用图标以及存储权限握手。详见 [`android/README.md`](android/README.md)。
- **拖拽传文件**：直接拖文件到文件浏览器、在设备菜单点击 **发送文件到设备…**，或在访达（Finder）中使用 **服务 → 发送到 Android**，支持逐文件队列传输与完成通知。
- **通知镜像**：按设备开启后可在 macOS 通知中心接收 Android 通知，点击可直接打开手机对应应用。银行、密码管理器、验证器与邮件等敏感应用默认隐藏，无可读正文的通知不会镜像。

连续性层的设计与文件结构详见 [`docs/continuity-architecture.md`](docs/continuity-architecture.md)。

### ✨ 菜单栏仪表盘与本地化（macOS）

菜单栏是唯一的主交互入口：左键点击状态栏图标打开悬浮 **Liquid Glass 仪表盘**，右键打开经典菜单。正常启动应用（非登录自启且非命令行参数启动）或点击 Dock 图标重新打开时，会自动弹出仪表盘（若仍处于引导阶段则前置引导窗口）。仪表盘由五个标签页组成——**应用 / 通知 / 存储 / 设备 / 设置**——不再额外弹出独立主窗口：

- **中文本地化与实时语言切换**：macOS 端内置 `zh-Hans` 简体中文资源，默认使用简体中文界面，涵盖菜单栏、快捷操作、仪表盘标签页、设备状态与亮度提示；可在顶部设备切换菜单中随时在 **简体中文 / English** 之间切换，同时也能在该菜单中切换多台已连接设备或刷新列表。
- **设备（Device）**：USB 卡片实时展示设备状态、Android 版本、电量与传输方式；Wi-Fi 卡片提供四种连接方式——**二维码**（应用生成，手机无线调试扫码）、**配对码**（Bonjour 发现 + `adb pair`）、**IP 地址**（校验 IPv4 / 方括号 IPv6 + `adb connect`）以及 **伴侣应用**（通过 ADB 安装 AndroLaunch Comp）；此外还提供“在此 Mac 上”模拟器管理入口。
- **应用（Apps）**：搜索可启动应用、置顶常用应用、安装包检查与安装（APK/APKS/APKM/XAPK）、拖拽文件到面板即传、在 Android 14+ 上以 **Frame Mode** 独立窗口打开应用（低版本系统提供清晰的回退说明），以及桌面快捷方式与 Spotlight 索引。
- **通知（Notifications）**：按显示中 / 已隐藏 / **最近取消** 分组展示真实应用图标与发件人/主题排版，支持删除、标为已读、内联回复与打开，且直接轮询伴侣端（即使 macOS 系统横幅关闭也能工作）。
- **存储（Storage）**：文件管理配合内联 **存储分析（Storage Analytics）** 圆环图，展示内部存储与 SD 卡的应用/用户文件/系统占比、目录钻取及大文件列表；当 Android 限制文件夹访问时提供一键授权引导。点击 **挂载 / 打开** 会在 `~/Library/Application Support/AndroLaunch/Finder` 生成本地 **Finder 镜像**（并在 `~/AndroLaunch` 创建边栏快捷方式）并在访达中打开。
- **设置（Settings）**：融合模式（Frame Mode、Spotlight 搜索、在 Mac 上打开链接、Handoff）、硬件支持（手机摄像头预览与摄像头扩展状态、触控板手势、Glance 桌面看板）、**AI → Android Use**（MCP 命令、活动日志、停止服务）、设备/通知/剪贴板开关、存储、开机自启与关于页面。
- **顶部工具栏与工具抽屉（Tools）**：面板顶部新增 **屏幕亮度** 快捷按钮（☀️），Tools 抽屉集中收纳镜像控制面板（Mirror Controls：音频转发、置顶 Pin、熄屏控制、剪贴板、截图存桌面、录屏存影片、Mac 键盘映射、Frame 切换及返回/主页/最近任务）、存储分析、Finder 镜像、复制剪贴板到 Android、蓝牙开关、摄像头、命令、AVD 与 Wi-Fi 配对。面板整体隐藏滚动条，并自动适配浅色与深色外观（macOS 26+ 原生 Liquid Glass，旧版本采用 Thin Material 回退）。

摄像头扩展还提供**本地自签名测试通道**：运行 `scripts/install-local-camera-extension.sh Release` 可编译、自签名并嵌入 CMIO 系统扩展后安装到 `/Applications`，输出 720p 测试画面供 FaceTime / Zoom / QuickTime 选用 **AndroLaunch Camera**（详见 [`docs/camera-extension-local-signing.md`](docs/camera-extension-local-signing.md)；自签名系统扩展需执行一次 `csrutil enable --without kext --without debug` 与 `sudo systemextensionsctl developer on`）。

应用图标采用**真实启动器图标**：伴侣端（`v5`）为可启动应用提供 96×96 PNG 图标并缓存在 `~/Library/Application Support/AndroLaunch/AppIcons`，未安装伴侣端时自动回退为 SF Symbols。通过 ADB 安装伴侣端时会自动预授权通知、媒体/存储和通知监听权限，电话/通话权限则在伴侣端界面按需手动授予。

**已知限制**：无云端中继服务（远程请通过局域网或 VPN 的 `adb connect` 连接）、Mac 端不支持接听蜂窝通话音频，且未签名构建不包含已签名的系统扩展 target（CMIO 摄像头、File Provider、Quick Look、Share）；当前通过摄像头预览、Finder 镜像、访达服务以及「复制到 Android」服务作为可用替代方案。相关规划见 [`docs/feature-expansion-plan.md`](docs/feature-expansion-plan.md)。

### 剪贴板共享说明

**投屏会话转发**由 scrcpy 负责，仅在投屏窗口运行期间生效，与后台剪贴板桥接相互独立。

- **Windows**：可选的**后台剪贴板桥接**会在开启 PC → Android 同步前检查第三方 [ADB Clipboard 应用](https://play.google.com/store/apps/details?id=ch.pete.adbclipboard)；界面上的开启状态仅表示已请求开启，不代表后台进程健康或每条都已送达。不需要时请显式暂停。
- **macOS**：可在剪贴板区域或设备配置子菜单中按设备开启 **共享剪贴板**。
- **KDE**：通过伴侣端提供显式的 **发送桌面文本** 与 **读取上次 Android 导出** 操作；受 Android 系统限制，读取导出并非实时同步，可能需要先点开伴侣端。

剪贴板可能包含密码等敏感信息，请仅对信任的设备开启共享。

-----

## 📸 界面截图

<p>
  <img src="https://github.com/user-attachments/assets/542a6e2b-d7f3-450b-89a3-cd5e110a765e" width="48%" />
  <img alt="menu" src="https://github.com/user-attachments/assets/5d19767c-a3fe-4790-935f-6de1f6fd462f" width="20%"/>
  <img alt="Device menu" src="https://github.com/user-attachments/assets/6de31106-9c8a-4594-b929-c131dc12c584" width="18%" />
  <img src="https://github.com/user-attachments/assets/679d98b6-05d9-4802-a987-4afe14720e22" width="18%" />
  <img alt="" src="https://github.com/user-attachments/assets/33a38462-e46e-4afc-886d-32cdefe4f2b3" width="18%"/>
  <img alt="" src="https://github.com/user-attachments/assets/6aed1028-4f55-4a5c-bea0-19e30b1b0419" width="18%"/>
  <img alt="Manage Commands" src="https://github.com/user-attachments/assets/6390befe-24b6-4fa7-8409-99fe612f72a6" width="25%"/>
</p>

## 开源协议 📄

本项目基于 **GNU Affero General Public License v3.0 (AGPLv3)** 协议开源，详见 [LICENSE](LICENSE)。

-----

**由 [scrcpy](https://github.com/Genymobile/scrcpy) 强力驱动**

<a href="https://github.com/Genymobile/scrcpy"><img src="https://raw.githubusercontent.com/Genymobile/scrcpy/master/app/data/scrcpy.png" alt="scrcpy" width="32" height="32"></a>
