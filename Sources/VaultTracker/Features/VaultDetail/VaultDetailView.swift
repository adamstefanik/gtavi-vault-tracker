import SwiftUI
import VaultTrackerCore

struct VaultDetailView: View {
    @State private var model: VaultDetailViewModel
    @State private var isConfirmingUnmark = false
    @State private var noteDraft = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    private let onShowOnMap: (String) -> Void

    init(vaultId: String, repository: VaultRepository, reminders: ReminderCenter? = nil,
         onShowOnMap: @escaping (String) -> Void = { _ in }) {
        self.onShowOnMap = onShowOnMap
        _model = State(initialValue: VaultDetailViewModel(vaultId: vaultId, repository: repository, reminders: reminders))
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
                        HeistTimeline(steps: vault.heistPlan)
                        reminder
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
                .background(InterimStyle.card, in: .circle)
                .overlay { Circle().strokeBorder(InterimStyle.border) }
        }
        .accessibilityLabel("All Vaults")
    }

    private func header(_ vault: Vault) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // The name sits on the same line as the back arrow.
            HStack(spacing: 12) {
                backButton
                Text(vault.name.uppercased())
                    .font(.title2.bold()).tracking(1)
                    .lineLimit(2).minimumScaleFactor(0.5)
                Spacer(minLength: 0)
                ShareLink(item: model.briefing) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(InterimStyle.card, in: .circle)
                        .overlay { Circle().strokeBorder(InterimStyle.border) }
                }
                .accessibilityLabel("Share briefing")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(vault.region).font(.headline).foregroundStyle(.white)
                Text(vault.location).foregroundStyle(InterimStyle.secondary)
            }
        }
    }

    private func payout(_ vault: Vault) -> some View {
        section("ESTIMATED PAYOUT") {
            Text(vault.payoutLong).font(.title2.monospaced().bold()).foregroundStyle(.white)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(vault.lootType).foregroundStyle(InterimStyle.secondary)
        }
    }

    @ViewBuilder private var reminder: some View {
        if model.showsReminder {
            section("HEIST WINDOW REMINDER") {
                Toggle(isOn: Binding(
                    get: { model.isReminderOn },
                    set: { on in Task { await model.setReminder(on) } }
                )) {
                    Text("Remind me before the window").font(.subheadline)
                }
                .tint(InterimStyle.pink)
                .disabled(!model.isReminderAvailable)
                Text(model.reminderCaption).font(.caption).foregroundStyle(InterimStyle.secondary)
            }
        }
    }

    private var notes: some View {
        section("CREW INTEL SCRATCHPAD") {
            TextEditor(text: $noteDraft)
                .font(.subheadline.monospaced())
                .scrollContentBackground(.hidden)
                .frame(minHeight: 120)
                .onChange(of: noteDraft) { model.editNote(noteDraft) }
                .accessibilityLabel("Crew intel notes")
            Text(model.noteStatus.rawValue)
                .font(.caption2.monospaced())
                .foregroundStyle(InterimStyle.secondary)
        }
    }

    private var action: some View {
        VStack(spacing: 8) {
            Button {
                if model.isRobbed { isConfirmingUnmark = true } else { model.toggleRobbed() }
            } label: {
                Text(model.actionLabel).font(.headline).tracking(1.5)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundStyle(.white)
                    .background(InterimStyle.card, in: .rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .confirmationDialog("Unmark this vault?", isPresented: $isConfirmingUnmark, titleVisibility: .visible) {
                Button("Unmark", role: .destructive) { model.toggleRobbed() }
            }
            Text(model.actionCaption).font(.caption).foregroundStyle(InterimStyle.secondary)
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.caption.bold()).tracking(1.5).foregroundStyle(InterimStyle.secondary)
            content()
        }
        .interimCard(border: .clear)
    }
}

private struct HeistTimeline: View {
    let steps: [HeistStep]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HEIST EXECUTION PLAN").font(.caption.bold()).tracking(1.5).foregroundStyle(InterimStyle.secondary)
            if steps.isEmpty {
                Text("NO PLAN SCOPED // INTEL PENDING").font(.subheadline.monospaced()).foregroundStyle(InterimStyle.amber)
            }
            ForEach(steps) { step in
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 4) {
                        Text("\(step.step)").font(.caption.monospaced().bold())
                            .frame(width: 26, height: 26)
                            .overlay { Circle().strokeBorder(InterimStyle.pink) }
                        if step.id != steps.last?.id {
                            Rectangle().fill(InterimStyle.pink.opacity(0.4)).frame(width: 1).frame(maxHeight: .infinity)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(step.title).font(.headline)
                        if let window = step.window { InterimBadge(text: window, color: InterimStyle.amber) }
                        if let estimate = step.timeEst { InterimBadge(text: estimate, color: InterimStyle.amber) }
                        if let tag = step.tag { InterimBadge(text: tag, color: color(step.tagColor)) }
                        Text(step.description).font(.subheadline).foregroundStyle(InterimStyle.secondary)
                    }
                    .padding(.bottom, 8)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
        }
        .interimCard()
    }

    private func color(_ name: String?) -> Color {
        switch name {
        case "red": InterimStyle.red
        case "cyan": InterimStyle.cyan
        default: InterimStyle.amber
        }
    }
}
