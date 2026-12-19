import XCTest
import Foundation
@testable import DayFlow

final class BackupServiceTests: XCTestCase {
    private func makeCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")
            ?? TimeZone(secondsFromGMT: 0)
            ?? .current
        return calendar
    }

    func testBackupMergeSummary() throws {
        let calendar = makeCalendar()
        let task = TaskItem(
            title: "备份任务",
            scheduledDate: "2026-12-20",
            startTime: "09:00",
            durationMinutes: 45,
            remindEnabled: true
        )
        let review = DayReview(dateKey: "2026-12-19", note: "复盘")
        let settings = AppSettings(
            theme: "dark",
            categoriesText: "学习, 实验",
            defaultDurationMinutes: 30,
            defaultRemindBefore: 10
        )

        let data = try BackupService.makeData(
            tasks: [task],
            reviews: [review],
            settings: settings,
            exportedAt: Date()
        )
        let prepared = try BackupService.prepareImport(
            data: data,
            existingTaskIDs: [],
            existingReviewKeys: [],
            calendar: calendar
        )
        XCTAssertEqual(prepared.summary.newTasks, 1)
        XCTAssertEqual(prepared.summary.newReviews, 1)
        XCTAssertEqual(prepared.summary.skippedTasks, 0)
        XCTAssertEqual(prepared.envelope.tasks.first?.title ?? "", "备份任务")
        XCTAssertEqual(prepared.envelope.settings.theme, "dark")

        let duplicatePrepared = try BackupService.prepareImport(
            data: data,
            existingTaskIDs: [task.id],
            existingReviewKeys: ["2026-12-19"],
            calendar: calendar
        )
        XCTAssertEqual(duplicatePrepared.summary.newTasks, 0)
        XCTAssertEqual(duplicatePrepared.summary.skippedTasks, 1)
        XCTAssertEqual(duplicatePrepared.summary.newReviews, 0)
        XCTAssertEqual(duplicatePrepared.summary.skippedReviews, 1)
    }

    func testUnsupportedSchemaIsRejected() throws {
        let calendar = makeCalendar()
        let envelope = BackupEnvelope(
            schemaVersion: 99,
            exportedAt: Date(),
            tasks: [],
            reviews: [],
            settings: BackupSettings(
                theme: "system",
                categoriesText: "学习",
                defaultDurationMinutes: 45,
                defaultRemindBefore: 5
            )
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(envelope)

        XCTAssertThrowsError(
            try BackupService.prepareImport(
                data: data,
                existingTaskIDs: [],
                existingReviewKeys: [],
                calendar: calendar
            )
        ) { error in
            guard case BackupError.invalidSchema(99) = error else {
                return XCTFail("unexpected error: \(error)")
            }
        }
    }
}
