import SwiftUI
import VaultTrackerCore

/// Hand-drawn geography of Leonida in latitude/longitude, projected with the same bounds as the pins
/// so the vaults sit where they should on the land.
enum LeonidaGeography {
    typealias LatLng = (lat: Double, lng: Double)

    /// Runs off the map to the north so no artificial edge shows.
    static let mainland: [LatLng] = [
        (28.00, -80.00), (26.40, -80.04), (26.20, -80.05), (25.95, -80.06), (25.80, -80.06), (25.68, -80.09),
        (25.55, -80.16), (25.40, -80.28), (25.25, -80.42), (25.15, -80.65), (25.10, -80.90), (25.14, -81.12),
        (25.30, -81.22), (25.50, -81.12), (25.70, -81.16), (25.85, -81.30), (26.05, -81.36), (26.35, -81.50),
        (28.00, -81.55),
    ]

    /// Chain of islands, drawn as one thick rounded line.
    static let keys: [LatLng] = [
        (25.05, -80.40), (24.95, -80.70), (24.80, -81.00), (24.68, -81.25), (24.62, -81.45), (24.58, -81.65), (24.55, -81.82),
    ]

    static let highways: [[LatLng]] = [
        [(26.30, -80.10), (25.86, -80.14), (25.77, -80.19), (25.65, -80.28), (25.40, -80.40), (25.20, -80.45), (25.05, -80.40)],
        [(25.77, -80.19), (25.90, -80.30), (26.05, -80.35), (26.30, -80.40)],
        keys,
    ]

    static let labels: [(text: String, lat: Double, lng: Double)] = [
        ("VICE CITY", 25.68, -80.30), ("AMBROSIA COUNTY", 26.17, -80.60), ("THE KEYS", 24.52, -81.05),
        ("PORT GELHORN", 24.45, -81.60), ("LEONIDA GULF", 25.45, -81.65), ("ATLANTIC", 25.3, -79.99),
    ]
}

/// The map itself: ocean, land, keys, highways and a tactical grid, drawn for a camera.
/// Animatable so that zoom and recenter buttons glide instead of jumping.
struct MapBackdrop: View, @preconcurrency Animatable {
    var camera: MapCamera
    let side: Double
    let bounds: GeoBounds

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { .init(camera.zoom, .init(camera.offsetX, camera.offsetY)) }
        set { camera = MapCamera(zoom: newValue.first, offsetX: newValue.second.first, offsetY: newValue.second.second) }
    }

    var body: some View {
        Canvas { context, size in
            func screen(_ lat: Double, _ lng: Double) -> CGPoint {
                let p = camera.screenPoint(for: bounds.project(Coordinate(lat: lat, lng: lng)), side: side,
                                           canvasWidth: size.width, canvasHeight: size.height)
                return CGPoint(x: p.x, y: p.y)
            }
            func path(_ points: [LeonidaGeography.LatLng], closed: Bool = false) -> Path {
                Path { path in
                    for (index, point) in points.enumerated() {
                        index == 0 ? path.move(to: screen(point.lat, point.lng)) : path.addLine(to: screen(point.lat, point.lng))
                    }
                    if closed { path.closeSubpath() }
                }
            }

            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.mapOcean))

            // Tactical grid every quarter degree.
            var grid = Path()
            for lat in stride(from: bounds.minLat.rounded(.down), through: bounds.maxLat.rounded(.up), by: 0.25) {
                let y = screen(lat, bounds.minLng).y
                grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: size.width, y: y))
            }
            for lng in stride(from: bounds.minLng.rounded(.down), through: bounds.maxLng.rounded(.up), by: 0.25) {
                let x = screen(bounds.minLat, lng).x
                grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: size.height))
            }
            context.stroke(grid, with: .color(.white.opacity(0.04)), lineWidth: 0.5)

            let land = path(LeonidaGeography.mainland, closed: true)
            context.fill(land, with: .color(Theme.mapLand))
            context.stroke(land, with: .color(.white.opacity(0.10)), lineWidth: 1)

            let keysWidth = max(14, min(0.03 * side * camera.zoom, 44))
            context.stroke(path(LeonidaGeography.keys), with: .color(Theme.mapLand),
                           style: StrokeStyle(lineWidth: keysWidth, lineCap: .round, lineJoin: .round))

            for highway in LeonidaGeography.highways {
                context.stroke(path(highway), with: .color(Theme.mapHighway.opacity(0.8)),
                               style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }

            for label in LeonidaGeography.labels {
                let text = Text(label.text).font(AppFont.mono(9, weight: .bold)).tracking(2).foregroundStyle(Theme.textMuted)
                context.draw(text, at: screen(label.lat, label.lng))
            }
        }
        .accessibilityHidden(true)
    }
}
