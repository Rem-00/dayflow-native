# 架构说明

## 分层

- `App/DayFlowApp.swift`：`@main`、`ModelContainer`、根 TabView、设置初始化、前后台重排通知。
- `Models/Models.swift`：SwiftData V1 模型、`DayFlowSchemaV1`、迁移计划、统计/排序。
- `Services/DateUtils.swift`：日期键/显示/提醒时间/时段/问候；`DateProviding` 与 SwiftUI 环境注入，测试可传固定日期和时区。
- `Services/NotificationManager.swift`：`ReminderPlanner`（纯规则）和 `NotificationManager`（系统通知中心封装、授权、调度、测试）。
- `Services/BackupService.swift`：JSON 备份 DTO、校验、合并导入、错误类型、`FileDocument`。
- `Views/`：今天、未来、待办、进度、设置、任务编辑、复盘编辑。
- `Components/TaskRowView.swift`：任务勾选/完成撤销/信息展示。
- `DesignSystem/DFTheme.swift`：蓝灰主色、系统语义色、外观枚举。

## 数据流

```
View → ModelContext 查询/修改 SwiftData
   ├─ 成功后 → NotificationManager.schedule / scheduleAll
   └─ 失败 → context.rollback() + 界面报错（输入保留）

设置页 → BackupService.makeData → fileExporter
设置页 → fileImporter → BackupService.prepareImport（只校验/计数）
       → 用户确认 → BackupService.apply（保存失败 rollback）
       → 重新 fetch 任务 → NotificationManager.scheduleAll
```

## 日期不变量

- 日期键：`yyyy-MM-dd`，`en_US_POSIX` + 公历 + 当前时区；显示与存储分离。
- 时间：`HH:mm`；日期 + 时间通过 Calendar 组合，跨午夜由提前量计算。
- 状态：`status` 是唯一持久状态；`isDone`、`isBacklog`、`isOverdue`、`completionRate` 都计算，不持久化。
- 通知：只调度 pending + 提醒开启 + 有日期/时间 + 触发时间在未来；每次先移除同 ID；最多 60 条待发。

## 依赖策略

不引入第三方包。SwiftUI、SwiftData、Observation、UserNotifications、UniformTypeIdentifiers、UIKit（只用于打开系统设置）均来自系统。没有网络请求、分析 SDK 或账号体系。

## 已知设计取舍

- 采用 SwiftData 而非 Core Data，因为部署目标为 iOS 18；若 Mac 首次编译证实 SwiftData 风险高，再退回 Core Data/SQLite，属于较大改动。
- 采用 XcodeGen，不手改 `.xcodeproj`；生成物不入库。
- 备份导入选择“按 UUID 合并 + 恢复设置”，不提供覆盖式导入，避免误删当前任务。
