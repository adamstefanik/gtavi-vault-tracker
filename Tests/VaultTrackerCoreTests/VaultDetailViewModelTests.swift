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

    // MARK: Heist window reminder

    private func makeReminderModel(window: String? = "14:00 - 16:00", vaultId: String = "a") -> (VaultDetailViewModel, MockNotificationService) {
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalogWithWindow(window) })
        repository.load()
        let notifications = MockNotificationService()
        let center = ReminderCenter(notifications: notifications, repository: repository, persistence: persistence)
        return (VaultDetailViewModel(vaultId: vaultId, repository: repository, reminders: center), notifications)
    }

    func testReminderSectionOnlyForVaultsWithAWindow() {
        let (withWindow, _) = makeReminderModel()
        XCTAssertTrue(withWindow.showsReminder)
        XCTAssertEqual(withWindow.reminderTimeLabel, "13:45")
        XCTAssertEqual(withWindow.reminderWindow, "14:00 - 16:00")

        let (withoutWindow, _) = makeReminderModel(vaultId: "b")
        XCTAssertFalse(withoutWindow.showsReminder)

        let (unparsable, _) = makeReminderModel(window: "after dark")
        XCTAssertFalse(unparsable.showsReminder)
    }

    func testNoReminderSectionWithoutAReminderCenter() {
        XCTAssertFalse(VaultDetailViewModel(vaultId: "a", repository: makeRepository()).showsReminder)
    }

    func testSwitchingTheReminderOnAndOff() async {
        let (model, notifications) = makeReminderModel()
        XCTAssertFalse(model.isReminderOn)
        XCTAssertEqual(model.reminderCaption, "Notifies you 15 min before the window opens (13:45).")
        await model.setReminder(true)
        XCTAssertTrue(model.isReminderOn)
        XCTAssertEqual(model.reminderCaption, "Reminder set for 13:45 every day.")
        XCTAssertEqual(notifications.daily.map(\.id), ["reminder-a"])
        await model.setReminder(false)
        XCTAssertFalse(model.isReminderOn)
        XCTAssertTrue(notifications.daily.isEmpty)
    }

    func testBlockedNotificationsExplainWhy() async {
        let (model, notifications) = makeReminderModel()
        notifications.userAllows = false
        await model.setReminder(true)
        XCTAssertFalse(model.isReminderOn)
        XCTAssertEqual(model.reminderCaption, "Notifications are blocked. Allow them in system settings.")
    }
}
