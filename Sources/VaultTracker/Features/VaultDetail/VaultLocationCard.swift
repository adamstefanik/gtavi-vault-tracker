import SwiftUI
import VaultTrackerCore

/// Map of Leonida centered on the vault, with the bank icon on it. Tapping it opens the Map tab on this vault.
struct VaultLocationCard: View {
    let vault: Vault
    let onOpen: () -> Void

    /// Zoom of the preview; the map tab itself starts at 1.
    private static let zoom = 6.0

    var body: some View {
        Button(action: onOpen) {
            GeometryReader { proxy in
                let side = Double(proxy.size.width)
                let point = GeoBounds.leonida.project(vault.coordinates)
                let camera = MapCamera().centered(on: point, side: side, zoom: Self.zoom)
                ZStack {
                    MapBackdrop(camera: camera, side: side)
                    Image("BankIcon", bundle: .module)
                        .resizable().scaledToFit()
                        .frame(width: 34, height: 34)
                }
            }
            .frame(height: 200)
            .clipShape(.rect(cornerRadius: 16))
            .overlay(alignment: .bottomTrailing) {
                Label("VIEW ON MAP", systemImage: "arrow.up.right")
                    .font(AppFont.mono(11, weight: .bold, relativeTo: .caption2))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .floatingGlass(in: .capsule, interactive: false)
                    .padding(10)
            }
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(InterimStyle.border) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Show \(vault.name) on the map")
    }
}
