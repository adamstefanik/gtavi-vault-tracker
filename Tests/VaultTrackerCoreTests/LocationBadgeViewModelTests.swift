import XCTest
@testable import VaultTrackerCore

@MainActor
private final class MockLocationService: LocationServicing {
    var authorized = true
    var permission: LocationPermission = .granted
    var location: DeviceLocation?
    private(set) var locationRequests = 0

    func requestAuthorization() async -> Bool { authorized }
    func currentLocation() async -> DeviceLocation? {
        locationRequests += 1
        return location
    }
}

@MainActor
final class LocationBadgeViewModelTests: XCTestCase {
    func testStartsLocating() {
        let model = LocationBadgeViewModel(service: MockLocationService())
        XCTAssertEqual(model.state, .locating)
        XCTAssertEqual(model.label, "ACQUIRING GPS…")
        XCTAssertFalse(model.isLive)
    }

    func testLiveLabelUsesDeviceCoordinates() async {
        let service = MockLocationService()
        service.location = DeviceLocation(latitude: 50.0755, longitude: 14.4378)
        let model = LocationBadgeViewModel(service: service)
        await model.refresh()
        XCTAssertEqual(model.label, "LIVE 50.08°N 14.44°E")
        XCTAssertTrue(model.isLive)
    }

    func testDeniedPermissionShowsOfflineWithoutReadingLocation() async {
        let service = MockLocationService()
        service.authorized = false
        service.location = DeviceLocation(latitude: 50, longitude: 14)
        let model = LocationBadgeViewModel(service: service)
        await model.refresh()
        XCTAssertEqual(model.label, "GPS OFFLINE")
        XCTAssertEqual(service.locationRequests, 0)
    }

    func testMissingFixShowsOffline() async {
        let model = LocationBadgeViewModel(service: MockLocationService())
        await model.refresh()
        XCTAssertEqual(model.state, .offline)
    }

    func testSouthAndWestHemispheres() {
        XCTAssertEqual(LocationBadgeViewModel.format(DeviceLocation(latitude: -33.8688, longitude: -70.6693)), "33.87°S 70.67°W")
    }

    func testRecoversAfterPermissionIsGranted() async {
        let service = MockLocationService()
        service.authorized = false
        let model = LocationBadgeViewModel(service: service)
        await model.refresh()
        XCTAssertEqual(model.state, .offline)
        service.authorized = true
        service.location = DeviceLocation(latitude: 25.76, longitude: -80.19)
        await model.refresh()
        XCTAssertEqual(model.label, "LIVE 25.76°N 80.19°W")
    }
}
