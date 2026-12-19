# 架构说明

## 分层

- `App/DayFlowApp.swift`：`@main`、`DayFlowStore` 初始化与注入、根 TabView、通知重排。
- `Models/Models.swift`：Codable 值类型模型（`TaskItem`、`DayReview`、`AppSettings`）、统计与排序。
- `Services/DayFlowStore.swift`：本地 JSON 持久化、原子写、失败回滚、任务/复盘/设置 CRUD、备份合并。
- `Services/DateUtils.swift`：日期键/显示/提醒时间/时段/问候；`DateProviding` 与 SwiftUI 环境注入，测试可传固定日期和时区。
- `Services/NotificationManager.swift`：`ReminderPlanner`（纯规则）和 `NotificationManager`（系统通知中心封装、授权、调度、测试）。
- `Services/BackupService.swift`：JSON 备份 DTO、校验、导入准备、DTO 到模型的映射，`FileDocument`。
- `Views/`：今天、未来、待办、进度、设置、任务编辑、复盘编辑。
- `Components/TaskRowView.swift`：任务勾选/完成撤销/信息展示。
- `DesignSystem/DFTheme.swift`：蓝灰主色、系统语义色、外观枚举。

## 数据流

```
View → DayFlowStore（@Observable）
   ├─ 成功后 → 原子写入 store.json → NotificationManager.schedule / scheduleAll
   └─ 失败 → Store 恢复内存快照 + 界面报错（输入保留）

设置页 → BackupService.makeData → fileExporter
设置页 → fileImporter → BackupService.prepareImport（只校验/计数）
       → 用户确认 → DayFlowStore.applyImport（合并 + 保存失败回滚）
       → NotificationManager.scheduleAll
```

## 日期不变量

- 日期键：`yyyy-MM-dd`，`en_US_POSIX` + 公历 + 当前时区；显示与存储分离。
- 时间：`HH:mm`；日期 + 时间通过 Calendar 组合，跨午夜由提前量计算。
- 状态：`status` 是唯一持久状态；`isDone`、`isBacklog`、`isOverdue`、`completionRate` 都计算，不持久化。
- 通知：只调度 pending + 提醒开启 + 有日期/时间 + 触发时间在未来；每次先移除同 ID；最多 60 条待发。

## 持久化

- 单文件：`Application Support/DayFlow/store.json`。
- 结构：`DayFlowSnapshot`（`schemaVersion`、`savedAt`、任务、复盘、设置），JSON 日期为 ISO8601。
- 写入使用 `.atomic`；写失败不回写文件，Store 恢复写前内存快照。
- 读取失败或版本不识别时，App 显示启动错误页并且不允许继续写入，避免覆盖原数据。
- 备份文件与内部存储分离，仍使用 `schemaVersion = 1` 的 `BackupEnvelope` 格式。

## 依赖策略

不引入第三方包。SwiftUI、Observation、UserNotifications、UniformTypeIdentifiers、UIKit（只用于打开系统设置）均来自系统。没有网络请求、分析 SDK 或账号体系。

## 设计取舍

- **不使用 SwiftData**：Linux 版 xtool 尚未实现 SwiftData 的专有宏（`SwiftDataMacros`，xtool issue #149），`@Model`/`@Query` 在 WSL 无法编译。为保证无 Mac 免费路线可用，持久层改为 Codable + 本地 JSON。功能保持不变；个人自用数据规模下单文件足够，且备份导入已有校验与去重。
- **WSL 使用 xtool 2.0 beta**：xtool 1.25.1 搭配 Xcode 27.1 / Swift 6.4.4 时，连最小 SwiftUI 项目都会在 `swift-package` 阶段崩溃；2.0.0-beta.4 已验证可生成最小 `Hello.app` 和 `DayFlow.app`。
- 采用 XcodeGen，不手改 `.xcodeproj`；生成物不入库。
- 备份导入选择“按 UUID 合并 + 恢复设置”，不提供覆盖式导入，避免误删当前任务。
- 旧 PWA 数据不自动迁移；第一版从空库开始，后续需要真实字段样本再做映射。
