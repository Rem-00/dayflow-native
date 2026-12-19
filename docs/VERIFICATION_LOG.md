# 验证记录

记录时间：2026-12-19（开发机为 Windows；CI 运行在 GitHub Actions macOS）

## 最新 CI：XcodeGen + xtool

运行：<https://github.com/Rem-00/dayflow-native/actions/runs/50467487994>  
提交：`ade35967ee68d0cf1cd0b6c83ff22357fdf743bb`（`main`）

| 步骤 | 结果 |
|---|---|
| Validate xtool SwiftPM package（`swift package describe`） | **通过** |
| 安装 XcodeGen / `xcodegen generate` | **通过** |
| `xcodebuild ... build`（iOS Simulator，unsigned） | **`BUILD SUCCEEDED`** |
| `xcodebuild ... test`（可用 iPhone 模拟器） | **`TEST SUCCEEDED`** |
| 测试计数 | **16 tests, 0 failures, 0 unexpected** |
| xtool-build：`xtool dev build` | **通过**；`Build complete!` |
| xtool 产物 | `Wrote to .../xtool/DayFlow.app`（未签名） |

测试分组：

- `BackupServiceTests`：2 个通过
- `DateTests`：7 个通过
- `ReminderPlannerTests`：5 个通过
- `TaskStatsTests`：2 个通过

xtool 构建日志明确编译了全部源文件，并链接 `DayFlow-App`；该步骤没有 Apple 登录、没有签名、没有安装设备。CI 同时有 Node.js 20 弃用提示和 macOS arm64 队列容量提示，均为非阻塞 annotation。

## 已执行（静态检查）

| 检查 | 方法 | 结果 |
|---|---|---|
| Swift 语法解析 | tree-sitter-swift，解析 17 个 `.swift` 文件 | 0 个语法错误 |
| XcodeGen 配置 | Python PyYAML 解析 `project.yml` | 通过；targets: DayFlow、DayFlowTests；scheme: DayFlow |
| xtool 配置 | Python PyYAML 解析 `xtool.yml` | 通过 |
| CI 配置 | Python PyYAML 解析 `.github/workflows/ios-ci.yml` | 通过 |
| xtool Info.plist | Python plistlib 解析 `Support/xtool-Info.plist` | 通过 |
| AppIcon | Pillow 检查 10 个 PNG 的尺寸和 RGB 模式 | 通过 |
| Python 辅助脚本 | `python -m py_compile Scripts/find-simulator.py` | 通过 |
| 项目文件数量 | 49 个文件（提交时） | 已核对 |

## 未验证（需要 Mac/真机/手工操作）

- 本地 Mac 上的 Xcode 打开与调试
- 模拟器逐页 UI 操作、空状态、任务 CRUD、导入导出流程
- iPhone 16 Pro Max / iOS 27.3 真机运行、签名、安装
- xtool 在 Windows/WSL 的本机 `xtool dev`、免费 Apple ID 签名和 USB 安装
- 实际通知弹窗、权限请求/拒绝、锁屏/后台触发、完成/删除后的取消
- 深色/最大字号/VoiceOver/小屏键盘验收
- App Store Connect / TestFlight 流程

## Windows 本机 xtool 前置状态

- 未安装可用的 WSL Linux 发行版（`wsl --status` 提示无已安装分发版）。
- 未下载 Xcode.xip。
- 未进行 Apple ID / 2FA 登录。
- 需要按 [XTOOL.md](XTOOL.md) 在桌面完成这些步骤后才能继续 `xtool dev`。

## 本地复现命令（Mac）

```bash
cd dayflow-native
xcodegen generate
xcodebuild -project DayFlow.xcodeproj -scheme DayFlow \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
xcrun simctl list devices available
xcodebuild -project DayFlow.xcodeproj -scheme DayFlow \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=<可用 iPhone>' \
  CODE_SIGNING_ALLOWED=NO test
```
