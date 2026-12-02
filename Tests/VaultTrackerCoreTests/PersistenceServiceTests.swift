import Foundation
import XCTest
@testable import VaultTrackerCore

final class PersistenceServiceTests: XCTestCase {
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    func testFreshInstallIsEmpty() {
        XCTAssertEqual(PersistenceService(directory: directory).loadUserState(), UserState())
    }

    func testStateSurvivesNewServiceInstance() throws {
        var state = UserState()
        state.robbedIds = ["a"]
        state.robbedAt = ["a": Date(timeIntervalSinceReferenceDate: 1)]
        state.bookmarkedIds = ["b"]
        state.intelNotes = ["a": "ľščť 🔫"]
        state.waypointId = "b"
        state.reminderIds = ["a"]
        try PersistenceService(directory: directory).saveUserState(state)
        XCTAssertEqual(PersistenceService(directory: directory).loadUserState(), state)
    }

    func testCorruptFileFallsBackAndIsKept() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appending(path: "user-state.json"))
        XCTAssertEqual(PersistenceService(directory: directory).loadUserState(), UserState())
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appending(path: "user-state.corrupt.json").path))
    }

    func testSettingsDefaultToNotificationsOn() {
        XCTAssertEqual(PersistenceService(directory: directory).loadSettings(), AppSettings())
        XCTAssertTrue(AppSettings().notificationsEnabled)
    }

    func testSettingsSurviveNewServiceInstance() throws {
        var settings = AppSettings()
        settings.notificationsEnabled = false
        try PersistenceService(directory: directory).saveSettings(settings)
        XCTAssertEqual(PersistenceService(directory: directory).loadSettings(), settings)
    }

    func testCorruptSettingsFallBackToDefaults() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("nope".utf8).write(to: directory.appending(path: "settings.json"))
        XCTAssertEqual(PersistenceService(directory: directory).loadSettings(), AppSettings())
    }

    func testSettingsAndUserStateAreSeparateFiles() throws {
        let service = PersistenceService(directory: directory)
        var settings = AppSettings()
        settings.notificationsEnabled = false
        try service.saveSettings(settings)
        try service.saveUserState(UserState())
        XCTAssertFalse(service.loadSettings().notificationsEnabled)
    }

    func testOlderFileWithMissingKeysIsReadable() throws {
        let state = try JSONDecoder().decode(UserState.self, from: Data(#"{"robbedIds":["a"]}"#.utf8))
        XCTAssertEqual(state.robbedIds, ["a"])
        XCTAssertNil(state.waypointId)
        XCTAssertTrue(state.reminderIds.isEmpty)
    }
}
