import Foundation
import Observation

public enum LoadPhase: Equatable, Sendable {
    case loading, loaded, empty
    case error(String)
}

public enum SyncStatus: Equatable, Sendable {
    case idle, syncing, synced, offline
    case failed(String)
}

/// Single source of truth: joins the read-only catalog with the user's own state by vault id.
@MainActor @Observable
public final class VaultRepository {
    public private(set) var phase: LoadPhase = .loading
    public private(set) var catalog: Catalog?
    public private(set) var userState = UserState()
    public private(set) var syncStatus: SyncStatus = .idle
    public private(set) var lastSync: Date?
    /// Set when the last write to disk failed; the UI shows it and then clears it.
    public var saveError: String?

    private let persistence: any PersistenceServicing
    private let catalogService: (any CatalogServicing)?
    private let bundledCatalog: @Sendable () throws -> Catalog
    private let now: @Sendable () -> Date

    public init(
        persistence: any PersistenceServicing,
        catalogService: (any CatalogServicing)? = nil,
        bundledCatalog: @escaping @Sendable () throws -> Catalog = { try BundledCatalog.load() },
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.persistence = persistence
        self.catalogService = catalogService
        self.bundledCatalog = bundledCatalog
        self.now = now
    }

    /// Loads local data only, so the app is usable immediately and fully offline.
    public func load() {
        userState = persistence.loadUserState()
        lastSync = catalogService?.lastSync()
        // An app update can ship a newer catalog than the cached one, so take the higher version.
        let candidates = [catalogService?.cachedCatalog(), try? bundledCatalog()].compactMap { $0 }
        if let newest = candidates.max(by: { $0.version < $1.version }) {
            apply(newest)
        } else {
            phase = .error("Vault intel could not be loaded.")
        }
    }

    /// Fetches the remote catalog and applies it when its version is higher. Never touches the user state.
    public func sync() async {
        guard let catalogService, syncStatus != .syncing else { return }
        let previous = syncStatus
        syncStatus = .syncing
        do {
            let remote = try await catalogService.fetchRemote()
            if remote.version > (catalog?.version ?? 0) {
                apply(remote)
                try? catalogService.saveToCache(remote)
            }
            let date = now()
            lastSync = date
            try? catalogService.saveLastSync(date)
            syncStatus = .synced
        } catch is CancellationError {
            syncStatus = previous
        } catch CatalogSyncError.offline {
            syncStatus = .offline
        } catch CatalogSyncError.badStatus(let code) {
            syncStatus = .failed("Server returned \(code).")
        } catch {
            syncStatus = .failed("Received invalid intel.")
        }
    }

    func apply(_ newCatalog: Catalog) {
        catalog = newCatalog
        phase = newCatalog.vaults.isEmpty ? .empty : .loaded
    }

    // MARK: Reading

    public var vaults: [Vault] { catalog?.vaults ?? [] }
    public var pois: [POI] { catalog?.pois ?? [] }
    /// State of vaults removed from the catalog stays stored but is not counted.
    public var robbedVaults: [Vault] { vaults.filter { userState.robbedIds.contains($0.id) } }
    public var waypoint: Vault? { userState.waypointId.flatMap(vault) }

    public func vault(id: String) -> Vault? { vaults.first { $0.id == id } }
    public func isRobbed(_ id: String) -> Bool { userState.robbedIds.contains(id) }
    public func isBookmarked(_ id: String) -> Bool { userState.bookmarkedIds.contains(id) }
    public func isReminderOn(_ id: String) -> Bool { userState.reminderIds.contains(id) }
    /// Vaults in the catalog with a reminder switched on.
    public var reminderVaults: [Vault] { vaults.filter { userState.reminderIds.contains($0.id) } }
    public func note(for id: String) -> String {
        userState.intelNotes[id] ?? vault(id: id)?.defaultIntelNote ?? ""
    }

    // MARK: Actions

    public func toggleRobbed(_ id: String) {
        if userState.robbedIds.remove(id) != nil {
            userState.robbedAt[id] = nil
        } else {
            userState.robbedIds.insert(id)
            userState.robbedAt[id] = now()
        }
        save()
    }

    public func setReminder(_ id: String, on: Bool) {
        if on { userState.reminderIds.insert(id) } else { userState.reminderIds.remove(id) }
        save()
    }

    public func toggleBookmark(_ id: String) {
        if userState.bookmarkedIds.remove(id) == nil { userState.bookmarkedIds.insert(id) }
        save()
    }

    public func updateNote(_ text: String, for id: String) {
        guard note(for: id) != text else { return }
        userState.intelNotes[id] = text
        save()
    }

    public func setWaypoint(_ id: String?) {
        userState.waypointId = id
        save()
    }

    public func reset() {
        userState = UserState()
        save()
    }

    private func save() {
        do {
            try persistence.saveUserState(userState)
            saveError = nil
        } catch {
            saveError = "Progress could not be saved."
        }
    }
}
