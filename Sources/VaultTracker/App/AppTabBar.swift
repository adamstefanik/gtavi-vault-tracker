import SwiftUI
import VaultTrackerCore

/// Custom bottom tab bar: the active tab is pink with a thin glowing line on top (CLAUDE.md §7.4).
struct AppTabBar: View {
    let selection: AppTab
    let onSelect: (AppTab) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = tab == selection
                Button { onSelect(tab) } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage).font(.system(size: 20))
                        Text(tab.title)
                            .font(AppFont.mono(10, weight: .bold, relativeTo: .caption2))
                            .textCase(.uppercase)
                            .tracking(1)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(isSelected ? Theme.primaryPink : Theme.textMuted)
                    .frame(maxWidth: .infinity, minHeight: 49)
                    .overlay(alignment: .top) {
                        if isSelected {
                            Capsule()
                                .fill(Theme.primaryPink)
                                .frame(width: 36, height: 2)
                                .shadow(color: Theme.primaryPink, radius: 4)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.top, 4)
        // Bars keep a usable height; the content below them scales to the largest sizes.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background {
            Rectangle().fill(.ultraThinMaterial)
                .overlay { Theme.surfaceDim.opacity(0.7) }
                .overlay(alignment: .top) { Rectangle().fill(Theme.borderCard).frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

#Preview {
    VStack {
        Spacer()
        AppTabBar(selection: .vaults) { _ in }
    }
    .appBackground()
}
