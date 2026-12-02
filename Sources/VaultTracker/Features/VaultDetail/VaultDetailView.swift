import SwiftUI
import VaultTrackerCore

struct VaultDetailView: View {
    @State private var model: VaultDetailViewModel
    @State private var isConfirmingUnmark = false
    @Environment(\.scenePhase) private var scenePhase

    init(vaultId: String, repository: VaultRepository, reminders: ReminderCenter? = nil) {
        _model = State(initialValue: VaultDetailViewModel(vaultId: vaultId, repository: repository, reminders: reminders))
    }

    var body: some View {
        Group {
            if let vault = model.vault {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        header(vault)
                        payout(vault)
                        HeistTimeline(steps: vault.heistPlan)
                        ReminderSection(model: model)
                        section("GETAWAY STRATEGY") { Text(vault.getawayStrategy) }
                        scratchpad
                        action
                    }
                    .padding(16)
                }
                .scrollDismissesKeyboard(.interactively)
            } else {
                ContentUnavailableView("Target no longer in the catalog", systemImage: "lock.slash")
            }
        }
        .appBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .sensoryFeedback(.impact, trigger: model.isRobbed)
        .onDisappear { model.flushNote() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { model.flushNote() }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if let vault = model.vault {
            ToolbarItem(placement: .principal) {
                VStack {
                    Text("VAULT DETAILS").font(.caption.bold())
                    Text("SECURE TERMINAL // #\(vault.contractNo)")
                        .font(.caption2.monospaced()).foregroundStyle(InterimStyle.secondary)
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { model.toggleBookmark() } label: {
                    Image(systemName: model.isBookmarked ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(model.isBookmarked ? "Remove bookmark" : "Bookmark")
                ShareLink(item: model.briefing)
            }
        }
    }

    private func header(_ vault: Vault) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits {
                HStack { statusBadges(vault) }
                VStack(alignment: .leading) { statusBadges(vault) }
            }
            Text(vault.name.uppercased()).font(.largeTitle.bold()).tracking(1.5)
            Label(vault.location, systemImage: "mappin").foregroundStyle(InterimStyle.secondary)
        }
    }

    @ViewBuilder private func statusBadges(_ vault: Vault) -> some View {
        InterimBadge(text: model.statusLabel, color: model.isRobbed ? InterimStyle.gold : InterimStyle.cyan)
        InterimBadge(text: "PRIORITY: \(vault.priority.rawValue)", color: InterimStyle.pink)
    }

    private func payout(_ vault: Vault) -> some View {
        section("ESTIMATED PAYOUT") {
            Text(vault.payoutLong).font(.title2.monospaced().bold()).foregroundStyle(InterimStyle.gold)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(vault.lootType).foregroundStyle(InterimStyle.secondary)
            HStack(alignment: .top) {
                stat("SECURITY", vault.securityTier.longLabel)
                stat("CCTV", "\(vault.cctvCameras)")
                stat("GUARDS", "\(vault.armoredGuards)")
            }
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(InterimStyle.secondary)
            Text(value).font(.subheadline.monospaced().bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var scratchpad: some View {
        section("CREW INTEL SCRATCHPAD") {
            TextEditor(text: Binding(get: { model.note }, set: { model.editNote($0) }))
                .font(.body.monospaced())
                .scrollContentBackground(.hidden)
                .frame(minHeight: 120)
                .accessibilityLabel("Crew intel notes")
            Text(model.noteStatus.rawValue).font(.caption.monospaced()).foregroundStyle(InterimStyle.cyan)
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
                    .background(model.isRobbed ? InterimStyle.card : InterimStyle.pink, in: .rect(cornerRadius: 12))
                    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(InterimStyle.border) }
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
        .interimCard()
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
