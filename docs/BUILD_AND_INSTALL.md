# 构建与安装（日序原生 iPhone App）

## 0. 当前真实状态

- 当前开发机：Windows；没有 Mac、Xcode 或付费 Apple 开发者账号。
- 因此**不能**在这台机器上运行 iOS 模拟器；真机签名和安装需要走 WSL xtool。WSL 未签名构建已完成。
- 已交付：SwiftUI + 本地 JSON Store 源码、`project.yml`、单元测试、GitHub Actions 工作流、应用图标和文档。
- **CI 已验证**：GitHub Actions（macos-15）已执行 `xcodegen generate`、模拟器编译和 18 个单元测试，全部通过（run 50491040015）；同一运行的 `xtool-build` 也通过，产出未签名的 `xtool/DayFlow.app`。
- **无 Mac 免费 xtool 路线**：WSL、Swift 6.4.4、usbmuxd、Xcode 27.1 组件、xtool 2.0 beta 已就绪，本机 `xtool-beta dev build` 也已通过。还差 USBIPD/iPhone 透传、Apple ID 登录和真机签名；详见 [XTOOL.md](XTOOL.md)。
- **尚未验证**：模拟器逐页 UI、真机安装、实际通知弹窗、通知权限交互、深色/大字号/VoiceOver 截图。
- 当前部署目标：**iOS 18.0**；你的设备是 iPhone 16 Pro Max、iOS 27.3。需要的 Xcode 必须包含 iOS 18 SDK（Xcode 16 或更高稳定版；以你 Mac 上可用版本为准）。

## 1. 工程由 XcodeGen 生成

不手动维护 `.xcodeproj`，Source of truth 是 `project.yml`：

```bash
# 在 Mac 上，先安装 XcodeGen（Homebrew）
brew install xcodegen

cd dayflow-native
xcodegen generate
open DayFlow.xcodeproj
```

如果 Homebrew 不可用，也可以从 XcodeGen 官方发布页获取稳定版。生成后如果 `xcodegen generate` 报错，把完整日志保留；先解决 `project.yml`，不要手改 `.xcodeproj` 后再提交。

## 2. GitHub Actions 模拟器构建（无需签名）

`.github/workflows/ios-ci.yml` 会在 `macos-15` runner 上：

1. 安装 XcodeGen；
2. `xcodegen generate`；
3. 编译 iOS Simulator 版本（`CODE_SIGNING_ALLOWED=NO`）；
4. 选择一个当前可用的 iPhone 模拟器并运行单元测试。

使用步骤：把 `dayflow-native` 推到一个 GitHub 仓库，打开 Actions → iOS CI → 手动运行或 push 触发。CI 日志在 Actions 的运行页面。

- 本仓库已推送并触发：<https://github.com/Rem-00/dayflow-native/actions/runs/50491040015>（`BUILD SUCCEEDED`、18 tests / 0 failures、`TEST SUCCEEDED`）。
- CI 只能证明编译/测试，不能替代 Apple 签名和真机安装。
- 如果 runner 上没有 iOS 18 SDK 或没有 iPhone 模拟器，先看 `xcodebuild -version`、`xcrun simctl list devices available` 的输出，再调整 runner/Xcode 或部署目标；不要为了过 CI 删测试。

本机（Mac）也可以复现 CI：

```bash
cd dayflow-native
xcodegen generate
xcodebuild -project DayFlow.xcodeproj -scheme DayFlow \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build

# 查可用模拟器，不要硬编码不存在的型号
xcrun simctl list devices available
```

## 3. Mac 上从零到真机（免费 Apple ID）

1. 先确认真实状态和备份：如果你之后有数据，先在设置页导出 JSON 备份。
2. Mac 安装当前稳定版 Xcode（需要 iOS 18 SDK；安装后在 Xcode → Settings → Accounts 登录 Apple ID）。
3. 安装 XcodeGen 并生成工程：`brew install xcodegen`、`cd dayflow-native`、`xcodegen generate`。
4. 打开 `DayFlow.xcodeproj`，选择 `DayFlow` target → Signing & Capabilities：
   - 选择你的 Personal Team；
   - 如 Bundle ID 被占用，改成唯一值（例如 `com.personal.dayflow.<你的后缀>`）。
   - 团队留空无法安装到真机；不要把 Team ID、密码或证书写进仓库或发给助手。
5. 用数据线连接 iPhone；解锁并信任电脑；在 Xcode 选择该设备。
   - iOS 16 及以后通常需要：设置 → 隐私与安全性 → 开发者模式 → 打开并重启；首次运行后到 设置 → 通用 → VPN 与设备管理 信任开发者。
6. 点击 Run。如果弹出本地通知权限，按你的意愿选择；拒绝后可在设置页或系统设置中重新开启。
7. 免费 Personal Team 的签名通常 **7 天过期**：到期前先导出备份，再重新用 Xcode Run（重签）；过期后 App 可能无法打开。

## 4. 付费账号与 TestFlight（可选）

- 个人自用不强制购买 Apple Developer Program；当前只是个人安装，不需要 App Store 上架材料。
- 付费账号（Apple 官网当前价格为准）可得到更长有效期（通常约 1 年）和 TestFlight 分发能力；TestFlight 每个构建通常 90 天过期。
- 个人自用不推荐通过 App Store 上架解决安装问题。

## 5. 数据风险与备份

- 卸载 App、删除重装、改 Bundle ID 或改 Team，可能导致本地数据丢失；重新签名一般不会删除数据，但操作前仍应先导出 JSON 备份。
- 本地数据只保存在手机容器内，不上传、不联网；App 不包含账号或云同步。
- 备份 JSON 由你保管；在 Mac 上可用文本编辑器检查，但不要上传到公开仓库。
- 当前第一版**不迁移**现有日序 PWA 数据；需要迁移时先提供 PWA 导出字段和样本，做映射与回归测试后再做。

## 6. 当前未验证与下一步

- [x] CI 安装 XcodeGen 并生成 Xcode 工程；
- [x] CI 模拟器编译通过；
- [x] 5 个单元测试文件（Date/Reminder/Backup/Stats/Store）共 18 个测试通过；
- [ ] 模拟器逐页 UI 验收；
- [ ] iPhone 16 Pro Max / iOS 27.3 真机运行；
- [ ] 本地通知权限、测试提醒、完成/删除后的取消、提前 5 分钟触发；
- [ ] 深色、最大 Dynamic Type、VoiceOver、小屏/安全区/键盘；
- [ ] JSON 导出/导入往返与非法文件回滚（单测已覆盖备份逻辑，UI 未验收）；
- [ ] 最终安装步骤验证。

当前结论：**CI 编译与 18 个单元测试已通过，WSL xtool beta 未签名构建也已通过；真机签名安装、UI 和通知实测尚未验证，不能声称已经能装到 iPhone。**
