import SwiftUI
import VaultTrackerCore

/// Bottom panel for the selected vault: key facts, "PLAN ROUTE & BREACH" (opens the detail) and "Waypoint".
struct IntelDrawer: View {
    let vault: Vault
    let model: MapViewModel
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule().fill(Theme.textMuted.opacity(0.6)).frame(width: 40, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 2)
                .accessibilityHidden(true)

            HStack(spacing: 6) {
                Badge(text: vault.securityTier.rawValue, color: vault.securityTier.color)
                Badge(text: vault.securityTier.shortLabel, color: Theme.amber)
                Badge(text: vault.displayCode, color: Theme.textSecondary)
                if model.isRobbed(vault) { Badge(text: "ROBBED", color: Theme.statusRobbed) }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(vault.name).headingStyle(size: 20, tracking: 1.5, relativeTo: .title3)
                Text(vault.region)
                    .font(AppFont.mono(12, relativeTo: .caption))
                    .foregroundStyle(Theme.textSecondary)
            }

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
        .glassCard(active: true, radius: 20, padding: 16)
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                if value.translation.height > 60 { onClose() }
            }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Intel for \(vault.name)")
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
    }
}
