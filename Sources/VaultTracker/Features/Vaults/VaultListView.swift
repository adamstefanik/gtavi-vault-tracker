import SwiftUI
import VaultTrackerCore

struct VaultListView: View {
    @State var model: VaultListViewModel

    var body: some View {
        content
            .background(InterimStyle.surface)
            .sensoryFeedback(.impact, trigger: model.cleared)
            .sensoryFeedback(.success, trigger: model.trophyUnlockCount)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            ContentUnavailableView("No vaults in the catalog", systemImage: "tray")
        case .error(let message):
            ContentUnavailableView("Intel unavailable", systemImage: "exclamationmark.triangle", description: Text(message))
        case .loaded:
            ScrollView {
                LazyVStack(spacing: 12) {
                    if let banner = model.syncBanner {
                        Label(banner, systemImage: "wifi.slash")
                            .font(.caption.monospaced().bold())
                            .foregroundStyle(InterimStyle.amber)
                    }
                    DossierHeader(model: model)
                    TrophyCard(model: model)
                    filterPills
                    vaultCards
                }
                .padding(16)
            }
            // Unstructured task: SwiftUI may cancel the refresh action when the list re-renders mid-request.
            .refreshable { await Task { await model.sync() }.value }
        }
    }

    private var filterPills: some View {
        ScrollView(.horizontal) {
            HStack {
                ForEach(VaultFilter.allCases) { filter in
                    let isSelected = model.filter == filter
                    Button(model.label(for: filter)) { model.filter = filter }
                        .font(.caption.monospaced().bold())
                        .foregroundStyle(isSelected ? .white : InterimStyle.secondary)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(isSelected ? InterimStyle.pink : InterimStyle.card, in: .capsule)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder private var vaultCards: some View {
        let vaults = model.visibleVaults
        if vaults.isEmpty {
            ContentUnavailableView("No vaults match this filter", systemImage: "line.3.horizontal.decrease.circle")
        }
        ForEach(vaults) { vault in
            VaultCard(vault: vault, model: model)
        }
    }
}

private struct DossierHeader: View {
    let model: VaultListViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL CLEAN CASH TAKEN").font(.caption).tracking(1.5).foregroundStyle(InterimStyle.secondary)
                    Text(model.cleanCashLabel)
                        .font(.title.monospaced().bold())
                        .foregroundStyle(InterimStyle.gold)
                        .contentTransition(.numericText())
                }
                Spacer()
                ZStack {
                    Circle().stroke(InterimStyle.border, lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: model.completionProgress)
                        .stroke(InterimStyle.pink, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(model.cleared)/\(model.total)").font(.headline.monospaced())
                }
                .frame(width: 72, height: 72)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(model.clearedLabel)
            }
            Text(model.clearedLabel).font(.caption.monospaced().bold()).foregroundStyle(InterimStyle.cyan)
            progress("Trophy lock", model.trophyProgress, model.trophyLabel, InterimStyle.amber)
            progress("100% completion", model.completionProgress, model.completionLabel, InterimStyle.cyan)
        }
        .interimCard()
        .animation(.easeOut, value: model.cleared)
    }

    private func progress(_ title: String, _ value: Double, _ label: String, _ color: Color) -> some View {
        ProgressView(value: value) {
            HStack {
                Text(title)
                Spacer()
                Text(label).monospaced()
            }
            .font(.caption)
            .foregroundStyle(InterimStyle.secondary)
        }
        .tint(color)
    }
}

private struct TrophyCard: View {
    let model: VaultListViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("MASTER SAFECRACKER", systemImage: model.isTrophyUnlocked ? "trophy.fill" : "trophy")
                    .font(.headline)
                    .symbolEffect(.bounce, value: model.trophyUnlockCount)
                Spacer()
                InterimBadge(text: "TIER 2", color: InterimStyle.amber)
            }
            Text("Rob \(VaultListViewModel.trophyGoal) vaults across Leonida.")
                .font(.subheadline).foregroundStyle(InterimStyle.secondary)
            ProgressView(value: model.trophyProgress).tint(InterimStyle.amber)
            HStack {
                Text(model.trophyCaption)
                Spacer()
                Text("REWARD: +2,500 XP").foregroundStyle(InterimStyle.gold)
            }
            .font(.caption.monospaced())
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
                    HStack {
                        InterimBadge(text: vault.securityTier.rawValue, color: tierColor)
                        InterimBadge(text: model.status(of: vault), color: isRobbed ? InterimStyle.gold : InterimStyle.cyan)
                        if model.isBookmarked(vault) {
                            Image(systemName: "bookmark.fill")
                                .font(.caption)
                                .foregroundStyle(InterimStyle.pink)
                                .accessibilityLabel("Bookmarked")
                        }
                    }
                    Text(vault.name).font(.headline).foregroundStyle(.white)
                    Text(vault.location).font(.subheadline).foregroundStyle(InterimStyle.secondary)
                    Text(vault.payoutShort).font(.subheadline.monospaced().bold()).foregroundStyle(InterimStyle.gold)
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

    private var tierColor: Color {
        switch vault.securityTier {
        case .low: InterimStyle.teal
        case .med: InterimStyle.amber
        case .high: InterimStyle.red
        }
    }
}
