import Foundation
import Observation
import UserNotifications

struct ReminderPlan: Equatable {
    var identifier: String
    var title: String
    var body: String
    var triggerDate: Date
}

enum ReminderPlanner {
    static func identifier(for taskID: UUID) -> String {
        "task-\(taskID.uuidString)"
    }

    static func plan(
        for task: TaskItem,
        now: Date,
        calendar: Calendar
    ) -> ReminderPlan? {
        guard task.status == TaskStatus.pending.rawValue,
              task.remindEnabled,
              let dateKey = task.scheduledDate,
              let startTime = task.startTime,
              let triggerDate = DFDate.triggerDate(
                  dateKey: dateKey,
                  startTime: startTime,
                  leadMinutes: task.remindBefore,
                  calendar: calendar
              ),
              triggerDate > now
        else { return nil }

        let lead = max(0, task.remindBefore)
        let timing = lead == 0 ? "现在开始" : "还有 \(lead) 分钟开始"
        return ReminderPlan(
            identifier: identifier(for: task.id),
            title: "日序提醒",
            body: "\(task.title) · \(startTime) \(timing)",
            triggerDate: triggerDate
        )
    }

    /// Pure date helper used by tests and the scheduler.
    static func triggerDate(
        dateKey: String,
        startTime: String,
        leadMinutes: Int,
        now: Date,
        calendar: Calendar
    ) -> Date? {
        guard let date = DFDate.triggerDate(
            dateKey: dateKey,
            startTime: startTime,
            leadMinutes: leadMinutes,
            calendar: calendar
        ), date > now else { return nil }
        return date
    }
}

private final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}

@Observable
final class NotificationManager {
    var authorizationStatus: UNAuthorizationStatus = .notDetermined
    var lastNotificationError: String?

    private let center = UNUserNotificationCenter.current()
    private let delegate = NotificationDelegate()
    private let maxPendingNotifications = 60

    init() {
        center.delegate = delegate
    }

    var isAuthorized: Bool {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied, .notDetermined:
            return false
        @unknown default:
            return false
        }
    }

    var authorizationLabel: String {
        switch authorizationStatus {
        case .notDetermined: return "尚未询问"
        case .denied: return "已拒绝"
        case .authorized: return "已开启"
        case .provisional: return "临时通知"
        case .ephemeral: return "临时通知"
        @unknown default: return "未知"
        }
    }

    func refreshAuthorizationStatus() {
        center.getNotificationSettings { [weak self] settings in
            Task { @MainActor in
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    /// Only prompts when the status is still undecided; denial never triggers a repeated prompt.
    func requestAuthorizationIfNeeded(completion: ((Bool) -> Void)? = nil) {
        center.getNotificationSettings { [weak self] settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                self?.center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                    if let error {
                        Task { @MainActor in
                            self?.lastNotificationError = error.localizedDescription
                        }
                    }
                    self?.refreshAuthorizationStatus()
                    DispatchQueue.main.async {
                        completion?(granted)
                    }
                }
            default:
                Task { @MainActor in
                    self?.authorizationStatus = settings.authorizationStatus
                }
                DispatchQueue.main.async {
                    let granted = settings.authorizationStatus == .authorized
                        || settings.authorizationStatus == .provisional
                        || settings.authorizationStatus == .ephemeral
                    completion?(granted)
                }
            }
        }
    }

    func schedule(task: TaskItem) {
        center.removePendingNotificationRequests(withIdentifiers: [ReminderPlanner.identifier(for: task.id)])
        guard isAuthorized else { return }
        guard let plan = ReminderPlanner.plan(for: task, now: Date(), calendar: .current) else { return }
        center.add(makeRequest(for: plan)) { [weak self] error in
            guard let error else { return }
            Task { @MainActor in
                self?.lastNotificationError = error.localizedDescription
            }
        }
    }

    func scheduleAll(tasks: [TaskItem]) {
        center.removeAllPendingNotificationRequests()
        guard isAuthorized else { return }

        let now = Date()
        let calendar = Calendar.current
        let plans = tasks
            .compactMap { ReminderPlanner.plan(for: $0, now: now, calendar: calendar) }
            .sorted { $0.triggerDate < $1.triggerDate }
            .prefix(maxPendingNotifications)

        for plan in plans {
            center.add(makeRequest(for: plan)) { [weak self] error in
                guard let error else { return }
                Task { @MainActor in
                    self?.lastNotificationError = error.localizedDescription
                }
            }
        }
    }

    func cancel(taskID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [ReminderPlanner.identifier(for: taskID)])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    func sendTest() {
        requestAuthorizationIfNeeded { [weak self] _ in
            guard let self else { return }
            guard self.isAuthorized else {
                Task { @MainActor in
                    self.lastNotificationError = "通知权限未开启，无法发送测试提醒"
                }
                return
            }
            let content = UNMutableNotificationContent()
            content.title = "日序"
            content.body = "这是一条本地通知测试"
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
            let request = UNNotificationRequest(
                identifier: "dayflow.test.\(UUID().uuidString)",
                content: content,
                trigger: trigger
            )
            self.center.add(request) { error in
                guard let error else { return }
                Task { @MainActor in
                    self.lastNotificationError = error.localizedDescription
                }
            }
        }
    }

    private func makeRequest(for plan: ReminderPlan) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = plan.body
        content.sound = .default
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: plan.triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(
            identifier: plan.identifier,
            content: content,
            trigger: trigger
        )
    }
}
