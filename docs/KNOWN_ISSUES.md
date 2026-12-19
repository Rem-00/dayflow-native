# 已知问题与限制

## 最高优先级

1. **本地 Mac 环境未验证**：源码已由 GitHub Actions（macos-15）在 XcodeGen 生成的工程上编译成功，但当前开发机仍是 Windows，无法在本地 Xcode 中打开、调试或运行模拟器。
2. **测试只在 CI 运行**：18 个单元测试已在 GitHub Actions 中全部通过；测试范围包括 JSON Store 读写与备份合并，但不包括 SwiftUI 页面交互、UI 自动化和真机通知。
3. **真机未安装**：iPhone 16 Pro Max / iOS 27.3 实际安装与运行未验证。
4. **本地通知未实机验证**：权限请求、提示样式、锁屏/专注模式延迟、后台被杀后的触发都未在 iPhone 上验证。
5. **模拟器逐页 UI 未验收**：空状态、任务 CRUD、导入导出、深色/大字号/VoiceOver 仍需人工操作。

## 功能范围

6. 不迁移现有日序 PWA 数据；第一版从空库开始。需要先读取 PWA 的真实导出字段、样本与数量，做字段映射和回归测试。
7. 未来页已支持 7/30/90/180 天与按日期分组，但没有网页版的周折叠、周负荷图和月份跳转。
8. 进度页已有按分类累计条，但还没有网页版的分类颜色圆点/分类图表样式；累计完成率、今日进度和最近 7 天投入柱状图已实现。
9. 没有搜索/筛选、重复任务规则、Widget、App Intents、深链。
10. 网页版远程访问、Bark、Windows 通知和浏览器通知按原生提示词不做；手机使用 iPhone 本地通知。
11. 这是 SwiftPM/xtool 兼容版本，使用本地 JSON Store，不再使用 SwiftData；曾依赖 SwiftData 的迁移能力不适用。

## 界面与无障碍

12. 深色模式使用系统语义色；尚未在真机大字号、VoiceOver、小屏键盘场景下逐项验收。
13. 本地 JSON 读取出错时显示启动错误页，且不会继续写入，避免覆盖损坏数据；没有自动修复或从损坏文件部分恢复。
14. 本地通知最多调度最近 60 条待发任务（应用回前台时重排）；任务数量超过时，较晚的任务要等下一次重排才会被调度。

## 构建

15. 该工程没有提交生成的 `.xcodeproj`；需要 XcodeGen 生成。XcodeGen 安装失败会阻碍 Mac 本机构建。
16. GitHub Actions run 50491040015 已通过：XcodeGen 生成工程、模拟器构建、18 个测试全部成功，xtool 无签名构建也成功。从 CI 无法验证设备签名与真机行为。
17. 部署目标为 iOS 18.0；早期系统（iOS 15–17）不支持此版本。

## xtool（无 Mac 免费签名路线）

18. WSL 本机已装 Swift 6.4.4、usbmuxd、Xcode 27.1 组件和 xtool 2.0.0-beta.4，`xtool-beta dev build` 已成功生成未签名 `DayFlow.app`。
19. **USBIPD 尚未安装，iPhone 尚未通过 USBIPD 透传到 WSL；Apple ID 尚未登录。** 这两项需要用户在 Windows/终端侧操作。
20. 稳定版 xtool 1.25.1 在本机 WSL 搭配 Xcode 27.1 / Swift 6.4.4 时，连最小 SwiftUI 工程都会在 `swift-package` 阶段崩溃；免费路线必须继续使用 2.0 beta（当前已验证 beta.4）。
21. xtool 的 Linux 版不支持 SwiftData 专用宏（xtool issue #149），因此本项目已改成 JSON Store；若后续重新引入 SwiftData，WSL xtool 将无法编译。
22. xtool 的免费 Apple ID 模式依赖 Apple 私有接口，文档建议用一次性 Apple ID；免费签名通常 7 天过期，仍需定期 `xtool-beta dev` 重签。
