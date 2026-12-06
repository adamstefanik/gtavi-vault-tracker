import Foundation
@testable import VaultTrackerCore

final class MockPersistence: PersistenceServicing, @unchecked Sendable {
    var state = UserState()
    var settings = AppSettings()
    var saveCount = 0
    var failsOnSave = false

    func loadUserState() -> UserState { state }
    func loadSettings() -> AppSettings { settings }
    func saveSettings(_ settings: AppSettings) throws { self.settings = settings }
    func saveUserState(_ state: UserState) throws {
        if failsOnSave { throw CocoaError(.fileWriteOutOfSpace) }
        self.state = state
        saveCount += 1
    }
}

func makeVault(_ id: String, tier: SecurityTier = .low, name: String? = nil, plan: [HeistStep] = []) -> Vault {
    Vault(id: id, contractNo: 1, name: name ?? "Vault \(id)", location: "Location \(id)", region: "Region",
          securityTier: tier, baseStatus: .readyForBreach, priority: .alpha, payoutMin: 100_000, payoutMax: 200_000,
          swatResponseSeconds: 60, cctvCameras: 1, armoredGuards: 1, entryVector: "Roof", backEntryPossible: nil, lootType: "Cash",
          getawayStrategy: "Boat", defaultIntelNote: "Default \(id)", coordinates: Coordinate(lat: 25, lng: -80),
          heistPlan: plan)
}

func makeCatalog(version: Int = 1, _ ids: [String]) -> Catalog {
    Catalog(version: version, updatedAt: "2026-12-01", vaults: ids.map { makeVault($0) })
}

@MainActor
final class MockNotificationService: NotificationServicing {
    struct Daily: Equatable {
        let id: String
        let hour: Int
        let minute: Int
    }

    var currentPermission: NotificationPermission = .notDetermined
    /// What the system prompt answers when the permission is still undecided.
    var userAllows = true
    var failsToSchedule = false
    private(set) var promptCount = 0
    private(set) var daily: [Daily] = []
    private(set) var oneShots: [(id: String, seconds: Double)] = []
    private(set) var cancelled: [String] = []
    private(set) var cancelAllCount = 0

    func permission() async -> NotificationPermission { currentPermission }

    func requestAuthorization() async -> Bool {
        promptCount += 1
        currentPermission = userAllows ? .granted : .denied
        return userAllows
    }

    func schedule(id: String, title: String, body: String, after seconds: Double) async throws {
        if failsToSchedule { throw CocoaError(.fileWriteUnknown) }
        oneShots.append((id, seconds))
    }

    func scheduleDaily(id: String, title: String, body: String, hour: Int, minute: Int) async throws {
        if failsToSchedule { throw CocoaError(.fileWriteUnknown) }
        daily.removeAll { $0.id == id }
        daily.append(Daily(id: id, hour: hour, minute: minute))
    }

    func cancel(id: String) {
        cancelled.append(id)
        daily.removeAll { $0.id == id }
    }

    func cancelAll() {
        cancelAllCount += 1
        daily.removeAll()
    }
}

/// A catalog whose vault "a" has a heist step with a time window.
func makeCatalogWithWindow(_ window: String? = "14:00 - 16:00") -> Catalog {
    let step = HeistStep(step: 1, title: "Follow the Cash Truck", window: window, timeEst: nil, tag: nil, tagColor: nil, description: "")
    return Catalog(version: 1, updatedAt: "2026-12-01",
                   vaults: [makeVault("a", plan: [step]), makeVault("b")])
}

final class MockCatalogService: CatalogServicing, @unchecked Sendable {
    var remote: Result<Catalog, any Error> = .failure(CatalogSyncError.offline)
    var cache: Catalog?
    var syncDate: Date?

    func fetchRemote() async throws -> Catalog { try remote.get() }
    func cachedCatalog() -> Catalog? { cache }
    func saveToCache(_ catalog: Catalog) throws { cache = catalog }
    func lastSync() -> Date? { syncDate }
    func saveLastSync(_ date: Date) throws { syncDate = date }
}
