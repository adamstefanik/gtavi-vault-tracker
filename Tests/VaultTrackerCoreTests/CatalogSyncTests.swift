import Foundation
import XCTest
@testable import VaultTrackerCore

/// Answers 200 with the given data, or behaves like a device without a network when there is none.
private struct FixedClient: HTTPClient {
    let data: Data?
    func get(_ url: URL) async throws -> (data: Data, status: Int) {
        guard let data else { throw URLError(.notConnectedToInternet) }
        return (data, 200)
    }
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


    func testInvalidRemoteDataKeepsDataAndShowsFailureBanner() async {
        let repository = makeRepository()
        let model = VaultListViewModel(repository: repository)
        service.remote = .failure(CatalogSyncError.invalidData)
        await model.sync()
        XCTAssertEqual(repository.syncStatus, .failed("Received invalid intel."))
        XCTAssertEqual(model.syncBanner, "SYNC FAILED // CACHED INTEL")
        XCTAssertEqual(repository.vaults.map(\.id), ["a"])
        XCTAssertNil(repository.lastSync)
    }

    /// Real service and real files: what was synced online is still there on an offline launch.
    func testSyncedCatalogSurvivesOfflineRestart() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let data = try JSONEncoder().encode(makeCatalog(version: 5, ["a", "b"]))
        func launch(_ client: any HTTPClient) -> VaultRepository {
            let repository = VaultRepository(
                persistence: persistence,
                catalogService: CatalogService(client: client, directory: directory),
                bundledCatalog: { makeCatalog(["a"]) })
            repository.load()
            return repository
        }

        await launch(FixedClient(data: data)).sync()
        let offline = launch(FixedClient(data: nil))
        await offline.sync()

        XCTAssertEqual(offline.catalog?.version, 5)
        XCTAssertEqual(offline.vaults.map(\.id), ["a", "b"])
        XCTAssertEqual(offline.syncStatus, .offline)
        XCTAssertNotNil(offline.lastSync)
    }
}
