import SwiftUI

/// App-wide background (CLAUDE.md §7.3): the pre-blurred `BackgroundBlurred` asset under a navy overlay.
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

extension View {
    /// Puts `AppBackground` behind the view, extending under the safe areas.
    func appBackground() -> some View {
        background { AppBackground() }
    }
}

#Preview {
    Text("VAULT TRACKER VI")
        .headingStyle()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .appBackground()
}
