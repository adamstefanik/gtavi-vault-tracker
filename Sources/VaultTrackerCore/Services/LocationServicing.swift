import Foundation

/// Device position, independent of any platform location type.
public struct DeviceLocation: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

public enum LocationPermission: Equatable, Sendable {
    case notDetermined, denied, granted
}

@MainActor
public protocol LocationServicing {
    /// Current permission, without asking the user.
    var permission: LocationPermission { get }
    /// Asks for When-In-Use access if needed. Returns false when denied.
    func requestAuthorization() async -> Bool
    /// Current position, or nil when denied or unavailable ("GPS OFFLINE").
    func currentLocation() async -> DeviceLocation?
}
