import SwiftUI
import VaultTrackerCore

/// Custom bottom tab bar: the active tab is pink.
struct AppTabBar: View {
    /// Read inside this view's own body, so the highlight follows the selection on its own.
    let shell: AppShellViewModel

    /// Height of the home indicator area at the bottom of the screen.
    private static var bottomSafeArea: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.safeAreaInsets.bottom }
            .first ?? 0
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = tab == shell.selectedTab
                Button { shell.select(tab) } label: {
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
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.top, 4)
        // Centers the icons in the whole footer, including the strip above the home indicator.
        .offset(y: (Self.bottomSafeArea - 4) / 2)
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
        AppTabBar(shell: AppShellViewModel())
    }
    .appBackground()
}
