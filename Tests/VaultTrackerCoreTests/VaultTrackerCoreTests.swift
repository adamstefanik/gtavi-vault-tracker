import XCTest
@testable import VaultTrackerCore

final class VaultTrackerCoreTests: XCTestCase {
    func testDisclaimerStatesUnofficialProject() {
        XCTAssertTrue(AppInfo.disclaimer.hasPrefix("Unofficial fan project"))
    }

    func testDeviceLocationEquality() {
        let location = DeviceLocation(latitude: 50.08, longitude: 14.42)
        XCTAssertEqual(location, DeviceLocation(latitude: 50.08, longitude: 14.42))
    }
}
