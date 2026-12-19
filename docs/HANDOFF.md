# 交接状态

## 当前结论

- 日序原生 iPhone 工程已推送到 <https://github.com/Rem-00/dayflow-native>。
- GitHub Actions（macos-15）run 50491040015 已通过：XcodeGen 生成工程、模拟器构建成功、18 个单元测试 0 失败；`xtool-build` job 也通过并产出未签名 `xtool/DayFlow.app`。
- 数据层已从 SwiftData 改为本地 JSON Store（`Sources/DayFlow/Services/DayFlowStore.swift`）：Linux 版 xtool 不支持 SwiftData 专有宏。
- WSL Ubuntu-24.04 环境已就绪：Swift 6.4.4、usbmuxd、Xcode 27.1 组件、xtool 2.0.0-beta.4；WSL 本机 `xtool-beta dev build` 已成功构建未签名 `DayFlow.app`。
- **仍未验证**：Apple ID 登录、USBIPD/iPhone 透传、真机签名安装、实际通知弹窗、模拟器逐页 UI、深色/大字号/VoiceOver 手工验收。
- 当前开发机 Windows，无 Mac、无付费 Apple 开发者账号。

## 已完成

- SwiftUI + Observation + 本地 JSON 持久化（iOS 18.0 部署目标）；目标设备 iPhone 16 Pro Max / iOS 27.3。
- 五个页签、任务编辑、提醒、复盘、进度、JSON 导出/导入、清空确认。
- 本地通知规则、日期工具、备份服务；5 个测试文件、18 个测试。
- AppIcon 10 个尺寸、`project.yml`、GitHub Actions 工作流、文档。
- WSL 实测构建：`xtool-beta dev build` → `xtool/DayFlow.app`（未签名）。
- CI 运行：<https://github.com/Rem-00/dayflow-native/actions/runs/50491040015>。

## 下一步（按优先级）

1. **用户侧安装 USBIPD**（`.tools/usbipd-win_5.3.0_x64.msi`），用数据线连接并信任 iPhone，然后管理员 PowerShell 执行 `usbipd list` / `bind` / `attach --wsl`。
2. **Apple ID 登录**：在 WSL 终端执行 `xtool-beta setup`，由用户本人输入 Apple ID、密码和 2FA；Xcode 组件已装好，setup 主要做认证。
3. 执行 `xtool-beta dev`，按提示处理开发者模式/证书信任，安装到 iPhone。
4. 真机验证：启动、任务 CRUD、重启后数据、通知权限与弹窗、锁屏/后台触发、备份导出/导入。
5. 补模拟器/UI 手工验收；通过后再补 P1：旧 PWA 数据导入、周折叠/负荷图、快速添加、搜索。

## 不要做的事

- 不要把 CI 编译/测试通过写成真机已验证；真机仍需签名和手工验收。
- 不要把 Apple ID 密码、验证码、证书、Team ID 发到聊天或写入仓库。
- 不要为了过 CI 删测试或伪造构建日志。
- 不要在 WSL 侧重新引入 SwiftData；Linux xtool 目前无法编译它。
- 不要覆盖现有 Web/PWA 版；原生工程独立在 `dayflow-native/`。

## 文件入口

- 构建：`docs/BUILD_AND_INSTALL.md`
- 免费 xtool 路线：`docs/XTOOL.md`
- 计划与验收：`docs/PLAN.md`、`docs/CHECKLIST.md`
- 验证记录：`docs/VERIFICATION_LOG.md`
- 已知问题：`docs/KNOWN_ISSUES.md`
- CI：`.github/workflows/ios-ci.yml`
- 工程源：`project.yml`、`Package.swift`、`xtool.yml`
