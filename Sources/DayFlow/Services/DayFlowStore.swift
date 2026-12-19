import Foundation
import Observation

enum DayFlowStoreError: LocalizedError {
    case storageUnavailable(String)
    case noStorageLocation
    case taskNotFound
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .storageUnavailable(let detail):
            return "本地数据当前不可写：\(detail)"
        case .noStorageLocation:
            return "无法定位本机应用数据目录。"
        case .taskNotFound:
            return "要修改的任务已经不存在。"
        case .saveFailed(let detail):
            return "本地数据保存失败：\(detail)"
        }
    }
}

struct DayFlowSnapshot: Codable {
    var schemaVersion: Int
    var savedAt: Date
    var tasks: [TaskItem]
    var reviews: [DayReview]
    var settings: AppSettings
}

/// Local-first persistence for DayFlow.
///
/// The app deliberately uses Codable value models plus a single JSON file
/// instead of SwiftData. This keeps the same functionality while remaining
/// buildable with Linux xtool, where SwiftData's proprietary macros are
/// unavailable.
@Observable
final class DayFlowStore {
    private(set) var tasks: [TaskItem] = []
    private(set) var reviews: [DayReview] = []
    private(set) var settings = AppSettings()
    private(set) var loadError: String?

    private let fileURL: URL?
    private static let snapshotVersion = 1

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultFileURL()
        load()
    }

    private static func defaultFileURL() -> URL? {
        guard let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            return nil
        }
        return base
            .appendingPathComponent("DayFlow", isDirectory: true)
            .appendingPathComponent("store.json", isDirectory: false)
    }

    private func load() {
        guard let fileURL else {
            loadError = "无法定位本机应用数据目录。"
            return
        }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let snapshot = try decoder.decode(DayFlowSnapshot.self, from: data)
            guard snapshot.schemaVersion == Self.snapshotVersion else {
                throw DayFlowStoreError.saveFailed("不支持的本地数据版本：\(snapshot.schemaVersion)")
            }
            tasks = snapshot.tasks
            reviews = snapshot.reviews
            settings = snapshot.settings
        } catch {
            loadError = "本地数据读取失败：\(error.localizedDescription)"
        }
    }

    private func ensureWritable() throws {
        guard fileURL != nil else {
            throw DayFlowStoreError.noStorageLocation
        }
        if let loadError {
            throw DayFlowStoreError.storageUnavailable(loadError)
        }
    }

    private func save() throws {
        guard let fileURL else {
            throw DayFlowStoreError.noStorageLocation
        }
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let snapshot = DayFlowSnapshot(
            schemaVersion: Self.snapshotVersion,
            savedAt: Date(),
            tasks: tasks,
            reviews: reviews,
            settings: settings
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: .atomic)
    }

    func upsertTask(_ task: TaskItem) throws {
        try ensureWritable()
        let previous = tasks
        var next = tasks
        if let index = next.firstIndex(where: { $0.id == task.id }) {
            next[index] = task
        } else {
            next.append(task)
        }
        tasks = next
        do {
            try save()
        } catch {
            tasks = previous
            throw error
        }
    }

    func deleteTask(taskID: UUID) throws {
        try ensureWritable()
        let previous = tasks
        tasks.removeAll { $0.id == taskID }
        do {
            try save()
        } catch {
            tasks = previous
            throw error
        }
    }

    @discardableResult
    func toggleDone(taskID: UUID, at now: Date) throws -> TaskItem {
        try ensureWritable()
        guard let index = tasks.firstIndex(where: { $0.id == taskID }) else {
            throw DayFlowStoreError.taskNotFound
        }
        let previous = tasks
        var task = tasks[index]
        let wasDone = task.isDone
        task.status = wasDone ? TaskStatus.pending.rawValue : TaskStatus.done.rawValue
        task.completedAt = wasDone ? nil : now
        task.updatedAt = now
        tasks[index] = task
        do {
            try save()
        } catch {
            tasks = previous
            throw error
        }
        return task
    }

    func upsertReview(dateKey: String, note: String, at now: Date) throws {
        try ensureWritable()
        let previous = reviews
        if let index = reviews.firstIndex(where: { $0.dateKey == dateKey }) {
            reviews[index].note = note
            reviews[index].updatedAt = now
        } else {
            reviews.append(DayReview(dateKey: dateKey, note: note, updatedAt: now))
        }
        do {
            try save()
        } catch {
            reviews = previous
            throw error
        }
    }

    func updateSettings(_ newSettings: AppSettings) throws {
        try ensureWritable()
        let previous = settings
        settings = newSettings
        do {
            try save()
        } catch {
            settings = previous
            throw error
        }
    }

    func clearTasksAndReviews() throws {
        try ensureWritable()
        let previousTasks = tasks
        let previousReviews = reviews
        tasks = []
        reviews = []
        do {
            try save()
        } catch {
            tasks = previousTasks
            reviews = previousReviews
            throw error
        }
    }

    /// Merges a validated backup, skipping tasks whose UUID already exists and
    /// reviews whose dateKey already exists. Settings are restored from the
    /// backup. On any write failure the in-memory state is rolled back.
    func applyImport(_ prepared: PreparedImport) throws -> ImportSummary {
        try ensureWritable()
        let previousTasks = tasks
        let previousReviews = reviews
        let previousSettings = settings
        let envelope = prepared.envelope

        var seenTaskIDs = Set(tasks.map(\.id))
        var seenReviewKeys = Set(reviews.map(\.dateKey))
        var mergedTasks = tasks
        var mergedReviews = reviews
        var addedTasks = 0
        var skippedTasks = 0
        var addedReviews = 0
        var skippedReviews = 0

        for task in envelope.tasks {
            guard seenTaskIDs.insert(task.id).inserted else {
                skippedTasks += 1
                continue
            }
            mergedTasks.append(task.taskItem)
            addedTasks += 1
        }
        for review in envelope.reviews {
            guard seenReviewKeys.insert(review.dateKey).inserted else {
                skippedReviews += 1
                continue
            }
            mergedReviews.append(
                DayReview(
                    dateKey: review.dateKey,
                    note: review.note,
                    updatedAt: review.updatedAt
                )
            )
            addedReviews += 1
        }

        tasks = mergedTasks
        reviews = mergedReviews
        settings = envelope.settings.appSettings
        do {
            try save()
        } catch {
            tasks = previousTasks
            reviews = previousReviews
            settings = previousSettings
            throw BackupError.saveFailed(error.localizedDescription)
        }

        return ImportSummary(
            newTasks: addedTasks,
            skippedTasks: skippedTasks,
            newReviews: addedReviews,
            skippedReviews: skippedReviews
        )
    }
}
