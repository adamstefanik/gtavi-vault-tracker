import XCTest
@testable import VaultTrackerCore

@MainActor
final class ReminderCenterTests: XCTestCase {
    private let notifications = MockNotificationService()
    private let persistence = MockPersistence()
    private var repository: VaultRepository!
    private var center: ReminderCenter!

    override func setUp() async throws {
        repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalogWithWindow() })
        repository.load()
        center = ReminderCenter(notifications: notifications, repository: repository, persistence: persistence)
    }

    private var vaultWithWindow: Vault { repository.vaults[0] }
    private var vaultWithoutWindow: Vault { repository.vaults[1] }

    func testEnablingSchedulesDailyReminderFifteenMinutesBefore() async {
        let outcome = await center.setReminder(for: vaultWithWindow, on: true)
        XCTAssertEqual(outcome, .scheduled)
        XCTAssertEqual(notifications.daily, [.init(id: "reminder-a", hour: 13, minute: 45)])
        XCTAssertTrue(repository.isReminderOn("a"))
        XCTAssertTrue(center.isReminderOn(vaultWithWindow))
        XCTAssertEqual(persistence.state.reminderIds, ["a"])
    }

    func testFirstUseAsksForPermissionOnce() async {
        await center.setReminder(for: vaultWithWindow, on: true)
        await center.setReminder(for: vaultWithWindow, on: false)
        await center.setReminder(for: vaultWithWindow, on: true)
        XCTAssertEqual(notifications.promptCount, 1)
        XCTAssertEqual(center.permission, .granted)
    }

    func testDisablingCancelsAndForgets() async {
        await center.setReminder(for: vaultWithWindow, on: true)
        let outcome = await center.setReminder(for: vaultWithWindow, on: false)
        XCTAssertEqual(outcome, .cancelled)
        XCTAssertTrue(notifications.daily.isEmpty)
        XCTAssertTrue(notifications.cancelled.contains("reminder-a"))
        XCTAssertFalse(repository.isReminderOn("a"))
    }

    func testDeniedPermissionSchedulesNothingAndStoresNothing() async {
        notifications.userAllows = false
        let outcome = await center.setReminder(for: vaultWithWindow, on: true)
        XCTAssertEqual(outcome, .permissionDenied)
        XCTAssertEqual(center.permission, .denied)
        XCTAssertTrue(notifications.daily.isEmpty)
        XCTAssertFalse(repository.isReminderOn("a"))
    }

    func testAlreadyDeniedPermissionDoesNotPromptAgain() async {
        notifications.currentPermission = .denied
        let outcome = await center.setReminder(for: vaultWithWindow, on: true)
        XCTAssertEqual(outcome, .permissionDenied)
        XCTAssertEqual(notifications.promptCount, 0)
    }

    func testVaultWithoutWindowHasNoReminder() async {
        let outcome = await center.setReminder(for: vaultWithoutWindow, on: true)
        XCTAssertEqual(outcome, .noWindow)
        XCTAssertTrue(notifications.daily.isEmpty)
        XCTAssertFalse(repository.isReminderOn("b"))
    }

    func testUnparsableWindowHasNoReminder() async {
        repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalogWithWindow("after dark") })
        repository.load()
        center = ReminderCenter(notifications: notifications, repository: repository, persistence: persistence)
        let outcome = await center.setReminder(for: repository.vaults[0], on: true)
        XCTAssertEqual(outcome, .noWindow)
    }

    func testSchedulingFailureIsReportedAndNotStored() async {
        notifications.failsToSchedule = true
        let outcome = await center.setReminder(for: vaultWithWindow, on: true)
        XCTAssertEqual(outcome, .failed)
        XCTAssertFalse(repository.isReminderOn("a"))
    }

    // MARK: Master switch

    func testMasterSwitchOffCancelsEverythingAndIsPersisted() async {
        await center.setReminder(for: vaultWithWindow, on: true)
        let changed = await center.setEnabled(false)
        XCTAssertTrue(changed)
        XCTAssertFalse(center.isEnabled)
        XCTAssertEqual(notifications.cancelAllCount, 1)
        XCTAssertFalse(persistence.settings.notificationsEnabled)
        XCTAssertTrue(repository.isReminderOn("a"), "the choice is remembered for when the switch comes back on")
        XCTAssertFalse(center.isReminderOn(vaultWithWindow), "but it is not shown as active")
    }

    func testReminderCannotBeSwitchedOnWhileMasterSwitchIsOff() async {
        await center.setEnabled(false)
        let outcome = await center.setReminder(for: vaultWithWindow, on: true)
        XCTAssertEqual(outcome, .disabled)
        XCTAssertFalse(repository.isReminderOn("a"))
    }

    func testMasterSwitchOnSchedulesRememberedReminders() async {
        await center.setReminder(for: vaultWithWindow, on: true)
        await center.setEnabled(false)
        let changed = await center.setEnabled(true)
        XCTAssertTrue(changed)
        XCTAssertTrue(center.isEnabled)
        XCTAssertEqual(notifications.daily, [.init(id: "reminder-a", hour: 13, minute: 45)])
        XCTAssertTrue(persistence.settings.notificationsEnabled)
    }

    func testMasterSwitchStaysOffWhenPermissionIsDenied() async {
        await center.setEnabled(false)
        notifications.userAllows = false
        let changed = await center.setEnabled(true)
        XCTAssertFalse(changed)
        XCTAssertFalse(center.isEnabled)
        XCTAssertEqual(center.permission, .denied)
        XCTAssertFalse(persistence.settings.notificationsEnabled)
    }

    func testMasterSwitchIsReadFromSettingsAtStart() {
        persistence.settings.notificationsEnabled = false
        let restarted = ReminderCenter(notifications: notifications, repository: repository, persistence: persistence)
        XCTAssertFalse(restarted.isEnabled)
    }

    // MARK: syncSchedule

    func testSyncScheduleRegistersStoredRemindersAgain() async {
        persistence.state.reminderIds = ["a"]
        repository.load()
        notifications.currentPermission = .granted
        await center.syncSchedule()
        XCTAssertEqual(notifications.daily, [.init(id: "reminder-a", hour: 13, minute: 45)])
    }

    func testSyncScheduleNeverAsksForPermission() async {
        persistence.state.reminderIds = ["a"]
        repository.load()
        await center.syncSchedule()
        XCTAssertEqual(notifications.promptCount, 0)
        XCTAssertTrue(notifications.daily.isEmpty)
    }

    func testSyncScheduleCancelsRemindersOfVaultsRemovedFromTheCatalog() async {
        persistence.state.reminderIds = ["gone"]
        repository.load()
        notifications.currentPermission = .granted
        await center.syncSchedule()
        XCTAssertTrue(notifications.cancelled.contains("reminder-gone"))
    }

    func testSyncScheduleDoesNotScheduleWhileMasterSwitchIsOff() async {
        persistence.state.reminderIds = ["a"]
        repository.load()
        notifications.currentPermission = .granted
        await center.setEnabled(false)
        await center.syncSchedule()
        XCTAssertTrue(notifications.daily.isEmpty)
    }

    // MARK: Cancel all and test

    func testCancelAllClearsPendingNotifications() async {
        await center.setReminder(for: vaultWithWindow, on: true)
        center.cancelAll()
        XCTAssertTrue(notifications.daily.isEmpty)
    }

    func testTestNotificationFiresAfterTenSeconds() async {
        let outcome = await center.sendTest()
        XCTAssertEqual(outcome, .scheduled)
        XCTAssertEqual(notifications.oneShots.map(\.id), ["reminder-test"])
        XCTAssertEqual(notifications.oneShots.first?.seconds, 10)
    }

    func testTestNotificationNeedsPermissionAndTheMasterSwitch() async {
        notifications.userAllows = false
        let denied = await center.sendTest()
        XCTAssertEqual(denied, .permissionDenied)
        await center.setEnabled(false)
        let disabled = await center.sendTest()
        XCTAssertEqual(disabled, .disabled)
        XCTAssertTrue(notifications.oneShots.isEmpty)
    }
}
