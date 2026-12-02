import XCTest
@testable import VaultTrackerCore

@MainActor
final class MapViewModelTests: XCTestCase {
    private var persistence = MockPersistence()

    private func makeModel(robbed: Int = 0) throws -> MapViewModel {
        persistence = MockPersistence()
        let ids = try BundledCatalog.load().vaults.map(\.id)
        persistence.state.robbedIds = Set(ids.prefix(robbed))
        let repository = VaultRepository(persistence: persistence)
        repository.load()
        return MapViewModel(repository: repository)
    }

    // MARK: Projection

    func testProjectionMapsBoundsCornersToUnitSquare() {
        let bounds = GeoBounds(minLat: 24, maxLat: 26, minLng: -82, maxLng: -80)
        XCTAssertEqual(bounds.project(Coordinate(lat: 26, lng: -82)), MapPoint(x: 0, y: 0))
        XCTAssertEqual(bounds.project(Coordinate(lat: 24, lng: -80)), MapPoint(x: 1, y: 1))
        XCTAssertEqual(bounds.project(Coordinate(lat: 25, lng: -81)), MapPoint(x: 0.5, y: 0.5))
    }

    func testNorthIsUpAndEastIsRight() {
        let bounds = GeoBounds(minLat: 24, maxLat: 26, minLng: -82, maxLng: -80)
        let north = bounds.project(Coordinate(lat: 25.5, lng: -81))
        let south = bounds.project(Coordinate(lat: 24.5, lng: -81))
        let east = bounds.project(Coordinate(lat: 25, lng: -80.5))
        let west = bounds.project(Coordinate(lat: 25, lng: -81.5))
        XCTAssertLessThan(north.y, south.y)
        XCTAssertGreaterThan(east.x, west.x)
    }

    func testEnclosingBoundsAddPaddingAndContainEverything() {
        let coordinates = [Coordinate(lat: 24, lng: -82), Coordinate(lat: 26, lng: -80)]
        let bounds = GeoBounds.enclosing(coordinates, padding: 0.1)
        XCTAssertEqual(bounds.minLat, 23.8, accuracy: 1e-9)
        XCTAssertEqual(bounds.maxLat, 26.2, accuracy: 1e-9)
        XCTAssertEqual(bounds.minLng, -82.2, accuracy: 1e-9)
        XCTAssertEqual(bounds.maxLng, -79.8, accuracy: 1e-9)
    }

    func testEnclosingBoundsOfOnePointHaveNonZeroSpan() {
        let bounds = GeoBounds.enclosing([Coordinate(lat: 25, lng: -80)])
        XCTAssertGreaterThan(bounds.maxLat, bounds.minLat)
        XCTAssertGreaterThan(bounds.maxLng, bounds.minLng)
    }

    func testEveryCatalogPinProjectsInsideTheMapWithPadding() throws {
        let model = try makeModel()
        XCTAssertEqual(model.allPins.count, 16)
        for pin in model.allPins {
            XCTAssertTrue((0.05...0.95).contains(pin.point.x), "\(pin.id) x \(pin.point.x)")
            XCTAssertTrue((0.05...0.95).contains(pin.point.y), "\(pin.id) y \(pin.point.y)")
        }
    }

    func testPinPositionMatchesProjectionOfVaultCoordinates() throws {
        let model = try makeModel()
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-094" })
        let pin = try XCTUnwrap(model.allPins.first { $0.id == "vl-094" })
        XCTAssertEqual(pin.point, model.bounds.project(vault.coordinates))
    }

    // MARK: Small API surface

    func testFilterIdsAreUniqueAndStable() {
        XCTAssertEqual(MapFilter.allCases.map(\.id), ["ALL VAULTS", "BANKS", "SAFES", "CLEARED"])
    }

    func testIsRobbedFollowsTheRepository() throws {
        let model = try makeModel(robbed: 1)
        let vaults = try BundledCatalog.load().vaults
        XCTAssertEqual(vaults.filter { model.isRobbed($0) }.count, 1)
    }

    func testPinchZoomChangesTheCameraScale() throws {
        let model = try makeModel()
        let before = model.camera.zoom
        model.zoom(by: 1.5, side: 400)
        XCTAssertGreaterThan(model.camera.zoom, before)
        model.zoom(by: 1 / 1.5, side: 400)
        XCTAssertEqual(model.camera.zoom, before, accuracy: 0.0001)
    }

    // MARK: Load state

    func testPhaseFollowsTheCatalog() throws {
        XCTAssertEqual(try makeModel().phase, .loaded)

        let failing = VaultRepository(persistence: MockPersistence(), bundledCatalog: { throw CatalogError.missingBundledFile })
        failing.load()
        guard case .error = MapViewModel(repository: failing).phase else { return XCTFail("expected an error phase") }

        let notLoaded = VaultRepository(persistence: MockPersistence(), bundledCatalog: { makeCatalog(["a"]) })
        XCTAssertEqual(MapViewModel(repository: notLoaded).phase, .loading)
    }

    func testMapWithoutCatalogHasNoPinsAndSafeBounds() {
        let failing = VaultRepository(persistence: MockPersistence(), bundledCatalog: { throw CatalogError.missingBundledFile })
        failing.load()
        let model = MapViewModel(repository: failing)
        XCTAssertTrue(model.visiblePins.isEmpty)
        XCTAssertGreaterThan(model.bounds.maxLat, model.bounds.minLat)
        XCTAssertNil(model.selectedVault)
    }

    // MARK: Filters and search

    func testPillCounts() throws {
        let model = try makeModel(robbed: 3)
        XCTAssertEqual(model.label(for: .allVaults), "ALL VAULTS (8)")
        XCTAssertEqual(model.label(for: .banks), "BANKS (8)")
        XCTAssertEqual(model.label(for: .safes), "SAFES (4)")
        XCTAssertEqual(model.label(for: .cleared), "CLEARED (3)")
    }

    func testAllVaultsShowsVaultsAndPOIs() throws {
        let model = try makeModel()
        XCTAssertEqual(model.visiblePins.count, 16)
    }

    func testLayerToggleHidesPOIs() throws {
        let model = try makeModel()
        model.showPOIs = false
        XCTAssertEqual(model.visiblePins.count, 8)
        XCTAssertTrue(model.visiblePins.allSatisfy { $0.kind == .vault })
    }

    func testBanksShowOnlyVaults() throws {
        let model = try makeModel()
        model.filter = .banks
        XCTAssertEqual(model.visiblePins.count, 8)
    }

    func testSafesShowOnlySafePOIs() throws {
        let model = try makeModel()
        model.filter = .safes
        XCTAssertEqual(model.visiblePins.count, 4)
        XCTAssertTrue(model.visiblePins.allSatisfy { $0.kind == .safe })
    }

    func testClearedShowsOnlyRobbedVaults() throws {
        let model = try makeModel(robbed: 2)
        model.filter = .cleared
        XCTAssertEqual(model.visiblePins.count, 2)
        XCTAssertTrue(model.visiblePins.allSatisfy { $0.state == .robbed })
    }

    func testSearchMatchesNameLocationAndRegion() throws {
        let model = try makeModel()
        model.filter = .banks
        model.searchText = "pacific"
        XCTAssertEqual(model.visiblePins.map(\.id), ["vl-094"])
        model.searchText = "  OCEAN beach "
        XCTAssertEqual(model.visiblePins.map(\.id), ["vl-002"])
        model.searchText = "no such place"
        XCTAssertTrue(model.visiblePins.isEmpty)
    }

    func testSearchAlsoFiltersPOIs() throws {
        let model = try makeModel()
        model.searchText = "pawn"
        XCTAssertEqual(model.visiblePins.map(\.id), ["poi-s02"])
    }

    func testPOIsAreDrawnBelowVaults() throws {
        let model = try makeModel()
        let firstVaultIndex = try XCTUnwrap(model.visiblePins.firstIndex { $0.kind == .vault })
        XCTAssertTrue(model.visiblePins[..<firstVaultIndex].allSatisfy { $0.kind != .vault })
        XCTAssertTrue(model.visiblePins[firstVaultIndex...].allSatisfy { $0.kind == .vault })
    }

    // MARK: Pin state, selection, callout

    func testPinStates() throws {
        let model = try makeModel(robbed: 1)
        let robbedId = try XCTUnwrap(persistence.state.robbedIds.first)
        let other = try XCTUnwrap(model.allPins.first { $0.kind == .vault && $0.id != robbedId })
        XCTAssertEqual(model.allPins.first { $0.id == robbedId }?.state, .robbed)
        XCTAssertEqual(other.state, .available)
        XCTAssertEqual(model.allPins.first { $0.kind == .atm }?.state, .poi)
    }

    func testWaypointIsTargetUnlessRobbed() throws {
        let model = try makeModel()
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first)
        model.toggleWaypoint(vault)
        XCTAssertEqual(model.allPins.first { $0.id == vault.id }?.state, .target)
        XCTAssertEqual(model.visiblePins.last?.id, vault.id, "the target is drawn on top")

        let robbedModel = try makeModel(robbed: 1)
        let robbedVault = try XCTUnwrap(BundledCatalog.load().vaults.first)
        robbedModel.toggleWaypoint(robbedVault)
        XCTAssertEqual(robbedModel.allPins.first { $0.id == robbedVault.id }?.state, .robbed)
    }

    func testCalloutText() throws {
        let model = try makeModel()
        let pacific = try XCTUnwrap(model.allPins.first { $0.id == "vl-094" })
        XCTAssertEqual(model.calloutText(for: pacific), "PACIFIC RESERVE • $250K–$450K • TIER 3")
        let safe = try XCTUnwrap(model.allPins.first { $0.id == "poi-s01" })
        XCTAssertEqual(model.calloutText(for: safe), "WHARF OFFICE SAFE • SAFE")
    }

    func testSelectionIsDroppedWhenPinIsFilteredOut() throws {
        let model = try makeModel()
        model.select("vl-094")
        XCTAssertEqual(model.selectedVault?.id, "vl-094")
        model.searchText = "lombank"
        XCTAssertNil(model.selectedPin)
        XCTAssertNil(model.selectedVault)
    }

    func testPOISelectionHasNoVault() throws {
        let model = try makeModel()
        model.select("poi-a01")
        XCTAssertNotNil(model.selectedPin)
        XCTAssertNil(model.selectedVault)
    }

    func testWaypointToggleIsPersisted() throws {
        let model = try makeModel()
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first)
        XCTAssertFalse(model.isWaypoint(vault))
        model.toggleWaypoint(vault)
        XCTAssertTrue(model.isWaypoint(vault))
        XCTAssertEqual(persistence.state.waypointId, vault.id)
        model.toggleWaypoint(vault)
        XCTAssertNil(persistence.state.waypointId)
    }

    func testSwatLabel() throws {
        let model = try makeModel()
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-094" })
        XCTAssertEqual(model.swatLabel(for: vault), "~\(vault.swatResponseSeconds)s")
    }

    // MARK: Camera

    func testZoomIsClamped() {
        let camera = MapCamera()
        XCTAssertEqual(camera.zoomed(by: 0.1, side: 400).zoom, MapCamera.minZoom)
        XCTAssertEqual(camera.zoomed(by: 100, side: 400).zoom, MapCamera.maxZoom)
    }

    func testZoomKeepsScreenCenterFixed() {
        let camera = MapCamera(zoom: 2, offsetX: 40, offsetY: -30)
        let zoomed = camera.zoomed(by: 2, side: 400)
        // The map point under the screen center is -offset / (side * zoom) from the map center.
        XCTAssertEqual(-camera.offsetX / (400 * camera.zoom), -zoomed.offsetX / (400 * zoomed.zoom), accuracy: 1e-9)
        XCTAssertEqual(-camera.offsetY / (400 * camera.zoom), -zoomed.offsetY / (400 * zoomed.zoom), accuracy: 1e-9)
    }

    func testPanIsClampedToTheMap() {
        let camera = MapCamera(zoom: 2).panned(dx: 10_000, dy: -10_000, side: 400)
        XCTAssertEqual(camera.offsetX, 400)
        XCTAssertEqual(camera.offsetY, -400)
    }

    func testCenteringPutsPointInScreenCenter() {
        let target = MapPoint(x: 0.6, y: 0.4)
        let camera = MapCamera().centered(on: target, side: 400, zoom: 4)
        let screen = camera.screenPoint(for: target, side: 400, canvasWidth: 390, canvasHeight: 700)
        XCTAssertEqual(screen.x, 195, accuracy: 1e-9)
        XCTAssertEqual(screen.y, 350, accuracy: 1e-9)
    }

    func testScreenPointOfMapCenterAndCorner() {
        let camera = MapCamera()
        let center = camera.screenPoint(for: MapPoint(x: 0.5, y: 0.5), side: 400, canvasWidth: 400, canvasHeight: 800)
        XCTAssertEqual(center, MapPoint(x: 200, y: 400))
        let corner = camera.screenPoint(for: MapPoint(x: 0, y: 0), side: 400, canvasWidth: 400, canvasHeight: 800)
        XCTAssertEqual(corner, MapPoint(x: 0, y: 200))
    }

    func testRecenterWithoutTargetResetsCamera() throws {
        let model = try makeModel()
        model.zoomIn(side: 400)
        model.pan(dx: 50, dy: 20, side: 400)
        model.recenter(side: 400)
        XCTAssertEqual(model.camera, MapCamera())
    }

    func testRecenterFocusesWaypointThenSelection() throws {
        let model = try makeModel()
        let vaults = try BundledCatalog.load().vaults
        let waypoint = try XCTUnwrap(vaults.first { $0.id == "vl-094" })

        model.select("vl-001")
        model.recenter(side: 400)
        var screen = model.camera.screenPoint(for: model.point(for: try XCTUnwrap(vaults.first { $0.id == "vl-001" }).coordinates),
                                              side: 400, canvasWidth: 400, canvasHeight: 400)
        XCTAssertEqual(screen.x, 200, accuracy: 1e-6)
        XCTAssertEqual(model.camera.zoom, MapCamera.focusZoom)

        model.toggleWaypoint(waypoint)
        model.recenter(side: 400)
        screen = model.camera.screenPoint(for: model.point(for: waypoint.coordinates), side: 400, canvasWidth: 400, canvasHeight: 400)
        XCTAssertEqual(screen.x, 200, accuracy: 1e-6)
        XCTAssertEqual(screen.y, 200, accuracy: 1e-6)
    }

    func testFocusSelectionZoomsInAndLeavesRoomForTheDrawer() throws {
        let model = try makeModel()
        model.select("vl-001")
        model.focusSelection(side: 400, verticalShift: 100)
        XCTAssertGreaterThanOrEqual(model.camera.zoom, 2.5)
        let pin = try XCTUnwrap(model.selectedPin)
        let screen = model.camera.screenPoint(for: pin.point, side: 400, canvasWidth: 400, canvasHeight: 800)
        XCTAssertEqual(screen.x, 200, accuracy: 1e-6)
        XCTAssertEqual(screen.y, 300, accuracy: 1e-6)
    }

    func testFocusSelectionKeepsHigherZoomAndIgnoresNoSelection() throws {
        let model = try makeModel()
        let before = model.camera
        model.focusSelection(side: 400)
        XCTAssertEqual(model.camera, before)
        model.zoom(by: 6, side: 400)
        model.select("vl-001")
        model.focusSelection(side: 400)
        XCTAssertEqual(model.camera.zoom, 6)
    }
}
