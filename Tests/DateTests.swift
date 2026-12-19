import XCTest
@testable import DayFlow

final class DateTests: XCTestCase {
    private func makeCalendar(timeZoneID: String = "Asia/Shanghai") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.timeZone = TimeZone(identifier: timeZoneID)
            ?? TimeZone(secondsFromGMT: 0)
            ?? .current
        return calendar
    }

    private func makeDate(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int = 12,
        _ minute: Int = 0,
        calendar: Calendar
    ) throws -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return try XCTUnwrap(calendar.date(from: components))
    }

    func testDateKeyAndParsing() throws {
        let calendar = makeCalendar()
        let date = try makeDate(2026, 12, 19, calendar: calendar)
        XCTAssertEqual(DFDate.key(from: date, calendar: calendar), "2026-12-19")

        let parsed = try XCTUnwrap(DFDate.date(fromKey: "2026-12-19", calendar: calendar))
        XCTAssertEqual(DFDate.key(from: parsed, calendar: calendar), "2026-12-19")
        XCTAssertNil(DFDate.date(fromKey: "2026-02-30", calendar: calendar))
    }

    func testAddingDaysAcrossYear() {
        let calendar = makeCalendar()
        XCTAssertEqual(DFDate.addingDays(1, to: "2026-12-31", calendar: calendar) ?? "", "2027-01-01")
        XCTAssertEqual(DFDate.addingDays(-1, to: "2027-01-01", calendar: calendar) ?? "", "2026-12-31")
    }

    func testLeapDay() {
        let calendar = makeCalendar()
        XCTAssertTrue(DFDate.isValidDateKey("2028-02-29", calendar: calendar))
        XCTAssertEqual(DFDate.addingDays(1, to: "2028-02-29", calendar: calendar) ?? "", "2028-03-01")
        XCTAssertNil(DFDate.addingDays(1, to: "2026-02-29", calendar: calendar))
    }

    func testRangeAcrossDSTStillProducesConsecutiveKeys() {
        let calendar = makeCalendar(timeZoneID: "America/New_York")
        let keys = DFDate.rangeKeys(days: 3, from: "2026-03-07", calendar: calendar)
        XCTAssertEqual(keys, ["2026-03-07", "2026-03-08", "2026-03-09"])
    }

    func testReminderTriggerCrossesMidnight() throws {
        let calendar = makeCalendar()
        let trigger = try XCTUnwrap(
            DFDate.triggerDate(
                dateKey: "2026-12-20",
                startTime: "00:15",
                leadMinutes: 30,
                calendar: calendar
            )
        )
        XCTAssertEqual(DFDate.key(from: trigger, calendar: calendar), "2026-12-19")
        let parts = calendar.dateComponents([.hour, .minute], from: trigger)
        XCTAssertEqual(parts.hour, 23)
        XCTAssertEqual(parts.minute, 45)
    }

    func testGreetingBoundaries() throws {
        let calendar = makeCalendar()
        let midnight = try makeDate(2026, 12, 19, 1, calendar: calendar)
        let morning = try makeDate(2026, 12, 19, 6, calendar: calendar)
        let evening = try makeDate(2026, 12, 19, 20, calendar: calendar)
        XCTAssertEqual(DFDate.greeting(now: midnight, calendar: calendar), "夜深了")
        XCTAssertEqual(DFDate.greeting(now: morning, calendar: calendar), "早上好")
        XCTAssertEqual(DFDate.greeting(now: evening, calendar: calendar), "晚上好")
    }

    func testMinutesAndPeriod() {
        XCTAssertEqual(DFDate.minutesText(0), "0 分钟")
        XCTAssertEqual(DFDate.minutesText(60), "1 小时")
        XCTAssertEqual(DFDate.minutesText(90), "1 小时 30 分")
        XCTAssertEqual(DFDate.period(for: "08:30"), .morning)
        XCTAssertEqual(DFDate.period(for: "14:00"), .afternoon)
        XCTAssertEqual(DFDate.period(for: "20:00"), .evening)
        XCTAssertEqual(DFDate.period(for: nil), .anytime)
        XCTAssertNil(DFDate.timeComponents("25:00"))
    }
}
