import XCTest
@testable import VaultTrackerCore

final class VaultTrackerCoreTests: XCTestCase {
    func testDisclaimerStatesUnofficialProject() {
        XCTAssertTrue(AppInfo.disclaimer.hasPrefix("Unofficial fan project"))
    }
}
