import Foundation

/// Preferences of the app itself. Unlike `UserState` they are not progress, so "Reset progress" keeps them.
public struct AppSettings: Codable, Equatable, Sendable {
    /// Master switch for heist window reminders.
    public var notificationsEnabled = true

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        notificationsEnabled = try values.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? true
    }
}
