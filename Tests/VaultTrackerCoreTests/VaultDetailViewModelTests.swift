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

    func testNoteIsPrefilledAndDebounced() async throws {
        let model = VaultDetailViewModel(vaultId: "a", repository: makeRepository(), debounce: .milliseconds(30))
        XCTAssertEqual(model.note, "Default a")
        model.editNote("x")
        model.editNote("xy")
        XCTAssertEqual(persistence.saveCount, 0)
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(persistence.state.intelNotes["a"], "xy")
        XCTAssertEqual(persistence.saveCount, 1)
        XCTAssertEqual(model.noteStatus, .saved)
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

    func testCaptionAndStatusFollowState() {
        let repository = makeRepository()
        repository.toggleRobbed("b")
        let model = VaultDetailViewModel(vaultId: "a", repository: repository)
        XCTAssertEqual(model.actionCaption, "Marking will update completion stats to 2/3.")
        XCTAssertEqual(model.statusLabel, "STATUS: TARGET UNROBBED")
        model.toggleRobbed()
        XCTAssertEqual(model.actionCaption, "Unmarking will update completion stats to 1/3.")
        XCTAssertEqual(model.actionLabel, "UNMARK")
    }

    func testBriefingContainsKeyFacts() {
        let briefing = VaultDetailViewModel(vaultId: "a", repository: makeRepository()).briefing
        for part in ["Vault a", "$100,000 – $200,000", "Roof", "Boat"] {
            XCTAssertTrue(briefing.contains(part), part)
        }
    }

    func testVaultRemovedBySync() {
        let repository = makeRepository()
        let model = VaultDetailViewModel(vaultId: "a", repository: repository)
        repository.apply(makeCatalog(version: 2, ["b"]))
        XCTAssertNil(model.vault)
        XCTAssertEqual(model.briefing, "")
    }
}
