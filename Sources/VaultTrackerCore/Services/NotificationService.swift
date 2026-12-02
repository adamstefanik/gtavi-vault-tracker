import Foundation
import UserNotifications

/// Shows notifications as banners even while the app is open; by default iOS would hide them.
private final class ForegroundPresenter: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

/// Real `NotificationServicing` backed by `UNUserNotificationCenter`.
@MainActor
public final class NotificationService: NotificationServicing {
    private let center: UNUserNotificationCenter
    // The center keeps only a weak reference to its delegate, so one instance lives for the whole run.
    private static let presenter = ForegroundPresenter()

    public init(center: UNUserNotificationCenter = .current()) {
        self.center = center
        center.delegate = Self.presenter
    }

    public func permission() async -> NotificationPermission {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: .notDetermined
        case .denied: .denied
        default: .granted
        }
    }

    public func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    public func schedule(id: String, title: String, body: String, after seconds: Double) async throws {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        try await center.add(UNNotificationRequest(identifier: id, content: content(title, body), trigger: trigger))
    }

    public func scheduleDaily(id: String, title: String, body: String, hour: Int, minute: Int) async throws {
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        try await center.add(UNNotificationRequest(identifier: id, content: content(title, body), trigger: trigger))
    }

    public func cancel(id: String) {
        center.removePendingNotificationRequests(withIdentifiers: [id])
    }

    public func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    private func content(_ title: String, _ body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        return content
    }
}
