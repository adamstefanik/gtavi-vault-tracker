import SwiftUI
import VaultTrackerCore

/// Pin icon: robbed = green check, otherwise the bank icon.
struct MapPinView: View {
    let pin: MapPin
    let isSelected: Bool

    var body: some View {
        ZStack {
            switch pin.state {
            case .robbed:
                Circle().fill(Theme.success).frame(width: 24, height: 24)
                Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(Theme.surface)
            case .available:
                Image("BankIcon", bundle: .module).resizable().scaledToFit().frame(width: 26, height: 26)
            }
            if isSelected {
                Circle().strokeBorder(Theme.textPrimary, lineWidth: 2).frame(width: 32, height: 32)
            }
        }
        .frame(width: 44, height: 44)
        .contentShape(.circle)
    }
}

/// Label above the selected pin, e.g. "PACIFIC RESERVE".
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
            .accessibilityHidden(true)
    }
}
