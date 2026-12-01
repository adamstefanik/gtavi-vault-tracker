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
        try PersistenceService(directory: directory).saveUserState(state)
        XCTAssertEqual(PersistenceService(directory: directory).loadUserState(), state)
    }

    func testCorruptFileFallsBackAndIsKept() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appending(path: "user-state.json"))
        XCTAssertEqual(PersistenceService(directory: directory).loadUserState(), UserState())
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appending(path: "user-state.corrupt.json").path))
    }

    func testOlderFileWithMissingKeysIsReadable() throws {
        let state = try JSONDecoder().decode(UserState.self, from: Data(#"{"robbedIds":["a"]}"#.utf8))
        XCTAssertEqual(state.robbedIds, ["a"])
        XCTAssertNil(state.waypointId)
    }
}
