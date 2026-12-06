import SwiftUI
import VaultTrackerCore

/// Bottom panel for the selected vault: name, region and key facts.
struct IntelDrawer: View {
    let vault: Vault
    let model: MapViewModel
    /// The drawer scrolls instead of growing past this height (large text sizes).
    var maxHeight: CGFloat = .infinity
    var onClose: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Sized to its content; only the largest text sizes scroll, so the panel never grows past `maxHeight`.
        Group {
            if typeSize.isAccessibilitySize {
                ScrollView { content }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(maxHeight: maxHeight)
            } else {
                content
            }
        }
        .glassPanel(radius: 20, active: true, padding: 16)
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                if value.translation.height > 60 { onClose() }
            }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Intel for \(vault.name)")
        // Two-finger scrub (VoiceOver) closes the drawer.
        .accessibilityAction(.escape) { onClose() }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule().fill(Theme.textMuted.opacity(0.6)).frame(width: 40, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 2)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(vault.name).headingStyle(size: 20, tracking: 1.5, relativeTo: .title3)
                Text(vault.region)
                    .font(AppFont.mono(12, relativeTo: .caption))
                    .foregroundStyle(Theme.textSecondary)
            }

            specs
        }
    }

    /// Two columns normally, one column at accessibility text sizes.
    @ViewBuilder private var specs: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                spec("PAYOUT", vault.payoutShort, color: Theme.textGold)
                spec("SWAT RESPONSE", model.swatLabel(for: vault))
                spec("ENTRY FROM BACK", vault.backEntryLabel)
            }
        } else {
            Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    spec("PAYOUT", vault.payoutShort, color: Theme.textGold)
                    spec("SWAT RESPONSE", model.swatLabel(for: vault))
                }
                GridRow {
                    spec("ENTRY FROM BACK", vault.backEntryLabel)
                }
            }
        }
    }

    private func spec(_ title: String, _ value: String, color: Color = Theme.textPrimary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(AppFont.mono(10, weight: .bold, relativeTo: .caption2))
                .tracking(1)
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(AppFont.mono(13, weight: .bold, relativeTo: .footnote))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
