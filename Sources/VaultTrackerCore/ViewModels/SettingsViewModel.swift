import Foundation
import Observation

@MainActor @Observable
public final class SettingsViewModel {
    private let repository: VaultRepository
    public init(repository: VaultRepository) {
        self.repository = repository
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

    public func syncNow() async {
        await repository.sync()
    }

    // MARK: Data

    /// Clears the user's progress: robbed vaults and notes.
    public func resetProgress() {
        repository.reset()
    }
}
