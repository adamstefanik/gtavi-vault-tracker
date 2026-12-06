import SwiftUI

/// App-wide background: the pre-blurred `BackgroundBlurred` asset under a navy overlay.
/// The blur is baked into the asset (see `scripts/blur-background.swift`), so nothing is blurred at runtime.
struct AppBackground: View {
    static let assetName = "BackgroundBlurred"

    var body: some View {
        Theme.surface
            .overlay {
                Image(Self.assetName, bundle: .module)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay { Theme.overlay }
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// Background of the Map tab: the flat color of the map artwork, darkened like the map itself,
/// so the top bar and the strip under the tab bar blend into the map.
struct MapTabBackground: View {
    var body: some View {
        Theme.mapOcean
            .overlay { Theme.surfaceDim.opacity(0.55) }
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

extension View {
    /// Puts `AppBackground` behind the view, extending under the safe areas.
    func appBackground() -> some View {
        background { AppBackground() }
    }
}

#Preview {
    Text("VAULT TRACKER")
        .headingStyle()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .appBackground()
}
