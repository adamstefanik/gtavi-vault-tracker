import Foundation
import XCTest
@testable import VaultTrackerCore

private final class MockCatalogService: CatalogServicing, @unchecked Sendable {
    var remote: Result<Catalog, any Error> = .failure(CatalogSyncError.offline)
    var cache: Catalog?
    var syncDate: Date?

    func fetchRemote() async throws -> Catalog { try remote.get() }
    func cachedCatalog() -> Catalog? { cache }
    func saveToCache(_ catalog: Catalog) throws { cache = catalog }
    func lastSync() -> Date? { syncDate }
    func saveLastSync(_ date: Date) throws { syncDate = date }
}

@MainActor
final class CatalogSyncTests: XCTestCase {
    private let service = MockCatalogService()
    private let persistence = MockPersistence()

    private func makeRepository(bundledVersion: Int = 1) -> VaultRepository {
        let repository = VaultRepository(
            persistence: persistence, catalogService: service,
            bundledCatalog: { makeCatalog(version: bundledVersion, ["a"]) })
        repository.load()
        return repository
    }

    func testStartsFromBundleThenCache() {
        XCTAssertEqual(makeRepository().catalog?.version, 1)
        service.cache = makeCatalog(version: 2, ["a", "b"])
        XCTAssertEqual(makeRepository().catalog?.version, 2)
    }

    func testNewerBundleBeatsOldCache() {
        service.cache = makeCatalog(version: 2, ["a"])
        XCTAssertEqual(makeRepository(bundledVersion: 3).catalog?.version, 3)
    }

    func testHigherRemoteVersionIsAppliedAndCachedWithoutTouchingUserState() async {
        let repository = makeRepository()
        repository.toggleRobbed("a")
        let before = repository.userState
        service.remote = .success(makeCatalog(version: 2, ["a", "b"]))
        await repository.sync()
        XCTAssertEqual(repository.vaults.map(\.id), ["a", "b"])
        XCTAssertEqual(service.cache?.version, 2)
        XCTAssertEqual(repository.userState, before)
        XCTAssertEqual(repository.syncStatus, .synced)
        XCTAssertNotNil(repository.lastSync)
    }

    func testSameOrLowerRemoteVersionIsIgnored() async {
        let repository = makeRepository(bundledVersion: 2)
        for version in [1, 2] {
            service.remote = .success(makeCatalog(version: version, ["x"]))
            await repository.sync()
            XCTAssertEqual(repository.vaults.map(\.id), ["a"])
        }
        XCTAssertNil(service.cache)
        XCTAssertNotNil(service.syncDate)
    }

    func testOfflineKeepsDataAndShowsBanner() async {
        let repository = makeRepository()
        let model = VaultListViewModel(repository: repository)
        await model.sync()
        XCTAssertEqual(repository.phase, .loaded)
        XCTAssertEqual(model.syncBanner, "OFFLINE // CACHED INTEL")
        XCTAssertNil(repository.lastSync)
        service.remote = .success(makeCatalog(["a"]))
        await model.sync()
        XCTAssertNil(model.syncBanner)
    }

    func testServerErrorKeepsData() async {
        let repository = makeRepository()
        service.remote = .failure(CatalogSyncError.badStatus(500))
        await repository.sync()
        XCTAssertEqual(repository.syncStatus, .failed("Server returned 500."))
        XCTAssertEqual(repository.phase, .loaded)
    }

    func testCancelledSyncIsNotReportedAsFailure() async {
        let repository = makeRepository()
        service.remote = .failure(CancellationError())
        await repository.sync()
        XCTAssertEqual(repository.syncStatus, .idle)
    }
}
