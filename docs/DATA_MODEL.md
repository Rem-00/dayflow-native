# 数据模型

## 本地存储

- 文件：`Application Support/DayFlow/store.json`。
- 顶层 `DayFlowSnapshot`：`schemaVersion`（当前 1）、`savedAt`、`tasks`、`reviews`、`settings`。
- `TaskItem`、`DayReview`、`AppSettings` 是 Codable 值类型；日期使用 ISO8601。
- 写入为原子写；写失败时 Store 恢复写前内存快照，磁盘文件不变。
- 读取失败或遇到未知 `schemaVersion` 时进入启动错误页，不修改原文件。

> 2026-12-19 决策：原 SwiftData V1 实现已移除。原因是 Linux/WSL 的 xtool 不支持 SwiftData 专有宏（issue #149），而项目选择免费 xtool 装机路线。模型字段和功能保持不变。

## TaskItem

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | UUID | 唯一；备份/导入去重键 |
| `title` | String | 必填，保存前 trim |
| `scheduledDate` | String? | `yyyy-MM-dd`；nil/空 = 待办 |
| `startTime` | String? | `HH:mm`；nil = 未设置开始时间 |
| `durationMinutes` | Int | ≥1，默认 45 |
| `category` | String | 默认“学习”，取自设置分类 |
| `priority` | Int | 1 高 / 2 中 / 3 低 |
| `notes` | String | 可空 |
| `status` | String | `pending` / `done`；唯一完成状态 |
| `createdAt` | Date | 创建时间（稳定排序兜底） |
| `updatedAt` | Date | 最近修改 |
| `completedAt` | Date? | 完成时写入，撤销时清空 |
| `remindEnabled` | Bool | 是否开启提醒 |
| `remindBefore` | Int | 提前分钟数，≥0 |

派生：`isDone`、`isBacklog`、`isOverdue(todayKey:)`；不持久化。保存失败时界面保留输入；删除任务时同时取消对应本地通知。

## DayReview

| 字段 | 类型 | 说明 |
|---|---|---|
| `dateKey` | String | `yyyy-MM-dd`，唯一 |
| `note` | String | 复盘正文；允许为空 |
| `updatedAt` | Date | 最近修改 |

每个日期一条；导入时已有日期跳过。`id` 为计算属性，等于 `dateKey`。

## AppSettings

| 字段 | 类型 | 说明 |
|---|---|---|
| `theme` | String | `system` / `light` / `dark` |
| `categoriesText` | String | 逗号/顿号/换行分隔 |
| `defaultDurationMinutes` | Int | 新任务默认时长 |
| `defaultRemindBefore` | Int | 新任务默认提前量 |
| `updatedAt` | Date | 最近修改 |

单例；导入备份时按备份值覆盖字段；清空任务和复盘时保留设置。

## 版本与迁移策略

- 内部存储版本由 `DayFlowSnapshot.schemaVersion` 控制；当前为 1。
- 遇到未知版本或损坏 JSON 时拒绝加载并显示错误，不尝试覆盖。
- 未来字段变更先导出 JSON 备份；需要时增加 snapshot 版本与显式迁移步骤。
- 备份格式使用独立的 `BackupEnvelope.schemaVersion`，当前为 1；不随内部存储版本自动改变。
- 旧 PWA 数据尚未迁移；需真实字段样本后做映射，不在第一版猜字段。
- 应用尚无正式发布的 SwiftData 数据，因此没有做 SwiftData → JSON 的迁移器。

## 备份格式

`schemaVersion = 1`；顶层：`exportedAt`、`tasks`、`reviews`、`settings`。日期 ISO8601。
导入校验：版本、标题、时长、优先级、状态、日期键、开始时间、提前量、设置主题/分类/默认值；任何错误整体拒绝。
合并策略：任务按 UUID，复盘按日期；设置覆盖；导入完成后重新安排通知。
