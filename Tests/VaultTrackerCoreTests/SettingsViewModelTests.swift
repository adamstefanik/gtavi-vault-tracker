import XCTest
@testable import VaultTrackerCore

@MainActor
private final class StubLocation: LocationServicing {
    var permission: LocationPermission = .granted
    func requestAuthorization() async -> Bool { permission == .granted }
    func currentLocation() async -> DeviceLocation? { nil }
}

@MainActor
final class SettingsViewModelTests: XCTestCase {
    private let persistence = MockPersistence()
    private let catalogService = MockCatalogService()
    private let notifications = MockNotificationService()
    private let location = StubLocation()
    private var repository: VaultRepository!
    private var reminders: ReminderCenter!
    private var model: SettingsViewModel!

    override func setUp() async throws {
        repository = VaultRepository(
            persistence: persistence, catalogService: catalogService,
            bundledCatalog: { makeCatalogWithWindow() }, now: { Date(timeIntervalSince1970: 1_764_000_000) })
        repository.load()
        reminders = ReminderCenter(notifications: notifications, repository: repository, persistence: persistence)
        model = SettingsViewModel(repository: repository, reminders: reminders, location: location)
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

    func testSyncNowRegistersRemindersAgain() async {
        persistence.state.reminderIds = ["a"]
        repository.load()
        notifications.currentPermission = .granted
        await model.syncNow()
        XCTAssertEqual(notifications.daily.map(\.id), ["reminder-a"])
    }

    // MARK: Notifications

    func testSwitchingNotificationsOffAndOn() async {
        XCTAssertTrue(model.notificationsEnabled)
        await model.setNotifications(false)
        XCTAssertFalse(model.notificationsEnabled)
        XCTAssertFalse(persistence.settings.notificationsEnabled)
        await model.setNotifications(true)
        XCTAssertTrue(model.notificationsEnabled)
        XCTAssertNil(model.notificationHint)
    }

    func testSwitchingOnWhileBlockedKeepsThemOffAndExplains() async {
        await model.setNotifications(false)
        notifications.userAllows = false
        await model.setNotifications(true)
        XCTAssertFalse(model.notificationsEnabled)
        XCTAssertNotNil(model.notificationHint)
        XCTAssertTrue(model.notificationsBlocked)
        XCTAssertEqual(model.notificationStatus, "BLOCKED IN SYSTEM SETTINGS")
    }

    func testNotificationStatusFollowsThePermission() async {
        XCTAssertEqual(model.notificationStatus, "NOT ASKED YET")
        notifications.currentPermission = .granted
        await model.refresh()
        XCTAssertEqual(model.notificationStatus, "ALLOWED")
        XCTAssertFalse(model.notificationsBlocked)
    }

    func testTestReminderIsScheduledTenSecondsAhead() async {
        await model.sendTestReminder()
        XCTAssertEqual(notifications.oneShots.first?.seconds, 10)
        XCTAssertEqual(model.testMessage, "Test reminder in 10 s.")
    }

    func testTestReminderExplainsWhenBlocked() async {
        notifications.userAllows = false
        await model.sendTestReminder()
        XCTAssertEqual(model.testMessage, "Notifications are blocked in system settings.")
    }

    // MARK: GPS

    func testGPSStatusFollowsThePermissionAfterRefresh() async {
        XCTAssertEqual(model.gpsStatus, "ALLOWED")
        location.permission = .denied
        XCTAssertEqual(model.gpsStatus, "ALLOWED", "unchanged until refreshed")
        await model.refresh()
        XCTAssertEqual(model.gpsStatus, "BLOCKED // GPS OFFLINE")
        XCTAssertTrue(model.locationBlocked)
        location.permission = .notDetermined
        await model.refresh()
        XCTAssertEqual(model.gpsStatus, "NOT ASKED YET")
        XCTAssertFalse(model.locationBlocked)
    }

    // MARK: Reset

    func testResetClearsProgressAndPendingRemindersButKeepsSettings() async {
        repository.toggleRobbed("a")
        repository.toggleBookmark("b")
        repository.setWaypoint("a")
        await reminders.setReminder(for: repository.vaults[0], on: true)
        await model.setNotifications(false)
        await model.setNotifications(true)
        let cancelsBefore = notifications.cancelAllCount

        model.resetProgress()

        XCTAssertEqual(persistence.state, UserState())
        XCTAssertTrue(repository.robbedVaults.isEmpty)
        XCTAssertEqual(notifications.cancelAllCount, cancelsBefore + 1)
        XCTAssertTrue(notifications.daily.isEmpty)
        XCTAssertTrue(model.notificationsEnabled)
        XCTAssertTrue(persistence.settings.notificationsEnabled)
    }

    func testResetKeepsNotificationsOffWhenTheyWereOff() async {
        await model.setNotifications(false)
        model.resetProgress()
        XCTAssertFalse(model.notificationsEnabled)
        XCTAssertFalse(persistence.settings.notificationsEnabled)
    }

    // MARK: About

    func testAboutInfo() {
        XCTAssertEqual(AppInfo.disclaimer, "Unofficial fan project. Not affiliated with Rockstar Games.")
        XCTAssertEqual(AppInfo.authors.count, 2)
        XCTAssertFalse(AppInfo.versionLabel().isEmpty)
    }
}
