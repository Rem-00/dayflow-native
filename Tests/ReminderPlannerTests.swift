import XCTest
@testable import DayFlow

final class ReminderPlannerTests: XCTestCase {
    private func makeCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")
            ?? TimeZone(secondsFromGMT: 0)
            ?? .current
        return calendar
    }

    private func makeNow(_ calendar: Calendar) throws -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = 2026
        components.month = 12
        components.day = 19
        components.hour = 12
        components.minute = 0
        return try XCTUnwrap(calendar.date(from: components))
    }

    func testPendingTaskSchedulesBeforeStart() throws {
        let calendar = makeCalendar()
        let now = try makeNow(calendar)
        let task = TaskItem(
            title: "复习",
            scheduledDate: "2026-12-20",
            startTime: "09:00",
            durationMinutes: 45,
            remindBefore: 5
        )

        let plan = try XCTUnwrap(ReminderPlanner.plan(for: task, now: now, calendar: calendar))
        XCTAssertEqual(plan.identifier, ReminderPlanner.identifier(for: task.id))
        XCTAssertTrue(plan.body.contains("复习"))
        let parts = calendar.dateComponents([.hour, .minute], from: plan.triggerDate)
        XCTAssertEqual(parts.hour, 8)
        XCTAssertEqual(parts.minute, 55)
    }

    func testDoneTaskDoesNotSchedule() throws {
        let calendar = makeCalendar()
        let now = try makeNow(calendar)
        let task = TaskItem(
            title: "已完成",
            scheduledDate: "2026-12-20",
            startTime: "09:00",
            status: TaskStatus.done.rawValue
        )
        XCTAssertNil(ReminderPlanner.plan(for: task, now: now, calendar: calendar))
    }

    func testDisabledReminderDoesNotSchedule() throws {
        let calendar = makeCalendar()
        let now = try makeNow(calendar)
        let task = TaskItem(
            title: "未开启提醒",
            scheduledDate: "2026-12-20",
            startTime: "09:00",
            remindEnabled: false
        )
        XCTAssertNil(ReminderPlanner.plan(for: task, now: now, calendar: calendar))
    }

    func testPastTriggerDoesNotSchedule() throws {
        let calendar = makeCalendar()
        let now = try makeNow(calendar)
        let task = TaskItem(
            title: "已经过去",
            scheduledDate: "2026-12-19",
            startTime: "11:00"
        )
        XCTAssertNil(ReminderPlanner.plan(for: task, now: now, calendar: calendar))
    }

    func testPureTriggerHelperRejectsPast() throws {
        let calendar = makeCalendar()
        let now = try makeNow(calendar)
        XCTAssertNil(
            ReminderPlanner.triggerDate(
                dateKey: "2026-12-19",
                startTime: "11:00",
                leadMinutes: 0,
                now: now,
                calendar: calendar
            )
        )
        XCTAssertNotNil(
            ReminderPlanner.triggerDate(
                dateKey: "2026-12-19",
                startTime: "12:30",
                leadMinutes: 5,
                now: now,
                calendar: calendar
            )
        )
    }
}
