import CoreLocation

/// Real `LocationServicing` backed by `CLLocationManager` (When-In-Use permission).
@MainActor
public final class LocationService: NSObject, LocationServicing, @preconcurrency CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var authorizationContinuation: CheckedContinuation<Bool, Never>?
    private var locationContinuation: CheckedContinuation<DeviceLocation?, Never>?

    public override init() {
        super.init()
        manager.delegate = self
        // The badge only shows two decimals, so coarse accuracy is enough and fixes faster.
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public var permission: LocationPermission {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: .granted
        case .notDetermined: .notDetermined
        default: .denied
        }
    }

    private var isAuthorized: Bool {
        manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways
    }

    public func requestAuthorization() async -> Bool {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            return true
        case .notDetermined:
            // A newer request supersedes a pending one.
            authorizationContinuation?.resume(returning: false)
            return await withCheckedContinuation { continuation in
                authorizationContinuation = continuation
                manager.requestWhenInUseAuthorization()
            }
        default:
            return false
        }
    }

    public func currentLocation() async -> DeviceLocation? {
        guard isAuthorized else { return nil }
        locationContinuation?.resume(returning: nil)
        return await withCheckedContinuation { continuation in
            locationContinuation = continuation
            manager.requestLocation()
        }
    }

    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager.authorizationStatus != .notDetermined else { return }
        authorizationContinuation?.resume(returning: isAuthorized)
        authorizationContinuation = nil
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let location = locations.last.map {
            DeviceLocation(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
        }
        locationContinuation?.resume(returning: location)
        locationContinuation = nil
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        locationContinuation?.resume(returning: nil)
        locationContinuation = nil
    }
}
