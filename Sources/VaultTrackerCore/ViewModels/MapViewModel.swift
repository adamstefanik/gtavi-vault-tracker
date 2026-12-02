import Foundation
import Observation

public struct MapPin: Identifiable, Equatable, Sendable {
    public enum Kind: Sendable { case vault, safe, atm }
    /// `target` is the waypoint. A robbed vault shows as `robbed` even if it is the waypoint.
    public enum State: Sendable { case target, robbed, available, poi }

    public let id: String
    public let name: String
    public let point: MapPoint
    public let kind: Kind
    public let state: State
    /// Lowercased text the search matches against.
    let keywords: String

    /// Drawing order: points of interest below vaults, the waypoint on top.
    var layer: Int {
        switch state {
        case .poi: 0
        case .available, .robbed: 1
        case .target: 2
        }
    }
}

public enum MapFilter: String, CaseIterable, Identifiable, Sendable {
    case allVaults = "ALL VAULTS", banks = "BANKS", safes = "SAFES", cleared = "CLEARED"
    public var id: String { rawValue }
}

@MainActor @Observable
public final class MapViewModel {
    public var filter: MapFilter = .allVaults
    public var searchText = ""
    /// Layer toggle: safes and ATMs on the map.
    public var showPOIs = true
    public private(set) var selectedId: String?
    public private(set) var camera = MapCamera()

    private let repository: VaultRepository

    public init(repository: VaultRepository) {
        self.repository = repository
    }

    /// Load state of the catalog, so the screen can show loading, empty and error instead of an empty map.
    public var phase: LoadPhase { repository.phase }

    // MARK: Projection

    public var bounds: GeoBounds {
        GeoBounds.enclosing(repository.vaults.map(\.coordinates) + repository.pois.map(\.coordinates))
    }

    public func point(for coordinate: Coordinate) -> MapPoint {
        bounds.project(coordinate)
    }

    // MARK: Pins

    public var allPins: [MapPin] {
        let bounds = bounds
        let waypointId = repository.waypoint?.id
        let vaultPins = repository.vaults.map { vault in
            let state: MapPin.State = if repository.isRobbed(vault.id) {
                .robbed
            } else if vault.id == waypointId {
                .target
            } else {
                .available
            }
            return MapPin(id: vault.id, name: vault.name, point: bounds.project(vault.coordinates), kind: .vault, state: state,
                          keywords: "\(vault.name) \(vault.location) \(vault.region)".lowercased())
        }
        let poiPins = repository.pois.map { poi in
            MapPin(id: poi.id, name: poi.name, point: bounds.project(poi.coordinates), kind: poi.type == .safe ? .safe : .atm,
                   state: .poi, keywords: poi.name.lowercased())
        }
        return poiPins + vaultPins
    }

    private func pins(for filter: MapFilter) -> [MapPin] {
        let all = allPins
        switch filter {
        case .allVaults: return all.filter { $0.kind == .vault || showPOIs }
        case .banks: return all.filter { $0.kind == .vault }
        case .safes: return all.filter { $0.kind == .safe }
        case .cleared: return all.filter { $0.state == .robbed }
        }
    }

    /// Pins for the current pill and search, in drawing order.
    public var visiblePins: [MapPin] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matching = pins(for: filter).filter { query.isEmpty || $0.keywords.contains(query) }
        return matching.enumerated()
            .sorted { ($0.element.layer, $0.offset) < ($1.element.layer, $1.offset) }
            .map(\.element)
    }

    /// Pill counts ignore the search text and the layer toggle.
    public func count(for filter: MapFilter) -> Int {
        switch filter {
        case .allVaults, .banks: repository.vaults.count
        case .safes: repository.pois.filter { $0.type == .safe }.count
        case .cleared: repository.robbedVaults.count
        }
    }

    public func label(for filter: MapFilter) -> String { "\(filter.rawValue) (\(count(for: filter)))" }

    // MARK: Selection

    public func select(_ id: String?) { selectedId = id }

    /// The selected pin, only while it is visible with the current filter and search.
    public var selectedPin: MapPin? {
        guard let selectedId else { return nil }
        return visiblePins.first { $0.id == selectedId }
    }

    public var selectedVault: Vault? {
        guard let pin = selectedPin, pin.kind == .vault else { return nil }
        return repository.vault(id: pin.id)
    }

    public func isRobbed(_ vault: Vault) -> Bool { repository.isRobbed(vault.id) }

    /// "PACIFIC RESERVE • $250K–$450K • TIER 3"
    public func calloutText(for pin: MapPin) -> String {
        if let vault = repository.vault(id: pin.id) {
            return "\(vault.name.uppercased()) • \(Self.compactPayout(vault)) • \(vault.securityTier.shortLabel)"
        }
        return "\(pin.name.uppercased()) • \(pin.kind == .safe ? "SAFE" : "ATM")"
    }

    public static func compactPayout(_ vault: Vault) -> String {
        "$\(vault.payoutMin / 1000)K–$\(vault.payoutMax / 1000)K"
    }

    public func swatLabel(for vault: Vault) -> String { "~\(vault.swatResponseSeconds)s" }

    // MARK: Waypoint

    public func isWaypoint(_ vault: Vault) -> Bool { repository.waypoint?.id == vault.id }

    /// Sets the vault as the active target, or clears it if it already is. Persisted by the repository.
    public func toggleWaypoint(_ vault: Vault) {
        repository.setWaypoint(isWaypoint(vault) ? nil : vault.id)
    }

    // MARK: Camera

    public func zoomIn(side: Double) { camera = camera.zoomed(by: MapCamera.buttonStep, side: side) }
    public func zoomOut(side: Double) { camera = camera.zoomed(by: 1 / MapCamera.buttonStep, side: side) }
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

    /// Centers on the active target: the waypoint, else the selected vault, else the whole map.
    public func recenter(side: Double) {
        if let waypoint = repository.waypoint {
            camera = camera.centered(on: point(for: waypoint.coordinates), side: side, zoom: MapCamera.focusZoom)
        } else if let pin = selectedPin {
            camera = camera.centered(on: pin.point, side: side, zoom: MapCamera.focusZoom)
        } else {
            camera = MapCamera()
        }
    }
}
