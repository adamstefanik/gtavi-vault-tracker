import Foundation
import Observation

public struct MapPin: Identifiable, Equatable, Sendable {
    public enum State: Sendable { case robbed, available }

    public let id: String
    public let name: String
    public let point: MapPoint
    public let state: State
}

@MainActor @Observable
public final class MapViewModel {
    public private(set) var selectedId: String?
    public private(set) var camera = MapCamera()
    /// Counts requests to bring the selection into view, also when the same vault is shown again.
    public private(set) var focusRequest = 0
    /// Zoom when a vault is opened from its detail ("view on map"): close enough to see the streets.
    public static let showOnMapZoom = 6.0

    private let repository: VaultRepository

    public init(repository: VaultRepository) {
        self.repository = repository
    }

    /// Load state of the catalog, so the screen can show loading, empty and error instead of an empty map.
    public var phase: LoadPhase { repository.phase }

    // MARK: Projection

    public var bounds: GeoBounds { .leonida }

    public func point(for coordinate: Coordinate) -> MapPoint {
        bounds.project(coordinate)
    }

    // MARK: Pins

    /// One pin per vault.
    public var pins: [MapPin] {
        let bounds = bounds
        return repository.vaults.map { vault in
            MapPin(id: vault.id, name: vault.name, point: bounds.project(vault.coordinates),
                   state: repository.isRobbed(vault.id) ? .robbed : .available)
        }
    }

    // MARK: Selection

    public func select(_ id: String?) { selectedId = id }

    /// Selects the vault and asks the screen to zoom in close on it.
    public func showOnMap(_ id: String) {
        camera = MapCamera(zoom: Self.showOnMapZoom)
        selectedId = id
        focusRequest += 1
    }

    /// The selected pin, nil when no vault is selected.
    public var selectedPin: MapPin? {
        guard let selectedId else { return nil }
        return pins.first { $0.id == selectedId }
    }

    public var selectedVault: Vault? {
        guard let pin = selectedPin else { return nil }
        return repository.vault(id: pin.id)
    }

    public func isRobbed(_ vault: Vault) -> Bool { repository.isRobbed(vault.id) }

    /// "PACIFIC RESERVE"
    public func calloutText(for pin: MapPin) -> String {
        pin.name.uppercased()
    }

    public static func compactPayout(_ vault: Vault) -> String {
        "$\(vault.payoutMin / 1000)K–$\(vault.payoutMax / 1000)K"
    }

    public func swatLabel(for vault: Vault) -> String { "\(vault.swatResponseSeconds)s" }

    // MARK: Camera

    public func zoomIn(side: Double) { camera = camera.zoomed(by: MapCamera.buttonStep, side: side) }
    public func zoomOut(side: Double) { camera = camera.zoomed(by: 1 / MapCamera.buttonStep, side: side) }
    /// Zooms all the way out and centers the whole map; closes the drawer.
    public func resetView() {
        selectedId = nil
        camera = MapCamera()
    }
    public func zoom(by factor: Double, side: Double) { camera = camera.zoomed(by: factor, side: side) }
    public func pan(dx: Double, dy: Double, side: Double) { camera = camera.panned(dx: dx, dy: dy, side: side) }

    /// Brings the selected pin into view: zooms in to at least `minZoom` and moves the pin up by `verticalShift`
    /// points, so a bottom drawer does not cover it.
    public func focusSelection(side: Double, minZoom: Double = 2.5, verticalShift: Double = 0) {
        guard let pin = selectedPin else { return }
        var focused = camera.centered(on: pin.point, side: side, zoom: max(camera.zoom, minZoom))
        focused.offsetY -= verticalShift
        camera = focused.clamped(side: side)
    }
}
