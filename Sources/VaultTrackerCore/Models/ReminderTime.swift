import Foundation

/// Local time of day of a heist window reminder.
public struct ReminderTime: Equatable, Sendable {
    /// The reminder fires this long before the window opens.
    public static let leadMinutes = 15

    public let hour: Int
    public let minute: Int

    public var label: String { String(format: "%02d:%02d", hour, minute) }

    /// Start of a window such as "14:00 - 16:00" -> 14:00. Nil when there is no valid time in the text.
    public static func windowStart(_ window: String) -> ReminderTime? {
        guard let match = window.firstMatch(of: /(\d{1,2}):(\d{2})/),
              let hour = Int(match.output.1), let minute = Int(match.output.2),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return ReminderTime(hour: hour, minute: minute)
    }

    /// Reminder for a window, `leadMinutes` before it opens: "14:00 - 16:00" -> 13:45. Wraps over midnight.
    public static func reminder(forWindow window: String) -> ReminderTime? {
        guard let start = windowStart(window) else { return nil }
        let minutes = (start.hour * 60 + start.minute - leadMinutes + 24 * 60) % (24 * 60)
        return ReminderTime(hour: minutes / 60, minute: minutes % 60)
    }
}

extension Vault {
    /// Window of the first heist step that has one, e.g. "14:00 - 16:00".
    public var reminderWindow: String? { heistPlan.compactMap(\.window).first }
}
