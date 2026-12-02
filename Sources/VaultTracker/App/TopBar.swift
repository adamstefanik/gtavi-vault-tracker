import SwiftUI
import VaultTrackerCore

/// Brand header with search and avatar, plus a slot for the GPS uplink badge.
struct TopBar<Accessory: View>: View {
    let shell: AppShellViewModel
    @Binding var searchText: String
    @ViewBuilder var accessory: Accessory
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "shield.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(Theme.primaryPink)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(AppInfo.name).headingStyle(size: 17, tracking: 2, relativeTo: .headline)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text("GTA VI // LEONIDA STATE")
                        .font(AppFont.mono(10, relativeTo: .caption2))
                        .tracking(1)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 8)
                Button { shell.toggleSearch() } label: {
                    Image(systemName: shell.isSearching ? "xmark" : "magnifyingglass")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(shell.isSearching ? Theme.primaryPink : Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(shell.isSearching ? "Close search" : "Search vaults")
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
            if shell.isSearching {
                searchField
            }
            accessory
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .onChange(of: shell.isSearching) { _, isSearching in searchFocused = isSearching }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.textMuted)
            TextField("Search vaults", text: $searchText)
                .font(AppFont.mono(14, relativeTo: .body))
                .foregroundStyle(Theme.textPrimary)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.textMuted)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
        .background(Theme.card, in: .rect(cornerRadius: Theme.Radius.small))
        .overlay { RoundedRectangle(cornerRadius: Theme.Radius.small).strokeBorder(Theme.borderCard) }
    }
}
