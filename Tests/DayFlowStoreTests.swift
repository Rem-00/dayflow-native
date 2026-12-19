import XCTest
@testable import DayFlow

final class DayFlowStoreTests: XCTestCase {
    private func temporaryStoreURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("dayflow-store-\(UUID().uuidString).json")
    }

    private func makeCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")
            ?? TimeZone(secondsFromGMT: 0)
            ?? .current
        return calendar
    }

    func testStoreRoundTrip() throws {
        let url = temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url) }

        let store = DayFlowStore(fileURL: url)
        let task = TaskItem(
            title: "本地任务",
            scheduledDate: "2026-12-20",
            startTime: "09:00",
            durationMinutes: 30
        )
        try store.upsertTask(task)
        try store.upsertReview(dateKey: "2026-12-19", note: "今天完成得不错", at: Date())

        var settings = store.settings
        settings.theme = "dark"
        settings.categoriesText = "学习, 实验"
        settings.defaultDurationMinutes = 30
        settings.defaultRemindBefore = 10
        try store.updateSettings(settings)

        let reloaded = DayFlowStore(fileURL: url)
        XCTAssertNil(reloaded.loadError)
        XCTAssertEqual(reloaded.tasks.first?.id, task.id)
        XCTAssertEqual(reloaded.tasks.first?.title, "本地任务")
        XCTAssertEqual(reloaded.reviews.first?.note, "今天完成得不错")
        XCTAssertEqual(reloaded.settings.theme, "dark")
        XCTAssertEqual(reloaded.settings.categoriesText, "学习, 实验")
        XCTAssertEqual(reloaded.settings.defaultDurationMinutes, 30)
        XCTAssertEqual(reloaded.settings.defaultRemindBefore, 10)
    }

    func testBackupApplyMergesWithoutDuplicates() throws {
        let url = temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url) }

        let store = DayFlowStore(fileURL: url)
        let existing = TaskItem(title: "已有任务", scheduledDate: "2026-12-20")
        try store.upsertTask(existing)

        let imported = TaskItem(title: "导入任务", scheduledDate: "2026-12-21", startTime: "14:00")
        let review = DayReview(dateKey: "2026-12-20", note: "导入的复盘")
        let settings = AppSettings(
            theme: "light",
            categoriesText: "学习, 实验",
            defaultDurationMinutes: 30,
            defaultRemindBefore: 10
        )
        let data = try BackupService.makeData(
            tasks: [existing, imported],
            reviews: [review],
            settings: settings,
            exportedAt: Date()
        )
        let calendar = makeCalendar()
        let prepared = try BackupService.prepareImport(
            data: data,
            existingTaskIDs: Set(store.tasks.map(\.id)),
            existingReviewKeys: Set(store.reviews.map(\.dateKey)),
            calendar: calendar
        )
        let summary = try store.applyImport(prepared)

        XCTAssertEqual(summary.newTasks, 1)
        XCTAssertEqual(summary.skippedTasks, 1)
        XCTAssertEqual(summary.newReviews, 1)
        XCTAssertEqual(summary.skippedReviews, 0)
        XCTAssertEqual(store.tasks.count, 2)
        XCTAssertEqual(store.reviews.count, 1)
        XCTAssertEqual(store.settings.theme, "light")
        XCTAssertEqual(store.settings.categoriesText, "学习, 实验")

        let reloaded = DayFlowStore(fileURL: url)
        XCTAssertEqual(reloaded.tasks.count, 2)
        XCTAssertEqual(reloaded.reviews.first?.note, "导入的复盘")
    }
}
