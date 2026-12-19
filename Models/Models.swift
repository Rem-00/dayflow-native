import Foundation
import SwiftData

enum TaskStatus: String, Codable, CaseIterable {
    case pending
    case done
}

enum TaskPeriod: String, CaseIterable, Identifiable, Hashable {
    case morning = "上午"
    case afternoon = "下午"
    case evening = "晚上"
    case anytime = "全天"

    var id: String { rawValue }
}

struct DayTaskGroup: Identifiable {
    let period: TaskPeriod
    let tasks: [TaskItem]

    var id: String { period.id }
}

enum TaskPriority {
    static func label(_ value: Int) -> String {
        switch value {
        case 1: return "高"
        case 3: return "低"
        default: return "中"
        }
    }
}

enum DayFlowSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [TaskItem.self, DayReview.self, AppSettings.self]
    }

    @Model
    final class TaskItem {
        @Attribute(.unique) var id: UUID
        var title: String
        var scheduledDate: String?
        var startTime: String?
        var durationMinutes: Int
        var category: String
        var priority: Int
        var notes: String
        var status: String
        var createdAt: Date
        var updatedAt: Date
        var completedAt: Date?
        var remindEnabled: Bool
        var remindBefore: Int

        init(
            id: UUID = UUID(),
            title: String,
            scheduledDate: String? = nil,
            startTime: String? = nil,
            durationMinutes: Int = 45,
            category: String = "学习",
            priority: Int = 2,
            notes: String = "",
            status: String = TaskStatus.pending.rawValue,
            createdAt: Date = Date(),
            updatedAt: Date = Date(),
            completedAt: Date? = nil,
            remindEnabled: Bool = true,
            remindBefore: Int = 5
        ) {
            self.id = id
            self.title = title
            self.scheduledDate = scheduledDate
            self.startTime = startTime
            self.durationMinutes = durationMinutes
            self.category = category
            self.priority = priority
            self.notes = notes
            self.status = status
            self.createdAt = createdAt
            self.updatedAt = updatedAt
            self.completedAt = completedAt
            self.remindEnabled = remindEnabled
            self.remindBefore = remindBefore
        }

        var isDone: Bool { status == TaskStatus.done.rawValue }

        var isBacklog: Bool {
            guard let scheduledDate else { return true }
            return scheduledDate.isEmpty
        }

        func isOverdue(todayKey: String) -> Bool {
            guard !isDone, let scheduledDate, !scheduledDate.isEmpty else { return false }
            return scheduledDate < todayKey
        }
    }

    @Model
    final class DayReview {
        @Attribute(.unique) var dateKey: String
        var note: String
        var updatedAt: Date

        init(dateKey: String, note: String, updatedAt: Date = Date()) {
            self.dateKey = dateKey
            self.note = note
            self.updatedAt = updatedAt
        }
    }

    @Model
    final class AppSettings {
        var theme: String
        var categoriesText: String
        var defaultDurationMinutes: Int
        var defaultRemindBefore: Int
        var updatedAt: Date

        init(
            theme: String = "system",
            categoriesText: String = "学习,课程,实验,生活,其他",
            defaultDurationMinutes: Int = 45,
            defaultRemindBefore: Int = 5,
            updatedAt: Date = Date()
        ) {
            self.theme = theme
            self.categoriesText = categoriesText
            self.defaultDurationMinutes = defaultDurationMinutes
            self.defaultRemindBefore = defaultRemindBefore
            self.updatedAt = updatedAt
        }

        var categories: [String] {
            let separators = CharacterSet(charactersIn: ",，、\n")
            var seen = Set<String>()
            var result: [String] = []
            for raw in categoriesText.components(separatedBy: separators) {
                let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, seen.insert(trimmed).inserted else { continue }
                result.append(trimmed)
            }
            return result.isEmpty ? ["学习"] : result
        }
    }
}

typealias TaskItem = DayFlowSchemaV1.TaskItem
typealias DayReview = DayFlowSchemaV1.DayReview
typealias AppSettings = DayFlowSchemaV1.AppSettings

enum DayFlowMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [DayFlowSchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}

struct DayStats: Equatable {
    var planned: Int
    var done: Int
    var plannedMinutes: Int
    var doneMinutes: Int

    var remaining: Int { max(0, planned - done) }

    var completionRate: Int {
        guard planned > 0 else { return 0 }
        let raw = Int((Double(done) / Double(planned) * 100).rounded())
        return min(100, max(0, raw))
    }

    static let empty = DayStats(planned: 0, done: 0, plannedMinutes: 0, doneMinutes: 0)
}

enum DayFlowStats {
    static func forDate(_ tasks: [TaskItem], dateKey: String) -> DayStats {
        stats(for: tasks.filter { $0.scheduledDate == dateKey })
    }

    static func overall(_ tasks: [TaskItem]) -> DayStats {
        stats(for: tasks)
    }

    static func stats(for tasks: [TaskItem]) -> DayStats {
        let doneTasks = tasks.filter(\.isDone)
        return DayStats(
            planned: tasks.count,
            done: doneTasks.count,
            plannedMinutes: tasks.reduce(0) { $0 + max(0, $1.durationMinutes) },
            doneMinutes: doneTasks.reduce(0) { $0 + max(0, $1.durationMinutes) }
        )
    }

    static func sortedForDay(_ tasks: [TaskItem]) -> [TaskItem] {
        tasks.sorted { lhs, rhs in
            let leftTime = lhs.startTime ?? "99:99"
            let rightTime = rhs.startTime ?? "99:99"
            if leftTime != rightTime { return leftTime < rightTime }
            if lhs.priority != rhs.priority { return lhs.priority < rhs.priority }
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }
}
