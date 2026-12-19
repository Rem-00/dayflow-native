# 交接状态

## 当前结论

- 日序原生 iPhone 工程的源码、测试、CI、文档已写入并推送到 <https://github.com/Rem-00/dayflow-native>。
- GitHub Actions（macos-15）已实际运行并通过：XcodeGen 生成工程、模拟器编译成功、16 个单元测试 0 失败。
- 另一个 `xtool-build` job 也已通过：`xtool dev build` 实际产出 `xtool/DayFlow.app`（未签名）。
- 当前开发环境仍是 Windows，无 Mac、无 Xcode、无 Apple 开发者账号；WSL 没有可用发行版。
- **仍未验证：真机安装、实际通知弹窗、通知权限交互、模拟器逐页 UI 操作、深色/大字号/VoiceOver 手工验收。**
- 无 Mac、无付费开发者账号的路线是 xtool + WSL + 免费 Apple ID；本机还缺 WSL 发行版、Xcode.xip 和 Apple ID 登录。

## 已完成

- SwiftUI + SwiftData V1（iOS 18.0 部署目标）；目标设备 iPhone 16 Pro Max / iOS 27.3。
- 五个页签、任务编辑、提醒、复盘、进度、JSON 导出/导入、清空确认。
- 本地通知规则、日期工具、备份服务、4 个测试文件（16 个测试）。
- AppIcon 10 个尺寸、`project.yml`、GitHub Actions 工作流、12 份文档。
- CI 运行：<https://github.com/Rem-00/dayflow-native/actions/runs/50467487994>（build + 16 tests 与 xtool 无签名构建均通过）。
- SwiftPM 结构：`Package.swift`、`Sources/DayFlow/`、`xtool.yml`、`Support/xtool-Info.plist`。
- 静态校验：17 个 Swift 语法解析 0 错、project.yml/CI YAML 解析通过、图标尺寸检查通过。记录见 `VERIFICATION_LOG.md`。

## 下一步（按优先级）

1. **走免费 xtool 路线**：按 `docs/XTOOL.md` 安装 WSL/Ubuntu、Swift 6.4、usbmuxd、USB 透传，下载 Xcode.xip 和 xtool，然后执行 `xtool setup` 与 `xtool dev`。Apple ID 密码/2FA 由你本人在终端输入。
2. 如果改用 Mac：XcodeGen 生成工程，验证空状态、任务 CRUD、提醒权限、导入导出、深色/大字；免费 Apple ID 仍可 7 天重签。
3. 真机上验证通知弹窗、锁屏/后台触发和权限拒绝场景。
4. 上述 UI 验收通过后，再补 P1：旧 PWA 数据导入、周折叠/负荷图、快速添加、搜索。

## 不要做的事

- 不要把 CI 编译/测试通过写成真机已验证；真机仍需签名和手工验收。
- 不要把 Apple ID 密码、验证码、证书、Team ID 发到聊天或写入仓库。
- 不要为了过 CI 删测试或伪造构建日志。
- 不要覆盖现有 Web/PWA 版；原生工程独立在 `dayflow-native/`。

## 文件入口

- 构建：`docs/BUILD_AND_INSTALL.md`
- 免费 xtool 路线：`docs/XTOOL.md`
- 计划与验收：`docs/PLAN.md`、`docs/CHECKLIST.md`
- 静态验证：`docs/VERIFICATION_LOG.md`
- 已知问题：`docs/KNOWN_ISSUES.md`
- CI：`.github/workflows/ios-ci.yml`
- 工程源：`project.yml`、`Package.swift`、`xtool.yml`
