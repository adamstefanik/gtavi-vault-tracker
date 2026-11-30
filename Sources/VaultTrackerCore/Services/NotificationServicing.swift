import Foundation

public protocol NotificationServicing {
    func requestAuthorization() async -> Bool
    /// Schedules a one-shot reminder, replacing any pending one with the same id.
    func schedule(id: String, title: String, body: String, after seconds: Double) async throws
    func cancel(id: String)
}
