# xtool 路线（Windows + WSL，无 Mac、免费 Apple ID）

## 现状

- 工程已改成 xtool 可用的 SwiftPM 结构：根目录 `Package.swift`，代码在 `Sources/DayFlow/`，配置在 `xtool.yml`。
- GitHub Actions 的 `xtool-build` job 已在 `macos-15` 上实际运行并通过：`xtool dev build` 输出 `Build complete!` 和 `Wrote to .../xtool/DayFlow.app`。
- 这是**未签名构建**，没有使用 Apple ID，也没有连接 iPhone。
- 原有 XcodeGen + 模拟器 + 16 个单元测试的 CI 仍然通过。
- 当前 Windows 开发机**还没有可用的 WSL 发行版**，未下载 Xcode.xip，也没有进行 Apple ID 登录；所以还没装机。

## 前置条件（这台电脑目前缺这些）

1. **WSL2 + Ubuntu**：当前 `wsl --status` 显示没有已安装的 Linux 发行版。
2. **USB 透传**：WSL 要访问 iPhone，需要 USBIPD，或文档提到的 iTunes 中继方案。
3. **Swift 6.4**（Linux 工具链）。
4. **usbmuxd**（和可选的 `libimobiledevice-utils`）。
5. **Xcode.xip**（xtool 文档当前写 Xcode 27.1）：从 Apple Developer 下载页登录后下载。文件很大，需预留磁盘。
6. **xtool AppImage**。
7. **一个 Apple ID**：免费个人账号即可使用 xtool 的密码登录模式；免费签名通常 7 天过期。

## 安装步骤

### 1. 安装 WSL（需要管理员 PowerShell，可能需要重启）

在 Windows 上以管理员身份打开 PowerShell：

```powershell
wsl --install -d Ubuntu
```

重启后创建 Ubuntu 用户名/密码。然后确认：

```powershell
wsl -l -v
```

### 2. 在 Ubuntu 中安装依赖

按 <https://swift.org/install/linux> 安装 **Swift 6.4**，然后：

```bash
swift --version
sudo apt-get update
sudo apt-get install -y usbmuxd libimobiledevice-utils
usbmuxd --help
```

### 3. 配置 USB 透传

按微软文档安装 USBIPD 并绑定/连接 iPhone 到 WSL：<https://learn.microsoft.com/windows/wsl/connect-usb>。

如果遇到 `Error: AFCClient.Error.muxError`，可参考 xtool issue #19 中的 iTunes 中继方案：  
<https://github.com/xtool-org/xtool/issues/19#issuecomment-2898986718>

### 4. 安装 xtool

在 Ubuntu 中执行：

```bash
curl -fL \
  "https://github.com/xtool-org/xtool/releases/latest/download/xtool-$(uname -m).AppImage" \
  -o xtool
chmod +x xtool
sudo mv xtool /usr/local/bin/
xtool --help
```

### 5. 下载 Xcode.xip

用浏览器登录 <https://developer.apple.com/download/all/?q=Xcode>，下载 xtool 文档指定的 Xcode.xip（当前为 Xcode 27.1）。记住保存路径，例如 `/mnt/c/Users/12073/Downloads/Xcode_27.1.xip`。

### 6. 一次性登录和 SDK 设置

```bash
xtool setup
```

选择：

- 免费 Apple ID：选 **1: Password**
- 付费开发者账号：可选 **0: API Key**

随后按提示输入 Apple ID、密码、2FA 和 Xcode.xip 路径。免费账号使用的是 Apple 私有接口，xtool 文档建议使用一次性 Apple ID。**密码、2FA、API Key 只在你的本机终端输入，不要发到聊天或写进仓库。**

### 7. 构建、签名并安装到 iPhone

连接 iPhone，解锁并信任电脑；在 iPhone 上启用开发者模式。然后：

```bash
cd /mnt/c/Users/12073/Documents/deepseek-harness/default-workspace/dayflow-native
xtool dev
```

第一次运行可能需要在手机上点“信任”、打开开发者模式，或手动信任开发者证书（设置 → 通用 → VPN 与设备管理）。若首次配对后报错，按 xtool 文档重新运行 `xtool dev`。

xtool 会自动注册设备、生成证书/App ID/描述文件并签名安装。免费账号的签名约 **7 天过期**；到期前重新运行 `xtool dev` 即可重签。

## 限制

- WSL 中没有 iOS 模拟器；这条路线只能测真机，不能跑模拟器 UI。
- xtool 对免费账号会给 Bundle ID 加前缀（如 `XTL-...`）；第一版不依赖固定 Bundle ID。
- 免费 Apple ID 是 7 天签名；不能代替付费 TestFlight/App Store 分发。
- xtool 2.0 对 Xcode 工程的支持仍标为 Beta；本项目走的是它文档中的 SwiftPM 稳定路线。
- 我们的 `Package.swift` 使用 Swift 5 语言模式，和现有 Xcode 目标的 Swift 5 设置一致，以避免 Swift 6 严格并发检查改变现状。

## 相关文件

- `Package.swift`
- `xtool.yml`
- `Support/xtool-Info.plist`
- `Sources/DayFlow/`
- 官方安装文档：<https://xtool.sh/documentation/xtool/installation-linux/>
- 官方仓库：<https://github.com/xtool-org/xtool>
