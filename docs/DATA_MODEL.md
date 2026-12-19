# 数据模型

SwiftData Schema V1：`Schema.Version(1, 0, 0)`。

## TaskItem

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | UUID | 唯一；备份/导入去重键 |
| `title` | String | 必填，保存前 trim |
| `scheduledDate` | String? | `yyyy-MM-dd`；nil/空 = 待办 |
| `startTime` | String? | `HH:mm`；nil = 未设置开始时间 |
| `durationMinutes` | Int | ≥1，默认 45 |
| `category` | String | 默认“学习”，取设置分类 |
| `priority` | Int | 1 高 / 2 中 / 3 低 |
| `notes` | String | 可空 |
| `status` | String | `pending` / `done`；唯一完成状态 |
| `createdAt` | Date | 创建时间（稳定排序兜底） |
| `updatedAt` | Date | 最近修改 |
| `completedAt` | Date? | 完成时写入，撤销时清空 |
| `remindEnabled` | Bool | 是否开启提醒 |
| `remindBefore` | Int | 提前分钟数，≥0 |

派生：`isDone`、`isBacklog`、`isOverdue(todayKey:)`；不持久化。复制/删除策略：删除前二次确认；删除时取消对应本地通知。

## DayReview

| 字段 | 类型 | 说明 |
|---|---|---|
| `dateKey` | String | `yyyy-MM-dd`，唯一 |
| `note` | String | 复盘正文；允许为空 |
| `updatedAt` | Date | 最近修改 |

每个日期一条；导入时已有日期跳过。

## AppSettings

| 字段 | 类型 | 说明 |
|---|---|---|
| `theme` | String | `system` / `light` / `dark` |
| `categoriesText` | String | 逗号/顿号/换行分隔 |
| `defaultDurationMinutes` | Int | 新任务默认时长 |
| `defaultRemindBefore` | Int | 新任务默认提前量 |
| `updatedAt` | Date | 最近修改 |

当前作为单例使用；导入备份时按备份值覆盖字段。

## 迁移策略

- 当前只有 `DayFlowSchemaV1`；`DayFlowMigrationPlan.stages` 为空。
- 未来修改模型时：新增 `DayFlowSchemaV2`（列出 V2 模型），在 migration plan 的 `schemas` 中按顺序加入，并为改变写轻量/自定义 `MigrationStage`；不直接修改 V1 的模型定义。
- 迁移前先导出 JSON；迁移失败时 SwiftData 应保留原数据并启动错误页。
- 旧 PWA 数据尚未迁移；需真实字段样本后做映射，不在第一版猜字段。

## 备份格式

`schemaVersion = 1`；顶层：`exportedAt`、`tasks`、`reviews`、`settings`。日期 ISO8601。
导入校验：版本、标题、时长、优先级、状态、日期键、开始时间、提前量、设置主题/分类/默认值；任何错误整体拒绝。合并策略：任务按 UUID，复盘按日期；设置覆盖。
