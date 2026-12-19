# 验证记录

记录时间：2026-12-19（开发机为 Windows；CI 运行在 GitHub Actions macOS）

## 已执行：GitHub Actions 构建与测试

运行：<https://github.com/Rem-00/dayflow-native/actions/runs/50461880195>  
提交：`e01f58a7cb19046b43d9c808c4bcf814d82b6643`（`main`）

| 步骤 | 结果 |
|---|---|
| Checkout | 通过 |
| 安装 XcodeGen | 通过 |
| `xcodegen generate` | **通过**，生成 `DayFlow.xcodeproj` |
| `xcodebuild ... build`（iOS Simulator，unsigned） | **`BUILD SUCCEEDED`** |
| `xcodebuild ... test`（可用 iPhone 模拟器） | **`TEST SUCCEEDED`** |
| 测试计数 | **16 tests, 0 failures, 0 unexpected** |
| Upload test result bundle | 通过 |

测试分组：

- `BackupServiceTests`：2 个通过
- `DateTests`：7 个通过
- `ReminderPlannerTests`：5 个通过
- `TaskStatsTests`：2 个通过

CI 日志同时显示两个非阻塞 annotations：Node.js 20 弃用提示（checkout/upload-artifact）和 macOS arm64 队列容量提示；两者不影响本次构建和测试结果。

## 已执行（静态检查）

| 检查 | 方法 | 结果 |
|---|---|---|
| Swift 语法解析 | tree-sitter-swift，解析 17 个 `.swift` 文件 | 0 个语法错误 |
| XcodeGen 配置 | Python PyYAML 解析 `project.yml` | 通过；targets: DayFlow、DayFlowTests；scheme: DayFlow |
| CI 配置 | Python PyYAML 解析 `.github/workflows/ios-ci.yml` | 通过 |
| AppIcon | Pillow 检查 10 个 PNG 的尺寸和 RGB 模式 | 通过 |
| Python 辅助脚本 | `python -m py_compile Scripts/find-simulator.py` | 通过 |
| 项目文件数量 | 45 个文件（提交时） | 已核对 |

Python 静态校验解决的是语法/YAML 层问题，不能替代 Xcode 构建；本次 Xcode 编译与测试已经由 CI 执行。

## 未验证（需要 Mac/真机/手工操作）

- 本地 Mac 上的 Xcode 打开与调试
- 模拟器逐页 UI 操作、空状态、任务 CRUD、导入导出流程
- iPhone 16 Pro Max / iOS 27.3 真机运行、签名、安装
- 实际通知弹窗、权限请求/拒绝、锁屏/后台触发、完成/删除后的取消
- 深色/最大字号/VoiceOver/小屏键盘验收
- App Store Connect / TestFlight 流程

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
