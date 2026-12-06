import XCTest
@testable import VaultTrackerCore

@MainActor
final class SettingsViewModelTests: XCTestCase {
    private let persistence = MockPersistence()
    private let catalogService = MockCatalogService()
    private var repository: VaultRepository!
    private var model: SettingsViewModel!

    override func setUp() async throws {
        repository = VaultRepository(
            persistence: persistence, catalogService: catalogService,
            bundledCatalog: { makeCatalog(["a", "b"]) }, now: { Date(timeIntervalSince1970: 1_764_000_000) })
        repository.load()
        model = SettingsViewModel(repository: repository)
    }

    // MARK: Sync

    func testCatalogVersionAndNeverSynced() {
        XCTAssertEqual(model.catalogVersionLabel, "v1")
        XCTAssertEqual(model.lastSyncLabel, "NEVER")
        XCTAssertEqual(model.networkLabel, "NOT CHECKED YET")
        XCTAssertFalse(model.isNetworkProblem)
    }

    func testSyncNowShowsOnlineVersionAndLastSyncTime() async {
        catalogService.remote = .success(makeCatalog(version: 3, ["a", "b"]))
        await model.syncNow()
        XCTAssertEqual(model.catalogVersionLabel, "v3")
        XCTAssertEqual(model.networkLabel, "ONLINE")
        XCTAssertTrue(model.lastSyncLabel.contains("2025"), model.lastSyncLabel)
        XCTAssertFalse(model.isSyncing)
    }

    func testSyncNowOfflineKeepsCachedIntel() async {
        await model.syncNow()
        XCTAssertEqual(model.networkLabel, "OFFLINE // CACHED INTEL")
        XCTAssertTrue(model.isNetworkProblem)
        XCTAssertEqual(model.catalogVersionLabel, "v1")
        XCTAssertEqual(model.lastSyncLabel, "NEVER")
    }

    func testSyncFailureIsShownAsProblem() async {
        catalogService.remote = .failure(CatalogSyncError.badStatus(500))
        await model.syncNow()
        XCTAssertEqual(model.networkLabel, "SYNC FAILED // CACHED INTEL")
        XCTAssertTrue(model.isNetworkProblem)
    }

    // MARK: Reset

    func testResetClearsProgress() {
        repository.toggleRobbed("a")
        repository.toggleBookmark("b")
        model.resetProgress()
        XCTAssertEqual(persistence.state, UserState())
        XCTAssertTrue(repository.robbedVaults.isEmpty)
    }

    // MARK: About

    func testAboutInfo() {
        XCTAssertEqual(AppInfo.disclaimer, "Unofficial fan project. Not affiliated with Rockstar Games.")
        XCTAssertEqual(AppInfo.authors.count, 2)
        XCTAssertFalse(AppInfo.versionLabel().isEmpty)
    }
}
