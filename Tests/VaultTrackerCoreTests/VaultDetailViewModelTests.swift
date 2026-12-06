import XCTest
@testable import VaultTrackerCore

@MainActor
final class VaultDetailViewModelTests: XCTestCase {
    private let persistence = MockPersistence()

    private func makeRepository() -> VaultRepository {
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalog(["a", "b", "c"]) })
        repository.load()
        return repository
    }

    func testBriefingTexts() {
        let model = VaultDetailViewModel(vaultId: "a", repository: makeRepository())
        XCTAssertTrue(model.briefingTitle.hasPrefix("HOW TO HIT "))
        XCTAssertTrue(model.briefingIntro.contains("$"))
        XCTAssertEqual(model.playbookSections.count, 3)
        XCTAssertTrue(model.heistSteps.isEmpty)
    }

    func testNoteStartsEmptyAndIsDebounced() async throws {
        let model = VaultDetailViewModel(vaultId: "a", repository: makeRepository(), debounce: .milliseconds(30))
        XCTAssertEqual(model.note, "")
        model.editNote("x")
        model.editNote("xy")
        XCTAssertEqual(persistence.saveCount, 0)
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(persistence.state.intelNotes["a"], "xy")
        XCTAssertEqual(persistence.saveCount, 1)
    }

    func testFlushSavesImmediatelyAndOnlyOnce() {
        let model = VaultDetailViewModel(vaultId: "a", repository: makeRepository(), debounce: .seconds(60))
        model.editNote("bring drill")
        model.flushNote()
        model.flushNote()
        XCTAssertEqual(persistence.state.intelNotes["a"], "bring drill")
        XCTAssertEqual(persistence.saveCount, 1)
    }

    func testEditedNoteIsShownAfterReopening() {
        let repository = makeRepository()
        let model = VaultDetailViewModel(vaultId: "a", repository: repository)
        model.editNote("new")
        model.flushNote()
        XCTAssertEqual(VaultDetailViewModel(vaultId: "a", repository: repository).note, "new")
    }

    func testCaptionAndActionFollowState() {
        let repository = makeRepository()
        repository.toggleRobbed("b")
        let model = VaultDetailViewModel(vaultId: "a", repository: repository)
        XCTAssertEqual(model.actionCaption, "Marking will update completion stats to 2/3.")
        model.toggleRobbed()
        XCTAssertEqual(model.actionCaption, "Unmarking will update completion stats to 1/3.")
        XCTAssertEqual(model.actionLabel, "UNMARK")
    }

    func testVaultRemovedBySync() {
        let repository = makeRepository()
        let model = VaultDetailViewModel(vaultId: "a", repository: repository)
        repository.apply(makeCatalog(version: 2, ["b"]))
        XCTAssertNil(model.vault)
    }
}
