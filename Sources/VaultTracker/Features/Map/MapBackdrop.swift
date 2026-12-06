import SwiftUI
import VaultTrackerCore

/// The map itself: the Leonida image drawn for a camera.
/// Animatable so that the zoom buttons glide instead of jumping.
struct MapBackdrop: View, @preconcurrency Animatable {
    var camera: MapCamera
    let side: Double

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { .init(camera.zoom, .init(camera.offsetX, camera.offsetY)) }
        set { camera = MapCamera(zoom: newValue.first, offsetX: newValue.second.first, offsetY: newValue.second.second) }
    }

    var body: some View {
        Canvas { context, size in
            // The image is a square that covers the whole map; the camera decides where its corners are.
            let topLeft = camera.screenPoint(for: MapPoint(x: 0, y: 0), side: side,
                                             canvasWidth: size.width, canvasHeight: size.height)
            let extent = side * camera.zoom
            let rect = CGRect(x: topLeft.x, y: topLeft.y, width: extent, height: extent)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.mapOcean))
            context.draw(context.resolve(Image("LeonidaMap", bundle: .module)), in: rect)
            // Darkens the map so the pins stand out and it sits with the rest of the app.
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.surfaceDim.opacity(0.55)))
        }
        .accessibilityHidden(true)
    }
}
