import SwiftUI
import VaultTrackerCore

struct VaultDetailView: View {
    @State private var model: VaultDetailViewModel
    @State private var noteDraft = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    private let onShowOnMap: (String) -> Void

    init(vaultId: String, repository: VaultRepository,
         onShowOnMap: @escaping (String) -> Void = { _ in }) {
        self.onShowOnMap = onShowOnMap
        _model = State(initialValue: VaultDetailViewModel(vaultId: vaultId, repository: repository))
    }

    var body: some View {
        Group {
            if let vault = model.vault {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        header(vault)
                            .scrollTransition(.interactive) { content, phase in
                                content.opacity(1 + min(0, phase.value))
                            }
                        VaultLocationCard(vault: vault) { onShowOnMap(vault.id) }
                        payout(vault)
                        HeistBriefingView(model: model, vault: vault)
                        notes
                        action
                    }
                    .padding(16)
                }
            } else {
                ContentUnavailableView("Target no longer in the catalog", systemImage: "lock.slash")
            }
        }
        .appBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .sensoryFeedback(.impact, trigger: model.isRobbed)
        .onAppear { noteDraft = model.note }
        .onDisappear { model.flushNote() }
        .onChange(of: scenePhase) { if scenePhase != .active { model.flushNote() } }
    }

    private var backButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .floatingGlass(in: .circle)
        }
        .accessibilityLabel("All Vaults")
    }

    private func header(_ vault: Vault) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // The name sits on the same line as the back arrow.
            GlassGroup(spacing: 12) { HStack(spacing: 12) {
                backButton
                Text(vault.name.uppercased())
                    .font(AppFont.display(.title2)).tracking(1)
                    .lineLimit(2).minimumScaleFactor(0.5)
                Spacer(minLength: 0)
            } }
            Text(vault.region).font(AppFont.text(.headline, weight: .semibold)).foregroundStyle(.white)
        }
    }

    private func payout(_ vault: Vault) -> some View {
        section("ESTIMATED PAYOUT") {
            Text(vault.payoutLong).font(AppFont.mono(22, weight: .bold, relativeTo: .title2)).foregroundStyle(.white)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(vault.lootType).foregroundStyle(InterimStyle.secondary)
        }
    }

    private var notes: some View {
        section("NOTES") {
            TextEditor(text: $noteDraft)
                .font(AppFont.mono(15, relativeTo: .subheadline))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 120)
                .onChange(of: noteDraft) { model.editNote(noteDraft) }
                .accessibilityLabel("Crew intel notes")
        }
    }

    private var action: some View {
        VStack(spacing: 8) {
            Button {
                model.toggleRobbed()
            } label: {
                Text(model.actionLabel).font(AppFont.display(.headline)).tracking(1.5)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundStyle(.white)
                    .floatingGlass(in: .rect(cornerRadius: 16), tint: model.isRobbed ? nil : Theme.primaryPink.opacity(0.7))
            }
            .buttonStyle(.plain)
            Text(model.actionCaption).font(AppFont.text(.caption)).foregroundStyle(InterimStyle.secondary)
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(AppFont.text(.caption, weight: .bold)).tracking(1.5).foregroundStyle(InterimStyle.secondary)
            content()
        }
        .interimCard(border: .clear)
    }
}
