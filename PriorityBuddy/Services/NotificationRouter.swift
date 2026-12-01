import Foundation
import UserNotifications

/// Opens the shortlist when a local notification is tapped.
@MainActor
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationRouter()

    private var session: AppSession?

    static func bind(_ session: AppSession) {
        shared.session = session
        UNUserNotificationCenter.current().delegate = shared
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard
            let raw = response.notification.request.content.userInfo["url"] as? String,
            let url = URL(string: raw)
        else { return }
        await MainActor.run {
            Self.shared.session?.handle(url: url)
        }
    }
}
