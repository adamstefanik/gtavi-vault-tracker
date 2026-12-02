import Foundation
import XCTest
@testable import VaultTrackerCore

@MainActor
final class VaultRepositoryTests: XCTestCase {
    private func makeRepository(_ persistence: MockPersistence, ids: [String] = ["a", "b"]) -> VaultRepository {
        let repository = VaultRepository(
            persistence: persistence,
            bundledCatalog: { makeCatalog(ids) },
            now: { Date(timeIntervalSinceReferenceDate: 42) }
        )
        repository.load()
        return repository
    }

    func testFreshInstallHasNothingRobbed() {
        let repository = makeRepository(MockPersistence())
        XCTAssertEqual(repository.phase, .loaded)
        XCTAssertTrue(repository.robbedVaults.isEmpty)
    }

    func testToggleRobbedStoresDateAndPersists() {
        let persistence = MockPersistence()
        let repository = makeRepository(persistence)
        repository.toggleRobbed("a")
        XCTAssertTrue(repository.isRobbed("a"))
        XCTAssertEqual(persistence.state.robbedAt["a"], Date(timeIntervalSinceReferenceDate: 42))
        repository.toggleRobbed("a")
        XCTAssertEqual(persistence.state, UserState())
    }

    func testStateSurvivesRestart() {
        let persistence = MockPersistence()
        let first = makeRepository(persistence)
        first.toggleBookmark("b")
        first.updateNote("drill", for: "a")
        first.setWaypoint("b")
        let second = makeRepository(persistence)
        XCTAssertTrue(second.isBookmarked("b"))
        XCTAssertEqual(second.note(for: "a"), "drill")
        XCTAssertEqual(second.waypoint?.id, "b")
    }

    func testNoteDefaultsToCatalogAndCanBeCleared() {
        let repository = makeRepository(MockPersistence())
        XCTAssertEqual(repository.note(for: "a"), "Default a")
        repository.updateNote("", for: "a")
        XCTAssertEqual(repository.note(for: "a"), "")
    }

    func testUnchangedNoteIsNotSaved() {
        let persistence = MockPersistence()
        makeRepository(persistence).updateNote("Default a", for: "a")
        XCTAssertEqual(persistence.saveCount, 0)
    }

    func testNewVaultInCatalogKeepsUserState() {
        let repository = makeRepository(MockPersistence())
        repository.toggleRobbed("a")
        repository.apply(makeCatalog(version: 2, ["a", "b", "c"]))
        XCTAssertEqual(repository.robbedVaults.map(\.id), ["a"])
        XCTAssertFalse(repository.isRobbed("c"))
    }

    func testRemovedVaultIsNotCountedButReturnsWithItsState() {
        let repository = makeRepository(MockPersistence())
        repository.toggleRobbed("a")
        repository.setWaypoint("a")
        repository.apply(makeCatalog(version: 2, ["b"]))
        XCTAssertTrue(repository.robbedVaults.isEmpty)
        XCTAssertNil(repository.waypoint)
        repository.apply(makeCatalog(version: 3, ["a", "b"]))
        XCTAssertEqual(repository.robbedVaults.map(\.id), ["a"])
    }

    func testResetClearsEverything() {
        let persistence = MockPersistence()
        let repository = makeRepository(persistence)
        repository.toggleRobbed("a")
        repository.setReminder("a", on: true)
        repository.reset()
        XCTAssertEqual(persistence.state, UserState())
    }

    func testReminderIsStoredAndPersisted() {
        let persistence = MockPersistence()
        let repository = makeRepository(persistence)
        XCTAssertFalse(repository.isReminderOn("a"))
        repository.setReminder("a", on: true)
        XCTAssertTrue(repository.isReminderOn("a"))
        XCTAssertEqual(persistence.state.reminderIds, ["a"])
        XCTAssertEqual(repository.reminderVaults.map(\.id), ["a"])
        repository.setReminder("a", on: false)
        XCTAssertTrue(persistence.state.reminderIds.isEmpty)
    }

    func testReminderOfRemovedVaultIsNotListed() {
        let persistence = MockPersistence()
        persistence.state.reminderIds = ["gone"]
        XCTAssertTrue(makeRepository(persistence).reminderVaults.isEmpty)
    }

    func testFailedSaveIsReported() {
        let persistence = MockPersistence()
        persistence.failsOnSave = true
        let repository = makeRepository(persistence)
        repository.toggleRobbed("a")
        XCTAssertNotNil(repository.saveError)
    }

    func testUnreadableCatalogBecomesErrorState() {
        let repository = VaultRepository(
            persistence: MockPersistence(), bundledCatalog: { throw CatalogError.missingBundledFile })
        repository.load()
        guard case .error = repository.phase else { return XCTFail("expected error, got \(repository.phase)") }
    }


    func testSecondBookmarkToggleRemovesIt() {
        let persistence = MockPersistence()
        let repository = makeRepository(persistence)
        repository.toggleBookmark("a")
        repository.toggleBookmark("a")
        XCTAssertFalse(repository.isBookmarked("a"))
        XCTAssertTrue(persistence.state.bookmarkedIds.isEmpty)
    }

    func testSaveErrorIsClearedByNextSuccessfulSave() {
        let persistence = MockPersistence()
        persistence.failsOnSave = true
        let repository = makeRepository(persistence)
        repository.toggleRobbed("a")
        persistence.failsOnSave = false
        repository.toggleRobbed("b")
        XCTAssertNil(repository.saveError)
        XCTAssertEqual(persistence.state.robbedIds, ["a", "b"])
    }
}
