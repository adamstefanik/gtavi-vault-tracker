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
        XCTAssertEqual(model.clearedLabel, "0 / 8 CLEARED")
        XCTAssertEqual(model.cleanCashLabel, "$0")
        XCTAssertEqual(model.trophyCaption, "5 more targets to unlock trophy")
        XCTAssertEqual(model.completionProgress, 0)
    }

    func testFourRobbed() throws {
        let model = try makeModel(robbed: 4)
        XCTAssertEqual(model.trophyLabel, "4/5")
        XCTAssertEqual(model.trophyCaption, "1 more target to unlock trophy")
        XCTAssertFalse(model.isTrophyUnlocked)
        XCTAssertEqual(model.completionLabel, "50%")
    }

    func testFiveRobbedUnlocksTrophy() throws {
        let model = try makeModel(robbed: 5)
        XCTAssertTrue(model.isTrophyUnlocked)
        XCTAssertEqual(model.trophyCaption, "UNLOCKED")
        XCTAssertEqual(model.completionLabel, "63%")
    }

    func testEightRobbedCapsTrophyProgress() throws {
        let model = try makeModel(robbed: 8)
        XCTAssertEqual(model.trophyLabel, "5/5")
        XCTAssertEqual(model.trophyProgress, 1)
        XCTAssertEqual(model.completionProgress, 1)
    }

    func testCleanCashIsEightyFivePercentOfAveragePayout() throws {
        // Pacific Reserve: (250k + 450k) / 2 * 0.85, Lombank: (180k + 320k) / 2 * 0.85
        XCTAssertEqual(try makeModel(robbed: 1).cleanCashLabel, "$297,500")
        XCTAssertEqual(try makeModel(robbed: 2).cleanCashLabel, "$510,000")
    }

    func testFilterCounts() throws {
        let model = try makeModel(robbed: 3)
        XCTAssertEqual(VaultFilter.allCases.map(model.label), ["ALL (8)", "AVAILABLE (5)", "ROBBED (3)", "HIGH SEC (3)"])
    }

    func testEmptyFilterResult() throws {
        let model = try makeModel(robbed: 0)
        model.filter = .robbed
        XCTAssertTrue(model.visibleVaults.isEmpty)
    }

    func testSearchIgnoresCaseAndCombinesWithFilter() throws {
        let model = try makeModel(robbed: 0)
        model.searchText = " fleeca "
        XCTAssertEqual(model.visibleVaults.count, 3)
        model.filter = .highSec
        XCTAssertTrue(model.visibleVaults.isEmpty)
    }

    func testToggleUpdatesEverythingAndUnlockFiresOnce() throws {
        let model = try makeModel(robbed: 4)
        let last = try XCTUnwrap(model.visibleVaults.last)
        model.toggleRobbed(last)
        XCTAssertEqual(model.clearedLabel, "5 / 8 CLEARED")
        XCTAssertEqual(model.status(of: last), "ROBBED")
        XCTAssertEqual(model.trophyUnlockCount, 1)
        model.toggleRobbed(try XCTUnwrap(model.visibleVaults.first { !model.isRobbed($0) }))
        XCTAssertEqual(model.trophyUnlockCount, 1)
    }


    func testFiltersShowMatchingVaults() throws {
        let model = try makeModel(robbed: 3)
        model.filter = .robbed
        XCTAssertEqual(model.visibleVaults.count, 3)
        XCTAssertTrue(model.visibleVaults.allSatisfy(model.isRobbed))
        model.filter = .available
        XCTAssertEqual(model.visibleVaults.count, 5)
        XCTAssertFalse(model.visibleVaults.contains(where: model.isRobbed))
        model.filter = .highSec
        XCTAssertTrue(model.visibleVaults.allSatisfy { $0.securityTier == .high })
    }

    func testEmptyCatalogHasNoProgress() {
        let repository = VaultRepository(persistence: MockPersistence(), bundledCatalog: { makeCatalog([]) })
        repository.load()
        let model = VaultListViewModel(repository: repository)
        XCTAssertEqual(model.phase, .empty)
        XCTAssertEqual(model.clearedLabel, "0 / 0 CLEARED")
        XCTAssertEqual(model.completionProgress, 0)
    }

    func testRobbedVaultRemovedFromCatalogDoesNotCount() {
        let persistence = MockPersistence()
        persistence.state.robbedIds = ["a", "gone"]
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalog(["a", "b"]) })
        repository.load()
        let model = VaultListViewModel(repository: repository)
        XCTAssertEqual(model.clearedLabel, "1 / 2 CLEARED")
        XCTAssertEqual(model.trophyLabel, "1/5")
        // (100k + 200k) / 2 * 0.85
        XCTAssertEqual(model.cleanCashLabel, "$127,500")
    }
}
