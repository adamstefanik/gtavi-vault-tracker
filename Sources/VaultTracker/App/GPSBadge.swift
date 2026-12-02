import SwiftUI
import VaultTrackerCore

/// "LIVE 50.08°N 14.42°E" uplink badge, or "GPS OFFLINE" when location is unavailable.
struct GPSBadge: View {
    let model: LocationBadgeViewModel

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(model.label)
                .font(AppFont.mono(11, weight: .bold, relativeTo: .caption2))
                .tracking(1)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Theme.card, in: .capsule)
        .overlay { Capsule().strokeBorder(color.opacity(0.4)) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.isLive ? "GPS uplink live" : model.label)
    }

    private var color: Color {
        switch model.state {
        case .live: Theme.cyan
        case .locating: Theme.textSecondary
        case .offline: Theme.danger
        }
    }
}
