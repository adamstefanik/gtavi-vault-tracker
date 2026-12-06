import SwiftUI
import VaultTrackerCore

struct SettingsView: View {
    let model: SettingsViewModel
    @State private var isConfirmingReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Settings").headingStyle(size: 22, tracking: 3, relativeTo: .title2)
                syncCard
                dataCard
                aboutCard
            }
            .padding(16)
        }
        .appBackground()
        .confirmationDialog("Reset all progress?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Reset progress", role: .destructive) { model.resetProgress() }
        } message: {
            Text("Robbed vaults, bookmarks and notes will be cleared. The catalog and your settings stay.")
        }
    }

    // MARK: Sync

    private var syncCard: some View {
        card("Intel sync") {
            row("NETWORK", model.networkLabel, color: model.isNetworkProblem ? Theme.amber : Theme.success)
            row("LAST SYNC", model.lastSyncLabel)
            row("CATALOG", model.catalogVersionLabel, color: Theme.cyan)
            PrimaryButton(title: model.isSyncing ? "Syncing…" : "Sync intel now", systemImage: "arrow.triangle.2.circlepath", style: .neutral) {
                Task { await model.syncNow() }
            }
            .disabled(model.isSyncing)
            .opacity(model.isSyncing ? 0.5 : 1)
        }
    }

    // MARK: Data

    private var dataCard: some View {
        card("Data") {
            PrimaryButton(title: "Reset progress", systemImage: "trash", style: .destructive) { isConfirmingReset = true }
        }
    }

    // MARK: About

    private var aboutCard: some View {
        card("About") {
            row("VERSION", AppInfo.versionLabel())
            row("AUTHORS", AppInfo.authors.joined(separator: "\n"))
            Text(AppInfo.disclaimer)
                .font(AppFont.display(11, relativeTo: .caption))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    // MARK: Building blocks

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).headingStyle(size: 13, tracking: 2, relativeTo: .subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityAddTraits(.isHeader)
                content()
            }
        }
    }

    private func rowLabel(_ text: String) -> some View {
        Text(text).font(AppFont.mono(11, weight: .bold, relativeTo: .caption)).tracking(1).foregroundStyle(Theme.textMuted)
    }

    private func rowValue(_ text: String, color: Color) -> some View {
        Text(text).font(AppFont.mono(12, weight: .bold, relativeTo: .caption)).foregroundStyle(color)
    }

    private func row(_ label: String, _ value: String, color: Color = Theme.textPrimary) -> some View {
        // Label and value side by side, stacked when the text is too large for one line.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                rowLabel(label)
                Spacer(minLength: 12)
                rowValue(value, color: color).multilineTextAlignment(.trailing)
            }
            VStack(alignment: .leading, spacing: 2) {
                rowLabel(label)
                rowValue(value, color: color)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
