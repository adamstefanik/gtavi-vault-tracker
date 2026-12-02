import Foundation
import Observation

/// State of the GPS uplink badge in the top bar.
@MainActor @Observable
public final class LocationBadgeViewModel {
    public enum State: Equatable, Sendable {
        case locating
        case live(DeviceLocation)
        case offline
    }

    public private(set) var state: State = .locating

    private let service: any LocationServicing
    private var isRefreshing = false

    public init(service: any LocationServicing) {
        self.service = service
    }

    /// Asks for permission if needed and reads the position. Denial or failure becomes `.offline`, never an error.
    public func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        if await service.requestAuthorization(), let location = await service.currentLocation() {
            state = .live(location)
        } else {
            state = .offline
        }
    }

    public var isLive: Bool {
        if case .live = state { true } else { false }
    }

    public var label: String {
        switch state {
        case .locating: "ACQUIRING GPS…"
        case .live(let location): "LIVE \(Self.format(location))"
        case .offline: "GPS OFFLINE"
        }
    }

    /// "50.08°N 14.42°E"
    public static func format(_ location: DeviceLocation) -> String {
        let lat = String(format: "%.2f°%@", abs(location.latitude), location.latitude >= 0 ? "N" : "S")
        let lng = String(format: "%.2f°%@", abs(location.longitude), location.longitude >= 0 ? "E" : "W")
        return "\(lat) \(lng)"
    }
}
