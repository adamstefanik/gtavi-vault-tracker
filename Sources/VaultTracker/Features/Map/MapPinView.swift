import SwiftUI
import VaultTrackerCore

/// Pin icon: waypoint = pink beacon, robbed = green check, vault = cyan building, safe/ATM = small gray icon.
struct MapPinView: View {
    let pin: MapPin
    let isSelected: Bool
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            switch pin.state {
            case .target:
                Circle().stroke(Theme.primaryPink, lineWidth: 2)
                    .frame(width: 18, height: 18)
                    .scaleEffect(pulse ? 2.4 : 1)
                    .opacity(pulse ? 0 : 0.9)
                Circle().fill(Theme.primaryPink).frame(width: 20, height: 20)
                Image(systemName: "scope").font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.textPrimary)
            case .robbed:
                Circle().fill(Theme.success).frame(width: 24, height: 24)
                Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(Theme.surface)
            case .available:
                Circle().fill(Theme.surface).frame(width: 24, height: 24)
                Circle().strokeBorder(Theme.cyan, lineWidth: 1.5).frame(width: 24, height: 24)
                Image(systemName: "building.columns.fill").font(.system(size: 11)).foregroundStyle(Theme.cyan)
            case .poi:
                Circle().fill(Theme.surfaceDim).frame(width: 16, height: 16)
                Circle().strokeBorder(Theme.textMuted, lineWidth: 1).frame(width: 16, height: 16)
                Image(systemName: pin.kind == .safe ? "lock.fill" : "dollarsign")
                    .font(.system(size: 8, weight: .bold)).foregroundStyle(Theme.textSecondary)
            }
            if isSelected {
                Circle().strokeBorder(Theme.textPrimary, lineWidth: 2).frame(width: 32, height: 32)
            }
        }
        .frame(width: pin.kind == .vault ? 44 : 32, height: pin.kind == .vault ? 44 : 32)
        .contentShape(.circle)
        .onAppear {
            guard pin.state == .target, !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { pulse = true }
        }
    }
}

/// Label above the selected pin, e.g. "PACIFIC RESERVE • $250K–$450K • TIER 3".
struct MapCallout: View {
    let text: String

    var body: some View {
        Text(text)
            .font(AppFont.mono(10, weight: .bold, relativeTo: .caption2))
            .tracking(0.5)
            .foregroundStyle(Theme.textPrimary)
            .fixedSize()
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background { Capsule().fill(.ultraThinMaterial).overlay { Capsule().fill(Theme.cardActive) } }
            .overlay { Capsule().strokeBorder(Theme.borderSubtle.opacity(4)) }
            .accessibilityHidden(true)
    }
}
