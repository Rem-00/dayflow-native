# 日序原生版（DayFlow Native）

专为 iPhone 重写的原生日序：SwiftUI + 本地 JSON 持久化（`DayFlowStore`），数据全部保存在本机，提醒使用 iPhone 本地通知，不依赖电脑、网页、账号或网络。

- 目标设备：iPhone 16 Pro Max（iOS 27.3）
- 部署目标：iOS 18.0
- 当前环境：Windows 11 + WSL Ubuntu-24.04、无 Mac、无付费 Apple 开发者账号
- **当前状态：源码完成；GitHub Actions 持续验证 XcodeGen 构建与单元测试；WSL 本机 xtool 2.0 beta 可构建 `DayFlow.app`（未签名）；Apple ID 登录、USBIPD/iPhone 透传、真机安装、通知和 UI 手工验收未验证**
- 历史决策：原 SwiftData 实现已替换为本地 JSON，因为 Linux 版 xtool 不支持 SwiftData 的专有宏；功能保持不变

## 功能（第一版）

- 任务：标题、日期、开始时间、时长、分类、优先级、备注、提醒
- 今天：日期导航、任务时间分组、逾期折叠与顺延
- 未来：7 / 30 / 90 / 180 天
- 待办：无日期任务，可补充日期
- 提醒：本地通知；完成、删除、关闭提醒时取消；只调度最近 60 条
- 复盘：按日期写入/编辑
- 进度：累计完成率、今日进度、最近 7 天投入、按分类累计
- 设置：分类、外观、通知权限/测试、JSON 导出/导入、清空（二次确认）
- 全部离线：没有网络层、第三方 SDK、账号或云同步

网页版的远程访问、Bark、Windows 通知不迁入原生版。

## 快速开始（需要 Mac 或 CI）

```bash
brew install xcodegen
cd dayflow-native
xcodegen generate
open DayFlow.xcodeproj
```

本目录已推送至 <https://github.com/Rem-00/dayflow-native>，`.github/workflows/ios-ci.yml`（macos-15）已实际运行并通过：XcodeGen 生成工程、模拟器编译成功、18 个单元测试 0 失败。CI 不能代替签名与真机安装。

不买 Mac、不买开发者账号的免费签名路线是 **xtool + WSL**：本机已准备 WSL、Swift 6.4.4、usbmuxd、Xcode 27.1 组件和 xtool 2.0 beta；还差 USBIPD/iPhone 透传和 Apple ID 登录。完整步骤见 [docs/XTOOL.md](docs/XTOOL.md)。

完整说明见 [docs/BUILD_AND_INSTALL.md](docs/BUILD_AND_INSTALL.md)。

## 结构

```text
dayflow-native/
├─ Sources/DayFlow/
│  ├─ App/             入口、根视图
│  ├─ Models/          Codable 值类型模型、统计
│  ├─ Services/        日期、通知、JSON Store、JSON 备份
│  ├─ Views/           今天、未来、待办、进度、设置、编辑器
│  ├─ Components/      任务行
│  └─ DesignSystem/    颜色与外观
├─ Resources/          AppIcon
├─ Tests/              日期、提醒规划、备份、任务统计测试
├─ Package.swift       xtool / SwiftPM 工程源
├─ xtool.yml           xtool bundle 配置
├─ Support/            xtool 额外 Info.plist
├─ project.yml         XcodeGen 工程源
├─ docs/               计划、构建、任务清单、测试、已知问题、xtool
└─ .github/workflows/  macOS CI
```

## 验证状态

GitHub Actions 已执行自动化测试并全部通过：18 个测试、0 失败。覆盖日期/闰日/DST 日期序列、提醒规划、JSON Store 读写往返、备份合并与非法 schema、任务统计与排序。另一个 `xtool-build` job 也已通过，日志确认 `xtool dev build` 产出 `xtool/DayFlow.app`；WSL 本机用 xtool 2.0 beta 也构建出了 `DayFlow.app`（未签名）。运行记录见 <https://github.com/Rem-00/dayflow-native/actions/runs/50491040015>。

尚未验证：iPhone 16 Pro Max / iOS 27.3 真机安装、实际通知弹窗、通知权限交互、深色/大字号/VoiceOver 手工验收，以及模拟器上的逐页 UI 操作。

实施计划与验收口径见 [docs/PLAN.md](docs/PLAN.md)，当前缺陷见 [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md)，逐项状态见 [docs/CHECKLIST.md](docs/CHECKLIST.md)，已做/未做校验见 [docs/VERIFICATION_LOG.md](docs/VERIFICATION_LOG.md)，交接说明见 [docs/HANDOFF.md](docs/HANDOFF.md)，无 Mac 免费签名路线见 [docs/XTOOL.md](docs/XTOOL.md)。

## 数据安全

- 数据存在 App 沙盒的 `Application Support/DayFlow/store.json` 中；卸载、改 Bundle ID/Team 或删除重装可能丢失。
- 设置页可导出 JSON。重签、升级或更换设备前先导出备份。
- 本工程不收集数据，不发起网络请求，不请求 Apple ID/密码/证书。
