import Foundation

public enum NotificationPermission: Equatable, Sendable {
    case notDetermined, denied, granted
}

@MainActor
public protocol NotificationServicing {
    /// Current permission, without asking the user.
    func permission() async -> NotificationPermission
    /// Shows the system prompt if the user has not decided yet. Returns false when denied.
    func requestAuthorization() async -> Bool
    /// Schedules a one-shot notification, replacing any pending one with the same id.
    func schedule(id: String, title: String, body: String, after seconds: Double) async throws
    /// Schedules a notification that repeats every day at the given local time, replacing any pending one with the same id.
    func scheduleDaily(id: String, title: String, body: String, hour: Int, minute: Int) async throws
    func cancel(id: String)
    func cancelAll()
}
