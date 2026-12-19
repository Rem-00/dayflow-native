# 交接状态

## 当前结论

- 日序原生 iPhone 工程的源码、测试、CI、文档已写入并推送到 <https://github.com/Rem-00/dayflow-native>。
- GitHub Actions（macos-15）已实际运行并通过：XcodeGen 生成工程、模拟器编译成功、16 个单元测试 0 失败。
- 当前开发环境仍是 Windows，无 Mac、无 Xcode、无 Apple 开发者账号。
- **仍未验证：真机安装、实际通知弹窗、通知权限交互、模拟器逐页 UI 操作、深色/大字号/VoiceOver 手工验收。**
- 这些属于签名/设备/手工验收阶段，不等于 CI 编译测试未通过。

## 已完成

- SwiftUI + SwiftData V1（iOS 18.0 部署目标）；目标设备 iPhone 16 Pro Max / iOS 27.3。
- 五个页签、任务编辑、提醒、复盘、进度、JSON 导出/导入、清空确认。
- 本地通知规则、日期工具、备份服务、4 个测试文件（16 个测试）。
- AppIcon 10 个尺寸、`project.yml`、GitHub Actions 工作流、11 份文档。
- CI 运行：<https://github.com/Rem-00/dayflow-native/actions/runs/50461880195>（build + 16 tests 通过）。
- 静态校验：17 个 Swift 语法解析 0 错、project.yml/CI YAML 解析通过、图标尺寸检查通过。记录见 `VERIFICATION_LOG.md`。

## 下一步（按优先级）

1. **模拟器手工验收**：在 Mac 上 XcodeGen 生成工程，验证空状态、任务 CRUD、提醒权限、导入导出、深色/大字。
2. **真机安装**：需要 Apple ID（免费 7 天过期）或付费开发者账号；按 `BUILD_AND_INSTALL.md` 操作。
3. 真机上验证通知弹窗、锁屏/后台触发和权限拒绝场景。
4. 上述 UI 验收通过后，再补 P1：旧 PWA 数据导入、周折叠/负荷图、快速添加、搜索。

## 不要做的事

- 不要把 CI 编译/测试通过写成真机已验证；真机仍需签名和手工验收。
- 不要把 Apple ID 密码、验证码、证书、Team ID 发到聊天或写入仓库。
- 不要为了过 CI 删测试或伪造构建日志。
- 不要覆盖现有 Web/PWA 版；原生工程独立在 `dayflow-native/`。

## 文件入口

- 构建：`docs/BUILD_AND_INSTALL.md`
- 计划与验收：`docs/PLAN.md`、`docs/CHECKLIST.md`
- 静态验证：`docs/VERIFICATION_LOG.md`
- 已知问题：`docs/KNOWN_ISSUES.md`
- CI：`.github/workflows/ios-ci.yml`
- 工程源：`project.yml`
