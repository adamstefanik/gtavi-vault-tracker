import Foundation

/// A position on the map, normalized to 0...1 (x to the east, y to the south).
public struct MapPoint: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// Geographic bounding box that the map covers.
public struct GeoBounds: Equatable, Sendable {
    public let minLat: Double
    public let maxLat: Double
    public let minLng: Double
    public let maxLng: Double

    public init(minLat: Double, maxLat: Double, minLng: Double, maxLng: Double) {
        self.minLat = minLat
        self.maxLat = maxLat
        self.minLng = minLng
        self.maxLng = maxLng
    }

    /// Smallest box around the coordinates, grown by `padding` (a fraction of each span) on every side.
    public static func enclosing(_ coordinates: [Coordinate], padding: Double = 0.12) -> GeoBounds {
        guard let first = coordinates.first else {
            return GeoBounds(minLat: 24, maxLat: 26, minLng: -82, maxLng: -80)
        }
        var minLat = first.lat, maxLat = first.lat, minLng = first.lng, maxLng = first.lng
        for c in coordinates {
            minLat = min(minLat, c.lat); maxLat = max(maxLat, c.lat)
            minLng = min(minLng, c.lng); maxLng = max(maxLng, c.lng)
        }
        // A single point (or a line) would give a zero span.
        let latPad = max(maxLat - minLat, 0.1) * padding
        let lngPad = max(maxLng - minLng, 0.1) * padding
        return GeoBounds(minLat: minLat - latPad, maxLat: maxLat + latPad,
                         minLng: minLng - lngPad, maxLng: maxLng + lngPad)
    }

    /// Linear projection: north is up, so latitude is inverted.
    public func project(_ coordinate: Coordinate) -> MapPoint {
        let width = max(maxLng - minLng, .leastNonzeroMagnitude)
        let height = max(maxLat - minLat, .leastNonzeroMagnitude)
        return MapPoint(x: (coordinate.lng - minLng) / width, y: (maxLat - coordinate.lat) / height)
    }
}

/// Pan and zoom of the map. The map is a square of side `side` points, centered in the canvas;
/// `offsetX/Y` move it in screen points.
public struct MapCamera: Equatable, Sendable {
    public static let minZoom = 1.0
    public static let maxZoom = 10.0
    /// Factor of the + and − buttons.
    public static let buttonStep = 1.5
    /// Zoom used when recentering on a target.
    public static let focusZoom = 4.0

    public var zoom: Double
    public var offsetX: Double
    public var offsetY: Double

    public init(zoom: Double = 1, offsetX: Double = 0, offsetY: Double = 0) {
        self.zoom = zoom
        self.offsetX = offsetX
        self.offsetY = offsetY
    }

    /// Scales around the center of the screen; the point under the center stays there.
    public func zoomed(by factor: Double, side: Double) -> MapCamera {
        let newZoom = min(max(zoom * factor, Self.minZoom), Self.maxZoom)
        let ratio = newZoom / zoom
        return MapCamera(zoom: newZoom, offsetX: offsetX * ratio, offsetY: offsetY * ratio).clamped(side: side)
    }

    public func panned(dx: Double, dy: Double, side: Double) -> MapCamera {
        MapCamera(zoom: zoom, offsetX: offsetX + dx, offsetY: offsetY + dy).clamped(side: side)
    }

    /// Puts `point` in the middle of the screen.
    public func centered(on point: MapPoint, side: Double, zoom newZoom: Double? = nil) -> MapCamera {
        let z = min(max(newZoom ?? zoom, Self.minZoom), Self.maxZoom)
        return MapCamera(zoom: z, offsetX: -(point.x - 0.5) * side * z, offsetY: -(point.y - 0.5) * side * z)
            .clamped(side: side)
    }

    /// Keeps the middle of the map within the screen center's reach.
    public func clamped(side: Double) -> MapCamera {
        let limit = side * zoom / 2
        return MapCamera(zoom: zoom, offsetX: min(max(offsetX, -limit), limit), offsetY: min(max(offsetY, -limit), limit))
    }

    /// Screen position of a map point.
    public func screenPoint(for point: MapPoint, side: Double, canvasWidth: Double, canvasHeight: Double) -> MapPoint {
        MapPoint(x: canvasWidth / 2 + offsetX + (point.x - 0.5) * side * zoom,
                 y: canvasHeight / 2 + offsetY + (point.y - 0.5) * side * zoom)
    }
}
