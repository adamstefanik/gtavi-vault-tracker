import XCTest
@testable import VaultTrackerCore

@MainActor
final class VaultListViewModelTests: XCTestCase {
    private func makeModel(robbed count: Int) throws -> VaultListViewModel {
        let persistence = MockPersistence()
        let ids = try BundledCatalog.load().vaults.map(\.id)
        persistence.state.robbedIds = Set(ids.prefix(count))
        let repository = VaultRepository(persistence: persistence)
        repository.load()
        return VaultListViewModel(repository: repository)
    }

    func testNothingRobbed() throws {
        let model = try makeModel(robbed: 0)
        XCTAssertEqual(model.cleared, 0)
        XCTAssertEqual(model.trophyCaption, "5 more targets to unlock trophy")
        XCTAssertEqual(model.trophyProgress, 0)
    }

    func testFourRobbed() throws {
        let model = try makeModel(robbed: 4)
        XCTAssertEqual(model.trophyCount, 4)
        XCTAssertEqual(model.trophyCaption, "1 more target to unlock trophy")
        XCTAssertFalse(model.isTrophyUnlocked)
    }

    func testFiveRobbedUnlocksTrophy() throws {
        let model = try makeModel(robbed: 5)
        XCTAssertTrue(model.isTrophyUnlocked)
        XCTAssertEqual(model.trophyCaption, "UNLOCKED")
    }

    func testEightRobbedCapsTrophyProgress() throws {
        let model = try makeModel(robbed: 8)
        XCTAssertEqual(model.trophyCount, 5)
        XCTAssertEqual(model.trophyProgress, 1)
    }

    func testToggleUpdatesEverythingAndUnlockFiresOnce() throws {
        let model = try makeModel(robbed: 4)
        let last = try XCTUnwrap(model.vaults.last)
        model.toggleRobbed(last)
        XCTAssertEqual(model.cleared, 5)
        XCTAssertEqual(model.status(of: last), "ROBBED")
        XCTAssertEqual(model.trophyUnlockCount, 1)
        model.toggleRobbed(try XCTUnwrap(model.vaults.first { !model.isRobbed($0) }))
        XCTAssertEqual(model.trophyUnlockCount, 1)
    }


    func testEmptyCatalogHasNoProgress() {
        let repository = VaultRepository(persistence: MockPersistence(), bundledCatalog: { makeCatalog([]) })
        repository.load()
        let model = VaultListViewModel(repository: repository)
        XCTAssertEqual(model.phase, .empty)
        XCTAssertEqual(model.cleared, 0)
        XCTAssertEqual(model.trophyProgress, 0)
    }

    func testRobbedVaultRemovedFromCatalogDoesNotCount() {
        let persistence = MockPersistence()
        persistence.state.robbedIds = ["a", "gone"]
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalog(["a", "b"]) })
        repository.load()
        let model = VaultListViewModel(repository: repository)
        XCTAssertEqual(model.cleared, 1)
        XCTAssertEqual(model.trophyCount, 1)
    }
}
