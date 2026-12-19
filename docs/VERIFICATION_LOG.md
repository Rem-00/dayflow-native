# 验证记录

记录时间：2026-12-19（开发机为 Windows；CI 运行在 GitHub Actions macOS）

## 最新 CI：XcodeGen + 测试 + xtool

运行：<https://github.com/Rem-00/dayflow-native/actions/runs/50491040015>

提交：`7287a38`（`refactor: replace SwiftData with local JSON store for xtool`）

| 步骤 | 结果 |
|---|---|
| Validate xtool SwiftPM package（`swift package describe`） | **通过** |
| 安装 XcodeGen / `xcodegen generate` | **通过** |
| `xcodebuild ... build`（iOS Simulator，unsigned） | **`BUILD SUCCEEDED`** |
| `xcodebuild ... test`（可用 iPhone 模拟器） | **`TEST SUCCEEDED`** |
| 测试计数 | **18 tests, 0 failures, 0 unexpected** |
| xtool-build：`xtool dev build`（macOS） | **通过**；产出未签名 `xtool/DayFlow.app` |

测试分组：

- `BackupServiceTests`：2 个通过
- `DateTests`：7 个通过
- `DayFlowStoreTests`：2 个通过（JSON 读写往返、备份合并去重）
- `ReminderPlannerTests`：5 个通过
- `TaskStatsTests`：2 个通过

## WSL 本机 xtool 验证

- WSL Ubuntu-24.04；Swift 6.4.4；usbmuxd active。
- Xcode.xip：`D:\Xcode开发\Xcode_27.1.xip`，2,027,369,056 字节；XAR 目录和实际大小一致。
- `xtool 1.25.1` 搭配该 Xcode/Swift 时，最小 SwiftUI 工程在 `swift-package` 阶段 signal 11；SwiftData 也因 `SwiftDataMacros` 缺失无法编译。
- 安装 `xtool 2.0.0-beta.4`；`xtool-beta xcode install ... --slim` 成功，列出 iPhoneOS 27.1 / Simulator 27.1 / MacOSX 27.0。
- 最小 SwiftUI 工程：`xtool-beta dev build` **通过**，生成 `Hello.app`。
- 日序移除 SwiftData 后：`xtool-beta dev build` **通过**，生成未签名 `xtool/DayFlow.app`。
- 这些是本机**未签名构建**验证；没有 Apple ID 登录、USBIPD/iPhone 透传、签名安装或真机启动验证。

## 迁移前静态检查（历史记录）

| 检查 | 方法 | 结果 |
|---|---|---|
| Swift 语法解析 | tree-sitter-swift，解析 17 个 `.swift` 文件 | 0 个语法错误 |
| XcodeGen 配置 | Python PyYAML 解析 `project.yml` | 通过 |
| xtool 配置 | Python PyYAML 解析 `xtool.yml` | 通过 |
| CI 配置 | Python PyYAML 解析 `.github/workflows/ios-ci.yml` | 通过 |
| xtool Info.plist | Python plistlib 解析 `Support/xtool-Info.plist` | 通过 |
| AppIcon | Pillow 检查 10 个 PNG 的尺寸和 RGB 模式 | 通过 |

## 未验证（需要真机/手工操作）

- Apple ID 登录（`xtool-beta setup`）与开发证书信任
- USBIPD 安装、iPhone USB 透传、`xtool-beta dev` 签名安装
- iPhone 16 Pro Max / iOS 27.3 真机运行
- 实际通知弹窗、权限请求/拒绝、锁屏/后台触发、完成/删除后的取消
- 模拟器逐页 UI、任务 CRUD、导入导出流程
- 深色/最大字号/VoiceOver/小屏键盘验收
- App Store Connect / TestFlight 流程

## 本地复现命令

WSL xtool beta（需先 `xtool-beta xcode install ... --slim` 并完成 Apple ID 登录）：

```bash
export PATH="/opt/swift-6.4.4/usr/bin:$PATH"
cd /mnt/c/Users/12073/Documents/deepseek-harness/default-workspace/dayflow-native
xtool-beta dev build
```

Mac 模拟器：

```bash
cd dayflow-native
xcodegen generate
xcodebuild -project DayFlow.xcodeproj -scheme DayFlow \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
xcodebuild -project DayFlow.xcodeproj -scheme DayFlow \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=<可用 iPhone>' \
  CODE_SIGNING_ALLOWED=NO test
```
