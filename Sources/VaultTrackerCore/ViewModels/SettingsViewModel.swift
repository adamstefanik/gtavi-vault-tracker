import Foundation
import Observation

@MainActor @Observable
public final class SettingsViewModel {
    public static let testReminderDelay = 10.0

    /// Shown under the notifications switch after a failed attempt to switch it on.
    public private(set) var notificationHint: String?
    /// Result of the debug test reminder.
    public private(set) var testMessage: String?

    private let repository: VaultRepository
    private let reminders: ReminderCenter

    public init(repository: VaultRepository, reminders: ReminderCenter) {
        self.repository = repository
        self.reminders = reminders
    }

    // MARK: Sync

    public var isSyncing: Bool { repository.syncStatus == .syncing }
    public var catalogVersionLabel: String { repository.catalog.map { "v\($0.version)" } ?? "—" }

    public var lastSyncLabel: String {
        guard let date = repository.lastSync else { return "NEVER" }
        return date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(Locale(identifier: "en_US")))
    }

    public var networkLabel: String {
        switch repository.syncStatus {
        case .idle: "NOT CHECKED YET"
        case .syncing: "SYNCING…"
        case .synced: "ONLINE"
        case .offline: "OFFLINE // CACHED INTEL"
        case .failed: "SYNC FAILED // CACHED INTEL"
        }
    }

    public var isNetworkProblem: Bool {
        switch repository.syncStatus {
        case .offline, .failed: true
        default: false
        }
    }

    /// Fetches the catalog; reminders are registered again because a window may have changed.
    public func syncNow() async {
        await repository.sync()
        await reminders.syncSchedule()
    }

    // MARK: Notifications

    public var notificationsEnabled: Bool { reminders.isEnabled }

    public var notificationStatus: String {
        switch reminders.permission {
        case .granted: "ALLOWED"
        case .denied: "BLOCKED IN SYSTEM SETTINGS"
        case .notDetermined: "NOT ASKED YET"
        }
    }

    public var notificationsBlocked: Bool { reminders.permission == .denied }

    public func setNotifications(_ on: Bool) async {
        let changed = await reminders.setEnabled(on)
        notificationHint = on && !changed ? "Notifications are blocked. Allow them in system settings." : nil
    }

    /// Reads the permission again, e.g. when the app returns from the system settings.
    public func refresh() async {
        await reminders.refreshPermission()
    }

    public func sendTestReminder() async {
        let outcome = await reminders.sendTest(after: Self.testReminderDelay)
        testMessage = switch outcome {
        case .scheduled: "Test reminder in \(Int(Self.testReminderDelay)) s."
        case .disabled: "Reminders are switched off."
        case .permissionDenied: "Notifications are blocked in system settings."
        case .noWindow, .failed, .cancelled: "Test reminder could not be scheduled."
        }
    }

    // MARK: Data

    /// Clears the user's progress and pending reminders. App settings are kept.
    public func resetProgress() {
        reminders.cancelAll()
        repository.reset()
    }
}
