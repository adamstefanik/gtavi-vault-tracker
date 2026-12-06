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
        XCTAssertEqual(model.pins.count, 8)
        for pin in model.pins {
            XCTAssertTrue((0.05...0.95).contains(pin.point.x), "\(pin.id) x \(pin.point.x)")
            XCTAssertTrue((0.05...0.95).contains(pin.point.y), "\(pin.id) y \(pin.point.y)")
        }
    }

    func testPinPositionMatchesProjectionOfVaultCoordinates() throws {
        let model = try makeModel()
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-094" })
        let pin = try XCTUnwrap(model.pins.first { $0.id == "vl-094" })
        XCTAssertEqual(pin.point, model.bounds.project(vault.coordinates))
    }

    // MARK: Small API surface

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
        XCTAssertTrue(model.pins.isEmpty)
        XCTAssertGreaterThan(model.bounds.maxLat, model.bounds.minLat)
        XCTAssertNil(model.selectedVault)
    }

    // MARK: Pin state, selection, callout

    func testPinStates() throws {
        let model = try makeModel(robbed: 1)
        let robbedId = try XCTUnwrap(persistence.state.robbedIds.first)
        let other = try XCTUnwrap(model.pins.first { $0.id != robbedId })
        XCTAssertEqual(model.pins.first { $0.id == robbedId }?.state, .robbed)
        XCTAssertEqual(other.state, .available)
    }

    func testCalloutText() throws {
        let model = try makeModel()
        let pacific = try XCTUnwrap(model.pins.first { $0.id == "vl-094" })
        XCTAssertEqual(model.calloutText(for: pacific), "PACIFIC RESERVE")
    }

    func testSwatLabel() throws {
        let model = try makeModel()
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-094" })
        XCTAssertEqual(model.swatLabel(for: vault), "\(vault.swatResponseSeconds)s")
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

extension MapViewModelTests {
    func testSelectionOpensTheVaultAndClears() throws {
        let model = try makeModel()
        model.select("vl-094")
        XCTAssertEqual(model.selectedVault?.id, "vl-094")
        model.select(nil)
        XCTAssertNil(model.selectedVault)
    }

    func testEveryVaultHasExactlyOnePin() throws {
        let model = try makeModel()
        let ids = try BundledCatalog.load().vaults.map(\.id)
        XCTAssertEqual(Set(model.pins.map(\.id)), Set(ids))
        XCTAssertEqual(model.pins.count, ids.count)
    }
}

extension MapViewModelTests {
    func testShowOnMapSelectsAndZoomsInClose() throws {
        let model = try makeModel()
        model.showOnMap("vl-094")
        XCTAssertEqual(model.selectedVault?.id, "vl-094")
        XCTAssertEqual(model.camera.zoom, MapViewModel.showOnMapZoom)
        XCTAssertEqual(model.focusRequest, 1)
        model.zoomOut(side: 400)
        model.showOnMap("vl-094")
        XCTAssertEqual(model.camera.zoom, MapViewModel.showOnMapZoom, "shown again, it zooms back in")
        XCTAssertEqual(model.focusRequest, 2)
    }

    func testResetViewZoomsOutAndClosesSelection() throws {
        let model = try makeModel()
        model.select(try XCTUnwrap(model.pins.first).id)
        model.zoom(by: 4, side: 400)
        model.resetView()
        XCTAssertEqual(model.camera, MapCamera())
        XCTAssertNil(model.selectedId)
    }
}
