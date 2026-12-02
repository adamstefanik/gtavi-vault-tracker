import Foundation
import Observation

/// Result of switching a reminder on or off; the UI turns it into a hint.
public enum ReminderOutcome: Equatable, Sendable {
    case scheduled, cancelled
    /// The master switch in Settings is off.
    case disabled
    case permissionDenied
    case noWindow
    case failed
}

/// Heist window reminders: master switch, system permission and scheduling in one place.
@MainActor @Observable
public final class ReminderCenter {
    public static let testReminderId = "reminder-test"

    /// Master switch from Settings.
    public private(set) var isEnabled: Bool
    public private(set) var permission: NotificationPermission = .notDetermined

    private let notifications: any NotificationServicing
    private let repository: VaultRepository
    private let persistence: any PersistenceServicing

    public init(notifications: any NotificationServicing, repository: VaultRepository, persistence: any PersistenceServicing) {
        self.notifications = notifications
        self.repository = repository
        self.persistence = persistence
        isEnabled = persistence.loadSettings().notificationsEnabled
    }

    public static func reminderId(for vaultId: String) -> String { "reminder-\(vaultId)" }

    public func refreshPermission() async {
        permission = await notifications.permission()
    }

    // MARK: Per vault

    public func isReminderOn(_ vault: Vault) -> Bool {
        isEnabled && repository.isReminderOn(vault.id)
    }

    @discardableResult
    public func setReminder(for vault: Vault, on: Bool) async -> ReminderOutcome {
        guard on else {
            notifications.cancel(id: Self.reminderId(for: vault.id))
            repository.setReminder(vault.id, on: false)
            return .cancelled
        }
        guard isEnabled else { return .disabled }
        guard let window = vault.reminderWindow, let time = ReminderTime.reminder(forWindow: window) else { return .noWindow }
        guard await ensurePermission() else { return .permissionDenied }
        do {
            try await schedule(vault, window: window, time: time)
            repository.setReminder(vault.id, on: true)
            return .scheduled
        } catch {
            return .failed
        }
    }

    // MARK: Master switch

    /// Switching on asks for permission and fails (stays off) when the user denies it.
    @discardableResult
    public func setEnabled(_ on: Bool) async -> Bool {
        if on {
            guard await ensurePermission() else { return false }
            isEnabled = true
            saveSettings()
            await syncSchedule()
        } else {
            isEnabled = false
            saveSettings()
            notifications.cancelAll()
        }
        return true
    }

    /// Registers the reminders again from the current catalog: at launch, when the app comes back to the
    /// foreground and after a sync, because a window may have changed. Never asks for permission.
    public func syncSchedule() async {
        await refreshPermission()
        let known = Set(repository.vaults.map(\.id))
        for staleId in repository.userState.reminderIds.subtracting(known) {
            notifications.cancel(id: Self.reminderId(for: staleId))
        }
        for vault in repository.vaults {
            guard isEnabled, permission == .granted, repository.isReminderOn(vault.id),
                  let window = vault.reminderWindow, let time = ReminderTime.reminder(forWindow: window) else {
                notifications.cancel(id: Self.reminderId(for: vault.id))
                continue
            }
            try? await schedule(vault, window: window, time: time)
        }
    }

    /// For "Reset progress": removes every pending notification.
    public func cancelAll() {
        notifications.cancelAll()
    }

    /// Debug helper: a test notification after a few seconds.
    @discardableResult
    public func sendTest(after seconds: Double = 10) async -> ReminderOutcome {
        guard isEnabled else { return .disabled }
        guard await ensurePermission() else { return .permissionDenied }
        do {
            try await notifications.schedule(
                id: Self.testReminderId, title: "TEST // HEIST WINDOW",
                body: "Reminders work. The cash truck window opens soon.", after: seconds)
            return .scheduled
        } catch {
            return .failed
        }
    }

    // MARK: Private

    private func ensurePermission() async -> Bool {
        await refreshPermission()
        if permission == .notDetermined {
            _ = await notifications.requestAuthorization()
            await refreshPermission()
        }
        return permission == .granted
    }

    private func schedule(_ vault: Vault, window: String, time: ReminderTime) async throws {
        try await notifications.scheduleDaily(
            id: Self.reminderId(for: vault.id),
            title: "\(vault.name.uppercased()) // WINDOW OPENS SOON",
            body: "Cash truck window \(window) opens in \(ReminderTime.leadMinutes) min. Get in position.",
            hour: time.hour, minute: time.minute)
    }

    private func saveSettings() {
        var settings = persistence.loadSettings()
        settings.notificationsEnabled = isEnabled
        try? persistence.saveSettings(settings)
    }
}
