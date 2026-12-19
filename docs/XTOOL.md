# xtool 路线（Windows + WSL，无 Mac、免费 Apple ID）

## 现状

截至 2026-12-19：

- 工程已改成 xtool 可用的 SwiftPM 结构：根目录 `Package.swift`，代码在 `Sources/DayFlow/`，配置在 `xtool.yml`。
- **数据层已从 SwiftData 改为本地 JSON Store**：Linux 版 xtool 不支持 SwiftData 的专有宏（`SwiftDataMacros`，xtool issue #149），`@Model`/`@Query` 无法在 WSL 编译。功能和备份格式保持不变。
- WSL Ubuntu-24.04 已安装；Swift 6.4.4、usbmuxd、Xcode 27.1 组件、xtool 2.0.0-beta.4 均已就绪。
- **WSL 本机 `xtool-beta dev build` 已成功**，生成 `xtool/DayFlow.app`（未签名）。稳定版 xtool 1.25.1 搭配 Xcode 27.1 / Swift 6.4.4 时连最小 SwiftUI 工程都会崩溃，因此本机使用 2.0 beta。
- GitHub Actions 的 `xtool-build` job 已通过；XcodeGen + 测试 job 由 CI 持续验证。
- **仍未完成**：USBIPD 安装与 iPhone USB 透传、Apple ID 登录（`xtool-beta setup`）、真机签名安装和通知验收。
- Xcode.xip 位于 `D:\Xcode开发\Xcode_27.1.xip`（WSL 路径 `/mnt/d/Xcode开发/Xcode_27.1.xip`），已校验完整。

## 前置条件

已具备：

- WSL2 + Ubuntu-24.04（用户 `rem`）
- Swift 6.4.4（`/opt/swift-6.4.4`）
- usbmuxd + libimobiledevice-utils
- Xcode 27.1.xip（2,027,369,056 字节）
- xtool 2.0.0-beta.4，并已执行 `xtool-beta xcode install ... --slim`

仍缺：

1. **USB 透传**：Windows 安装 USBIPD，把 iPhone attach 到 WSL。
2. **iPhone**：数据线连接、信任电脑、开启开发者模式。
3. **Apple ID**：免费个人账号，用于 `xtool-beta setup` 的密码登录模式；免费签名通常 7 天过期。
   Apple ID 密码、2FA 只在用户本机终端输入。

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

### 4. 安装 xtool 2.0 beta

Xcode 27.1 / Swift 6.4.4 需要 xtool 2.0 beta；稳定版 1.25.1 在本机验证时会崩溃。示例：

```bash
curl -fL \
  "https://github.com/xtool-org/xtool/releases/download/2.0.0-beta.4/xtool-$(uname -m).AppImage" \
  -o xtool-beta.AppImage
chmod +x xtool-beta.AppImage
```

本机为了绕过 WSL 的 AppImage/FUSE 问题，使用解包后的 `AppRun` 包装为 `xtool-beta` 命令。安装完成后：

```bash
xtool-beta --version
xtool-beta xcode install /mnt/d/Xcode开发/Xcode_27.1.xip --slim
```

### 5. 下载 Xcode.xip

用浏览器登录 <https://developer.apple.com/download/all/?q=Xcode>，下载 xtool 文档指定的 Xcode.xip（当前为 Xcode 27.1）。记住保存路径，例如 `/mnt/c/Users/12073/Downloads/Xcode_27.1.xip`。

### 6. 一次性登录和 SDK 设置

```bash
xtool-beta setup
```

如果 Xcode 已经用 `xtool-beta xcode install` 装好，`setup` 只会继续做 Apple ID 登录。

选择：

- 免费 Apple ID：选 **1: Password**
- 付费开发者账号：可选 **0: API Key**

随后按提示输入 Apple ID、密码、2FA 和 Xcode.xip 路径。免费账号使用的是 Apple 私有接口，xtool 文档建议使用一次性 Apple ID。**密码、2FA、API Key 只在你的本机终端输入，不要发到聊天或写进仓库。**

### 7. 构建、签名并安装到 iPhone

连接 iPhone，解锁并信任电脑；在 iPhone 上启用开发者模式。然后：

```bash
cd /mnt/c/Users/12073/Documents/deepseek-harness/default-workspace/dayflow-native
xtool-beta dev
```

第一次运行可能需要在手机上点“信任”、打开开发者模式，或手动信任开发者证书（设置 → 通用 → VPN 与设备管理）。若首次配对后报错，按 xtool 文档重新运行 `xtool-beta dev`。

xtool 会自动注册设备、生成证书/App ID/描述文件并签名安装。免费账号的签名约 **7 天过期**；到期前重新运行 `xtool-beta dev` 即可重签。

## 限制

- WSL 中没有 iOS 模拟器；这条路线只能测真机，不能跑模拟器 UI。
- xtool 对免费账号会给 Bundle ID 加前缀（如 `XTL-...`）；第一版不依赖固定 Bundle ID。
- 免费 Apple ID 是 7 天签名；不能代替付费 TestFlight/App Store 分发。
- xtool 2.0 对 Xcode 工程的支持仍标为 Beta；本项目走的是 SwiftPM 源。
- **xtool 的 Linux 版尚不支持 SwiftData 宏**；本项目已改为 Codable + 本地 JSON。若重新引入 SwiftData，WSL xtool 会再次无法编译。
- 我们的 `Package.swift` 使用 Swift 5 语言模式，和现有 Xcode 目标的 Swift 5 设置一致，以避免 Swift 6 严格并发检查改变现状。

## 相关文件

- `Package.swift`
- `xtool.yml`
- `Support/xtool-Info.plist`
- `Sources/DayFlow/`
- 官方安装文档：<https://xtool.sh/documentation/xtool/installation-linux/>
- 官方仓库：<https://github.com/xtool-org/xtool>
