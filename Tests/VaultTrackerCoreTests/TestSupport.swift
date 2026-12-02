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
          swatResponseSeconds: 60, cctvCameras: 1, armoredGuards: 1, entryVector: "Roof", lootType: "Cash",
          getawayStrategy: "Boat", defaultIntelNote: "Default \(id)", coordinates: Coordinate(lat: 25, lng: -80),
          heistPlan: plan)
}

func makeCatalog(version: Int = 1, _ ids: [String]) -> Catalog {
    Catalog(version: version, updatedAt: "2026-12-01", vaults: ids.map { makeVault($0) }, pois: [])
}
