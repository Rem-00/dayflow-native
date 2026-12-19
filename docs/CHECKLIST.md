# 功能验收清单

状态含义：`已实现` = 源码已写；`CI` = GitHub Actions 已编译/单测通过；`UI 未验收` = 还需在模拟器上逐页手工验证；`未实现` = 第一版不做。

## 构建与验证

| 编号 | 项目 | 验收条件 | 验证方式 | 状态 |
|---|---|---|---|---|
| B1 | XcodeGen 工程 | `xcodegen generate` 生成 `DayFlow.xcodeproj` | Mac/CI 执行 | **已通过**（CI run 50491040015） |
| B2 | 模拟器编译 | iOS Simulator Debug 编译成功 | `.github/workflows/ios-ci.yml` 或 Mac 本机 | **已通过**（`BUILD SUCCEEDED`） |
| B3 | 单元测试 | Date/Reminder/Backup/Stats/Store 五组共 18 个测试通过 | `xcodebuild ... test` | **已通过**（18 tests, 0 failures） |
| B4 | 真机安装 | iPhone 16 Pro Max / iOS 27.3 运行 | Mac + 签名或 WSL xtool | 未验证 |
| B5 | xtool SwiftPM 无签名构建 | `xtool dev build` 产出 `.app` | GitHub Actions `xtool-build` + WSL 本机 | **已通过**（run 50491040015；`xtool/DayFlow.app`；WSL 用 xtool-beta 也通过） |
| B6 | xtool 免费 Apple ID 真机签名安装 | WSL + Xcode.xip + Apple ID | `xtool-beta dev` | 部分完成：WSL/Swift/usbmuxd/Xcode/xtool beta 就绪；USBIPD、iPhone 透传、Apple ID 登录待用户 |

## P0 功能

| 编号 | 功能 | 验收条件 | 状态 |
|---|---|---|---|
| P0-1 | 任务新增/编辑/删除 | 标题校验；保存后重启仍在；保存失败回滚并保留输入；删除有确认 | 已实现，CI 编译通过；UI 未验收 |
| P0-2 | 今天/日期查看 | 日期切换；只显示当日任务；逾期折叠；顺延到今天 | 已实现，CI 编译通过；UI 未验收 |
| P0-3 | 本地提醒 | 仅 pending + 提醒开启；按提前量触发；完成/删除/关闭后取消；权限状态展示 | 已实现，提醒规划单测通过；真机未验证 |
| P0-4 | 时长 | 任务可设预计时长；今日/累计按分钟统计 | 已实现，统计单测通过；UI 未验收 |
| P0-5 | 未来与待办 | 7/30/90/180 天范围；无日期进待办；可补充日期 | 已实现，CI 编译通过；UI 未验收 |
| P0-6 | 日终复盘 | 按日期写/编辑复盘；保存失败提示 | 已实现，CI 编译通过；UI 未验收 |
| P0-7 | 累计进度 | 完成率、已完成/已投入、最近 7 天柱状图 | 已实现，统计单测通过；UI 未验收 |
| P0-8 | JSON 备份 | 导出；导入前校验；预览新增/跳过；设置恢复；失败回滚；清空有二次确认 | 已实现，备份单测通过；导入 UI 未验收 |

## P1 / 暂不做

| 项目 | 状态 |
|---|---|
| 搜索/筛选 | 未实现（P1） |
| 分类累计条 | 已实现（进度页“按分类累计”）；CI 编译通过，UI 未验收 |
| 周折叠与负荷图 | 未实现（P1；未来页目前按日期列表） |
| PWA 旧数据导入 | 未实现（P1；需真实字段样本） |
| Widget / 快捷指令 / App Intents / 深链 | 未实现（默认不做） |
| 远程访问 / Bark / 云同步 / 账号 | 不做（提示词硬约束） |
| App Store 上架 | 不做（个人自用） |
