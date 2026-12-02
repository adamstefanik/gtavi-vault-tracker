import SwiftUI
import VaultTrackerCore

/// Bottom panel for the selected vault: key facts, "PLAN ROUTE & BREACH" (opens the detail) and "Waypoint".
struct IntelDrawer: View {
    let vault: Vault
    let model: MapViewModel
    /// The drawer scrolls instead of growing past this height (large text sizes).
    var maxHeight: CGFloat = .infinity
    var onClose: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }.scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxHeight: maxHeight)
        .glassCard(active: true, radius: 20, padding: 16)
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

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { badges }
                VStack(alignment: .leading, spacing: 6) { badges }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(vault.name).headingStyle(size: 20, tracking: 1.5, relativeTo: .title3)
                Text(vault.region)
                    .font(AppFont.mono(12, relativeTo: .caption))
                    .foregroundStyle(Theme.textSecondary)
            }

            specs

            VStack(spacing: 8) {
                NavigationLink(value: vault.id) { Text("Plan route & breach →") }
                    .buttonStyle(PrimaryButtonStyle(style: .primary))
                PrimaryButton(
                    title: model.isWaypoint(vault) ? "Waypoint set" : "Waypoint",
                    systemImage: model.isWaypoint(vault) ? "checkmark.circle.fill" : "scope",
                    style: .secondary
                ) { model.toggleWaypoint(vault) }
                .accessibilityHint(model.isWaypoint(vault) ? "Clears the active target" : "Sets this vault as the active target")
            }
        }
    }

    @ViewBuilder private var badges: some View {
        Badge(text: vault.securityTier.rawValue, color: vault.securityTier.color)
        Badge(text: vault.securityTier.shortLabel, color: Theme.amber)
        Badge(text: vault.displayCode, color: Theme.textSecondary)
        if model.isRobbed(vault) { Badge(text: "ROBBED", color: Theme.statusRobbed) }
    }

    /// Two columns normally, one column at accessibility text sizes.
    @ViewBuilder private var specs: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                spec("PAYOUT", vault.payoutShort, color: Theme.textGold)
                spec("LOOT", vault.lootType)
                spec("SWAT RESPONSE", model.swatLabel(for: vault))
                spec("ENTRY", vault.entryVector)
            }
        } else {
            Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    spec("PAYOUT", vault.payoutShort, color: Theme.textGold)
                    spec("LOOT", vault.lootType)
                }
                GridRow {
                    spec("SWAT RESPONSE", model.swatLabel(for: vault))
                    spec("ENTRY", vault.entryVector)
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
            Text(value)
                .font(AppFont.mono(13, weight: .bold, relativeTo: .footnote))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
