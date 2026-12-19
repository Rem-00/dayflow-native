import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct BackupTask: Codable {
    var id: UUID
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
}

struct BackupReview: Codable {
    var dateKey: String
    var note: String
    var updatedAt: Date
}

struct BackupSettings: Codable {
    var theme: String
    var categoriesText: String
    var defaultDurationMinutes: Int
    var defaultRemindBefore: Int
}

struct BackupEnvelope: Codable {
    var schemaVersion: Int
    var exportedAt: Date
    var tasks: [BackupTask]
    var reviews: [BackupReview]
    var settings: BackupSettings
}

struct ImportSummary: Equatable {
    var newTasks: Int
    var skippedTasks: Int
    var newReviews: Int
    var skippedReviews: Int

    var message: String {
        "将新增 \(newTasks) 条任务，跳过 \(skippedTasks) 条已有或重复任务；"
            + "新增 \(newReviews) 条复盘，跳过 \(skippedReviews) 条已有或重复复盘。"
            + "备份中的外观、分类和默认时长设置也会恢复。建议导入前先导出当前数据作为备份。"
    }
}

struct PreparedImport {
    let envelope: BackupEnvelope
    let summary: ImportSummary
}

struct DayFlowDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw BackupError.unreadableFile
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum BackupError: LocalizedError {
    case invalidSchema(Int)
    case invalidJSON(String)
    case invalidTask(String)
    case invalidReview(String)
    case invalidSettings(String)
    case unreadableFile
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidSchema(let version):
            return "不支持的备份版本：\(version)。当前只支持版本 \(BackupService.currentSchemaVersion)。"
        case .invalidJSON(let detail):
            return "备份文件不是有效的日序 JSON：\(detail)"
        case .invalidTask(let detail):
            return "备份中的任务无效：\(detail)"
        case .invalidReview(let detail):
            return "备份中的复盘无效：\(detail)"
        case .invalidSettings(let detail):
            return "备份中的设置无效：\(detail)"
        case .unreadableFile:
            return "无法读取所选文件。"
        case .saveFailed(let detail):
            return "导入写入本地数据库失败，原有数据未改变：\(detail)"
        }
    }
}

enum BackupService {
    static let currentSchemaVersion = 1

    static func makeData(
        tasks: [TaskItem],
        reviews: [DayReview],
        settings: AppSettings?,
        exportedAt: Date
    ) throws -> Data {
        let envelope = BackupEnvelope(
            schemaVersion: currentSchemaVersion,
            exportedAt: exportedAt,
            tasks: tasks
                .sorted { lhs, rhs in
                    if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
                    return lhs.id.uuidString < rhs.id.uuidString
                }
                .map { task in
                    BackupTask(
                        id: task.id,
                        title: task.title,
                        scheduledDate: task.scheduledDate,
                        startTime: task.startTime,
                        durationMinutes: task.durationMinutes,
                        category: task.category,
                        priority: task.priority,
                        notes: task.notes,
                        status: task.status,
                        createdAt: task.createdAt,
                        updatedAt: task.updatedAt,
                        completedAt: task.completedAt,
                        remindEnabled: task.remindEnabled,
                        remindBefore: task.remindBefore
                    )
                },
            reviews: reviews
                .sorted { $0.dateKey < $1.dateKey }
                .map { review in
                    BackupReview(dateKey: review.dateKey, note: review.note, updatedAt: review.updatedAt)
                },
            settings: BackupSettings(
                theme: settings?.theme ?? "system",
                categoriesText: settings?.categoriesText ?? "学习,课程,实验,生活,其他",
                defaultDurationMinutes: settings?.defaultDurationMinutes ?? 45,
                defaultRemindBefore: settings?.defaultRemindBefore ?? 5
            )
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(envelope)
    }

    static func prepareImport(
        data: Data,
        existingTaskIDs: Set<UUID>,
        existingReviewKeys: Set<String>,
        calendar: Calendar
    ) throws -> PreparedImport {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let envelope: BackupEnvelope
        do {
            envelope = try decoder.decode(BackupEnvelope.self, from: data)
        } catch {
            throw BackupError.invalidJSON(error.localizedDescription)
        }

        guard envelope.schemaVersion == currentSchemaVersion else {
            throw BackupError.invalidSchema(envelope.schemaVersion)
        }

        try validate(envelope: envelope, calendar: calendar)

        var seenTaskIDs = existingTaskIDs
        var seenReviewKeys = existingReviewKeys
        var newTasks = 0
        var skippedTasks = 0
        var newReviews = 0
        var skippedReviews = 0

        for task in envelope.tasks {
            if seenTaskIDs.insert(task.id).inserted {
                newTasks += 1
            } else {
                skippedTasks += 1
            }
        }
        for review in envelope.reviews {
            if seenReviewKeys.insert(review.dateKey).inserted {
                newReviews += 1
            } else {
                skippedReviews += 1
            }
        }

        let summary = ImportSummary(
            newTasks: newTasks,
            skippedTasks: skippedTasks,
            newReviews: newReviews,
            skippedReviews: skippedReviews
        )
        return PreparedImport(envelope: envelope, summary: summary)
    }

    static func apply(
        _ envelope: BackupEnvelope,
        in context: ModelContext
    ) throws -> ImportSummary {
        let existingTasks = try context.fetch(FetchDescriptor<TaskItem>())
        let existingReviews = try context.fetch(FetchDescriptor<DayReview>())
        let existingSettings = try context.fetch(FetchDescriptor<AppSettings>()).first

        var seenTaskIDs = Set(existingTasks.map { $0.id })
        var seenReviewKeys = Set(existingReviews.map { $0.dateKey })
        var newTasks = 0
        var skippedTasks = 0
        var newReviews = 0
        var skippedReviews = 0

        for task in envelope.tasks {
            guard seenTaskIDs.insert(task.id).inserted else {
                skippedTasks += 1
                continue
            }
            let imported = TaskItem(
                id: task.id,
                title: task.title,
                scheduledDate: task.scheduledDate,
                startTime: task.startTime,
                durationMinutes: task.durationMinutes,
                category: task.category,
                priority: task.priority,
                notes: task.notes,
                status: task.status,
                createdAt: task.createdAt,
                updatedAt: task.updatedAt,
                completedAt: task.completedAt,
                remindEnabled: task.remindEnabled,
                remindBefore: task.remindBefore
            )
            context.insert(imported)
            newTasks += 1
        }

        for review in envelope.reviews {
            guard seenReviewKeys.insert(review.dateKey).inserted else {
                skippedReviews += 1
                continue
            }
            context.insert(
                DayReview(dateKey: review.dateKey, note: review.note, updatedAt: review.updatedAt)
            )
            newReviews += 1
        }

        if let existingSettings {
            apply(settings: envelope.settings, to: existingSettings)
        } else {
            context.insert(
                AppSettings(
                    theme: envelope.settings.theme,
                    categoriesText: envelope.settings.categoriesText,
                    defaultDurationMinutes: envelope.settings.defaultDurationMinutes,
                    defaultRemindBefore: envelope.settings.defaultRemindBefore
                )
            )
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            throw BackupError.saveFailed(error.localizedDescription)
        }

        return ImportSummary(
            newTasks: newTasks,
            skippedTasks: skippedTasks,
            newReviews: newReviews,
            skippedReviews: skippedReviews
        )
    }

    private static func validate(envelope: BackupEnvelope, calendar: Calendar) throws {
        for (index, task) in envelope.tasks.enumerated() {
            let label = "第 \(index + 1) 条"
            guard !task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidTask("\(label)标题为空")
            }
            guard task.durationMinutes > 0 else {
                throw BackupError.invalidTask("\(label)时长必须大于 0")
            }
            guard (1...3).contains(task.priority) else {
                throw BackupError.invalidTask("\(label)优先级无效")
            }
            guard task.status == TaskStatus.pending.rawValue || task.status == TaskStatus.done.rawValue else {
                throw BackupError.invalidTask("\(label)状态无效")
            }
            guard task.remindBefore >= 0 else {
                throw BackupError.invalidTask("\(label)提前量不能为负")
            }
            if let dateKey = task.scheduledDate, !dateKey.isEmpty {
                guard DFDate.isValidDateKey(dateKey, calendar: calendar) else {
                    throw BackupError.invalidTask("\(label)日期无效：\(dateKey)")
                }
            }
            if let startTime = task.startTime, !startTime.isEmpty {
                guard DFDate.timeComponents(startTime) != nil else {
                    throw BackupError.invalidTask("\(label)时间无效：\(startTime)")
                }
            }
        }

        for (index, review) in envelope.reviews.enumerated() {
            guard DFDate.isValidDateKey(review.dateKey, calendar: calendar) else {
                throw BackupError.invalidReview("第 \(index + 1) 条日期无效：\(review.dateKey)")
            }
        }

        guard ["system", "light", "dark"].contains(envelope.settings.theme) else {
            throw BackupError.invalidSettings("主题无效")
        }
        guard envelope.settings.defaultDurationMinutes > 0 else {
            throw BackupError.invalidSettings("默认时长必须大于 0")
        }
        guard envelope.settings.defaultRemindBefore >= 0 else {
            throw BackupError.invalidSettings("默认提前量不能为负")
        }
        guard !envelope.settings.categoriesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw BackupError.invalidSettings("分类不能为空")
        }
    }

    private static func apply(settings: BackupSettings, to target: AppSettings) {
        target.theme = settings.theme
        target.categoriesText = settings.categoriesText
        target.defaultDurationMinutes = settings.defaultDurationMinutes
        target.defaultRemindBefore = settings.defaultRemindBefore
        target.updatedAt = Date()
    }
}
