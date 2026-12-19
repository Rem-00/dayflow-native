# 验证记录

记录时间：2026-12-19（Windows，无 Mac/Xcode/Apple 账号）

## 已执行（仅静态检查）

| 检查 | 方法 | 结果 |
|---|---|---|
| Swift 语法解析 | tree-sitter-swift，解析 17 个 `.swift` 文件 | 0 个语法错误 |
| XcodeGen 配置 | Python PyYAML 解析 `project.yml` | 通过；targets: DayFlow、DayFlowTests；scheme: DayFlow |
| CI 配置 | Python PyYAML 解析 `.github/workflows/ios-ci.yml` | 通过 |
| AppIcon | Pillow 检查 10 个 PNG 的尺寸和 RGB 模式 | 通过 |
| Python 辅助脚本 | `python -m py_compile Scripts/find-simulator.py` | 通过 |
| 项目文件数量 | 45 个文件（清理后） | 已核对 |

静态语法解析不是 Swift 编译器：它不能发现类型错误、无法验证 SwiftUI/SwiftData 宏展开、不能验证 XcodeGen 实际生成结果或 Xcode 目标构建。

## 未执行（必须 Mac/CI）

- `xcodegen generate`
- `xcodebuild build`（iOS Simulator）
- `xcodebuild test`（4 个测试文件）
- 模拟器启动与 UI 验收
- iPhone 16 Pro Max / iOS 27.3 真机运行、签名、通知实测
- 深色/最大字号/VoiceOver/小屏验收
- GitHub Actions 工作流实际运行

## 何时能改为“已验证”

在 Mac 或 GitHub Actions（macos-15，含 iOS 18 SDK）上运行：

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

在此之前，所有“已实现”仅代表源码存在，不表示已通过验证。
