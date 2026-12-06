import SwiftUI
import VaultTrackerCore

/// Floating glass tab bar: the active tab is pink and sits on its own capsule, the others are white.
struct AppTabBar: View {
    /// Read inside this view's own body, so the highlight follows the selection on its own.
    let shell: AppShellViewModel
    /// Called when the already selected tab is tapped again (the shell pops that tab to its root).
    var onReselect: (AppTab) -> Void = { _ in }

    @Namespace private var selectionSpace

    var body: some View {
        GlassGroup(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in tabButton(tab) }
            }
            .padding(4)
            .floatingGlass(in: .capsule, interactive: false)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
        .animation(.smooth, value: shell.selectedTab)
        // Bars keep a usable height; the content below them scales to the largest sizes.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let isSelected = tab == shell.selectedTab
        return Button {
            if isSelected { onReselect(tab) } else { shell.select(tab) }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.systemImage).font(.system(size: 20))
                Text(tab.title)
                    .font(AppFont.mono(10, weight: .bold, relativeTo: .caption2))
                    .textCase(.uppercase)
                    .tracking(1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(isSelected ? Theme.primaryPink : Theme.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background { if isSelected { selectionIndicator } }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Pink capsule behind the active tab; it slides between tabs.
    private var selectionIndicator: some View {
        Capsule()
            .fill(Theme.primaryPink.opacity(0.2))
            .overlay { Capsule().strokeBorder(Theme.primaryPink.opacity(0.45)) }
            .matchedGeometryEffect(id: "selection", in: selectionSpace)
    }
}

#Preview {
    VStack {
        Spacer()
        AppTabBar(shell: AppShellViewModel())
    }
    .appBackground()
}
