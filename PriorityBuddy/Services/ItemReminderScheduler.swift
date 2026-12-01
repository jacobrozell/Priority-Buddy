import Foundation
@preconcurrency import UserNotifications

enum ItemReminderScheduler {
    static let prefix = "prioritybuddy.item."
    static let dailyID = "prioritybuddy.daily"

    static func requestPermissionIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default:
            return false
        }
    }

    /// Replaces pending item reminders and the daily reminder with the current snapshot.
    static func reconcile(_ snapshot: AppSnapshot, now: Date = Date(), calendar: Calendar = .current) {
        let wanted = scheduledRequests(in: snapshot, now: now, calendar: calendar)
        Task {
            let center = UNUserNotificationCenter.current()
            let existing = await center.pendingNotificationRequests()
            let stale = existing.map(\.identifier).filter { $0.hasPrefix(prefix) || $0 == dailyID }
            center.removePendingNotificationRequests(withIdentifiers: stale)
            for request in wanted {
                try? await center.add(request)
            }
        }
    }

    static func scheduledRequests(
        in snapshot: AppSnapshot,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [UNNotificationRequest] {
        pendingRequests(in: snapshot, now: now, calendar: calendar) + dailyRequests(in: snapshot, calendar: calendar)
    }

    static func pendingRequests(
        in snapshot: AppSnapshot,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [UNNotificationRequest] {
        snapshot.categories
            .flatMap { category in
                category.items.map { (category, $0) }
            }
            .compactMap { category, item in
                guard item.status == .active, let when = item.reminderAt, when > now else { return nil }
                let content = UNMutableNotificationContent()
                content.title = item.title
                if let due = FocusItemDetail.deadlineLine(for: item, now: when, calendar: calendar) {
                    content.body = due
                } else {
                    content.body = "Still on your list"
                }
                content.sound = .default
                content.userInfo = ["url": "prioritybuddy://category/\(category.id.uuidString)"]
                let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: when)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                return UNNotificationRequest(
                    identifier: prefix + item.id.uuidString,
                    content: content,
                    trigger: trigger
                )
            }
    }

    static func dailyRequests(
        in snapshot: AppSnapshot,
        calendar: Calendar = .current
    ) -> [UNNotificationRequest] {
        guard snapshot.preferences.reminderEnabled else { return [] }
        let minute = snapshot.preferences.reminderMinuteOfDay
        let content = UNMutableNotificationContent()
        content.title = "Today"
        content.body = WidgetContent.dailyNotificationBody(snapshot: snapshot, calendar: calendar)
        content.sound = .default
        content.userInfo = ["url": "prioritybuddy://today"]
        var parts = DateComponents()
        parts.hour = min(max(minute / 60, 0), 23)
        parts.minute = min(max(minute % 60, 0), 59)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
        return [UNNotificationRequest(identifier: dailyID, content: content, trigger: trigger)]
    }
}
