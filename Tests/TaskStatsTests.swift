import XCTest
@testable import DayFlow

final class TaskStatsTests: XCTestCase {
    func testDayStatsAndDerivedState() {
        let first = TaskItem(
            title: "上午复习",
            scheduledDate: "2026-12-19",
            startTime: "09:00",
            durationMinutes: 30,
            status: TaskStatus.done.rawValue
        )
        let second = TaskItem(
            title: "下午实验",
            scheduledDate: "2026-12-19",
            startTime: "14:00",
            durationMinutes: 90
        )
        let backlog = TaskItem(title: "待安排", durationMinutes: 20)
        let overdue = TaskItem(
            title: "昨天没做完",
            scheduledDate: "2026-12-18",
            startTime: "20:00",
            durationMinutes: 15
        )

        let stats = DayFlowStats.forDate([first, second, backlog, overdue], dateKey: "2026-12-19")
        XCTAssertEqual(stats.planned, 2)
        XCTAssertEqual(stats.done, 1)
        XCTAssertEqual(stats.remaining, 1)
        XCTAssertEqual(stats.plannedMinutes, 120)
        XCTAssertEqual(stats.doneMinutes, 30)
        XCTAssertEqual(stats.completionRate, 50)

        XCTAssertTrue(first.isDone)
        XCTAssertFalse(second.isDone)
        XCTAssertTrue(backlog.isBacklog)
        XCTAssertFalse(second.isBacklog)
        XCTAssertTrue(overdue.isOverdue(todayKey: "2026-12-19"))
        XCTAssertFalse(second.isOverdue(todayKey: "2026-12-19"))

        let sorted = DayFlowStats.sortedForDay([second, first])
        XCTAssertEqual(sorted.map(\.title), ["上午复习", "下午实验"])
    }

    func testOverallIncludesBacklogAndOverdue() {
        let done = TaskItem(title: "完成", durationMinutes: 45, status: TaskStatus.done.rawValue)
        let pending = TaskItem(title: "未完成", durationMinutes: 60)
        let overall = DayFlowStats.overall([done, pending])
        XCTAssertEqual(overall.planned, 2)
        XCTAssertEqual(overall.done, 1)
        XCTAssertEqual(overall.plannedMinutes, 105)
        XCTAssertEqual(overall.doneMinutes, 45)
        XCTAssertEqual(overall.completionRate, 50)
    }
}
