import Foundation
import SwiftUI

/// Injects "now" and the calendar so date rules can be tested with a fixed clock/timezone.
protocol DateProviding {
    var calendar: Calendar { get }
    func now() -> Date
}

struct SystemDateProvider: DateProviding {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.timeZone = .current
        return calendar
    }

    func now() -> Date { Date() }
}

private struct DateProviderEnvironmentKey: EnvironmentKey {
    static var defaultValue: any DateProviding { SystemDateProvider() }
}

extension EnvironmentValues {
    var dateProvider: any DateProviding {
        get { self[DateProviderEnvironmentKey.self] }
        set { self[DateProviderEnvironmentKey.self] = newValue }
    }
}

/// Date keys are stored as `yyyy-MM-dd` in a fixed locale; display is separate.
enum DFDate {
    static let storageLocale = Locale(identifier: "en_US_POSIX")
    static let displayLocale = Locale(identifier: "zh_CN")

    static func key(from date: Date, calendar: Calendar) -> String {
        makeFormatter("yyyy-MM-dd", calendar: calendar, locale: storageLocale).string(from: date)
    }

    static func date(fromKey key: String, calendar: Calendar) -> Date? {
        let formatter = makeFormatter("yyyy-MM-dd", calendar: calendar, locale: storageLocale)
        guard let date = formatter.date(from: key) else { return nil }
        guard formatter.string(from: date) == key else { return nil }
        return date
    }

    static func isValidDateKey(_ key: String, calendar: Calendar) -> Bool {
        date(fromKey: key, calendar: calendar) != nil
    }

    static func displayDate(_ key: String, calendar: Calendar) -> String {
        guard let date = date(fromKey: key, calendar: calendar) else { return key }
        return makeFormatter("M月d日 EEE", calendar: calendar, locale: displayLocale).string(from: date)
    }

    static func shortDate(_ key: String, calendar: Calendar) -> String {
        guard let date = date(fromKey: key, calendar: calendar) else { return key }
        return makeFormatter("M/d", calendar: calendar, locale: displayLocale).string(from: date)
    }

    static func relativeDayLabel(_ key: String, todayKey: String, calendar: Calendar) -> String {
        if key == todayKey { return "今天" }
        if let yesterday = addingDays(-1, to: todayKey, calendar: calendar), key == yesterday {
            return "昨天"
        }
        if let tomorrow = addingDays(1, to: todayKey, calendar: calendar), key == tomorrow {
            return "明天"
        }
        return displayDate(key, calendar: calendar)
    }

    static func addingDays(_ amount: Int, to key: String, calendar: Calendar) -> String? {
        guard let date = date(fromKey: key, calendar: calendar),
              let shifted = calendar.date(byAdding: .day, value: amount, to: date)
        else { return nil }
        return DFDate.key(from: shifted, calendar: calendar)
    }

    static func rangeKeys(days: Int, from startKey: String, calendar: Calendar) -> [String] {
        guard days > 0, let start = date(fromKey: startKey, calendar: calendar) else { return [] }
        return (0..<days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            return DFDate.key(from: date, calendar: calendar)
        }
    }

    static func dateTime(dateKey: String, startTime: String, calendar: Calendar) -> Date? {
        guard let day = date(fromKey: dateKey, calendar: calendar) else { return nil }
        guard let time = timeComponents(startTime) else { return nil }
        var parts = calendar.dateComponents([.year, .month, .day], from: day)
        parts.hour = time.hour
        parts.minute = time.minute
        parts.second = 0
        return calendar.date(from: parts)
    }

    static func triggerDate(dateKey: String, startTime: String, leadMinutes: Int, calendar: Calendar) -> Date? {
        guard let base = dateTime(dateKey: dateKey, startTime: startTime, calendar: calendar) else {
            return nil
        }
        return calendar.date(byAdding: .minute, value: -max(0, leadMinutes), to: base)
    }

    static func timeComponents(_ value: String) -> (hour: Int, minute: Int)? {
        let parts = value.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0..<24).contains(hour),
              (0..<60).contains(minute)
        else { return nil }
        return (hour, minute)
    }

    static func timeString(from date: Date, calendar: Calendar) -> String {
        makeFormatter("HH:mm", calendar: calendar, locale: storageLocale).string(from: date)
    }

    static func greeting(now: Date, calendar: Calendar) -> String {
        let hour = calendar.component(.hour, from: now)
        switch hour {
        case 0..<5: return "夜深了"
        case 5..<9: return "早上好"
        case 9..<12: return "上午好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        default: return "晚上好"
        }
    }

    static func minutesText(_ minutes: Int) -> String {
        let clamped = max(0, minutes)
        if clamped < 60 { return "\(clamped) 分钟" }
        let hours = clamped / 60
        let remainder = clamped % 60
        return remainder == 0 ? "\(hours) 小时" : "\(hours) 小时 \(remainder) 分"
    }

    static func period(for startTime: String?) -> TaskPeriod {
        guard let startTime, let parts = timeComponents(startTime) else { return .anytime }
        if parts.hour < 12 { return .morning }
        if parts.hour < 18 { return .afternoon }
        return .evening
    }

    private static func makeFormatter(
        _ format: String,
        calendar: Calendar,
        locale: Locale
    ) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter
    }
}
