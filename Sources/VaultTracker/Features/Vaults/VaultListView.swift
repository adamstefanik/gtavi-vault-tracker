import SwiftUI
import VaultTrackerCore

struct VaultListView: View {
    @State var model: VaultListViewModel

    var body: some View {
        content
            .appBackground()
            .sensoryFeedback(.impact, trigger: model.cleared)
            .sensoryFeedback(.success, trigger: model.trophyUnlockCount)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loading:
            withTopBar { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
        case .empty:
            withTopBar { ContentUnavailableView("No vaults in the catalog", systemImage: "tray") }
        case .error(let message):
            withTopBar {
                ContentUnavailableView("Intel unavailable", systemImage: "exclamationmark.triangle", description: Text(message))
            }
        case .loaded:
            ScrollView {
                VStack(spacing: 0) {
                    // Scrolls with the list and fades out gradually as it leaves the top edge.
                    TopBar()
                        .scrollTransition(.interactive) { content, phase in
                            content.opacity(1 + min(0, phase.value))
                        }
                    LazyVStack(spacing: 12) {
                        if let banner = model.syncBanner {
                            Label(banner, systemImage: "wifi.slash")
                                .font(AppFont.mono(12, weight: .bold, relativeTo: .caption))
                                .foregroundStyle(InterimStyle.amber)
                        }
                        IntroCard()
                        TrophyCard(model: model)
                        vaultCards
                    }
                    .padding(16)
                }
            }
            // Unstructured task: SwiftUI may cancel the refresh action when the list re-renders mid-request.
            .refreshable { await Task { await model.sync() }.value }
        }
    }

    private func withTopBar(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: 0) {
            TopBar()
            content()
        }
    }

    private var vaultCards: some View {
        ForEach(model.vaults) { vault in
            VaultCard(vault: vault, model: model)
        }
    }
}

private struct IntroCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("BEST WAY TO MAKE MONEY")
                .font(AppFont.display(.headline))
                .foregroundStyle(InterimStyle.gold)
            Text("Vault robberies are best way to make money in the game.\n\nTo get access, progress through Yasmani's questline to Chapter 4. That unlocks his jobs for tracking a van, which then arrives to open the vault and deposits the cash inside.")
                .font(AppFont.text(.footnote))
                .foregroundStyle(InterimStyle.secondary)
        }
        .interimCard()
    }
}

private struct TrophyCard: View {
    let model: VaultListViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("MAXIMUM WITHDRAWAL").font(AppFont.display(.headline))
                    Text("Rob \(VaultListViewModel.trophyGoal) bank vaults and escape.")
                        .font(AppFont.text(.subheadline)).foregroundStyle(InterimStyle.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: model.isTrophyUnlocked ? "trophy.fill" : "trophy")
                    .font(.system(size: 24))
                    .foregroundStyle(Color(red: 0.80, green: 0.50, blue: 0.20))
                    .symbolEffect(.bounce, value: model.trophyUnlockCount)
                    .accessibilityHidden(true)
            }
            ProgressView(value: model.trophyProgress).tint(InterimStyle.amber)
            Text(model.trophyCaption)
                .font(AppFont.mono(12, relativeTo: .caption))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .interimCard()
        .animation(.spring, value: model.cleared)
    }
}

private struct VaultCard: View {
    let vault: Vault
    let model: VaultListViewModel

    var body: some View {
        let isRobbed = model.isRobbed(vault)
        HStack(spacing: 12) {
            NavigationLink(value: vault.id) {
                VStack(alignment: .leading, spacing: 6) {
                    // The icon sits next to the name and is as tall as its text.
                    HStack(spacing: 8) {
                        Image("BankIcon", bundle: .module)
                            .resizable().scaledToFit()
                            .frame(width: 22, height: 22)
                            .accessibilityHidden(true)
                        Text(vault.name).font(AppFont.text(.headline, weight: .semibold)).foregroundStyle(.white)
                    }
                    Text(vault.location).font(AppFont.text(.subheadline)).foregroundStyle(InterimStyle.secondary)
                    Text(vault.payoutShort).font(AppFont.mono(15, weight: .bold, relativeTo: .subheadline)).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            Button {
                withAnimation { model.toggleRobbed(vault) }
            } label: {
                Image(systemName: isRobbed ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(isRobbed ? InterimStyle.gold : InterimStyle.secondary)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("\(vault.name) robbed")
            .accessibilityValue(isRobbed ? "Yes" : "No")
            .accessibilityIdentifier("toggle-\(vault.id)")
        }
        .interimCard()
    }
}
