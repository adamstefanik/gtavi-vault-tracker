import SwiftUI
import UIKit
import VaultTrackerCore

struct SettingsView: View {
    let model: SettingsViewModel
    @State private var isConfirmingReset = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Settings").headingStyle(size: 22, tracking: 3, relativeTo: .title2)
                syncCard
                notificationsCard
                locationCard
                dataCard
                aboutCard
            }
            .padding(16)
        }
        .appBackground()
        .confirmationDialog("Reset all progress?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Reset progress", role: .destructive) { model.resetProgress() }
        } message: {
            Text("Robbed vaults, bookmarks, notes and the waypoint will be cleared. The catalog and your settings stay.")
        }
    }

    // MARK: Sync

    private var syncCard: some View {
        card("Intel sync") {
            row("NETWORK", model.networkLabel, color: model.isNetworkProblem ? Theme.amber : Theme.success)
            row("LAST SYNC", model.lastSyncLabel)
            row("CATALOG", model.catalogVersionLabel, color: Theme.cyan)
            PrimaryButton(title: model.isSyncing ? "Syncing…" : "Sync intel now", systemImage: "arrow.triangle.2.circlepath") {
                Task { await model.syncNow() }
            }
            .disabled(model.isSyncing)
            .opacity(model.isSyncing ? 0.5 : 1)
        }
    }

    // MARK: Notifications

    private var notificationsCard: some View {
        card("Notifications") {
            Toggle(isOn: Binding(
                get: { model.notificationsEnabled },
                set: { on in Task { await model.setNotifications(on) } }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Heist window reminders").font(AppFont.display(16, weight: .medium, relativeTo: .body))
                    Text("Shown on vaults with a time window")
                        .font(AppFont.mono(11, relativeTo: .caption)).foregroundStyle(Theme.textSecondary)
                }
            }
            .tint(Theme.primaryPink)
            .foregroundStyle(Theme.textPrimary)
            row("PERMISSION", model.notificationStatus, color: model.notificationsBlocked ? Theme.danger : Theme.textPrimary)
            if let hint = model.notificationHint {
                Text(hint).font(AppFont.mono(11, relativeTo: .caption)).foregroundStyle(Theme.danger)
            }
            if model.notificationsBlocked { systemSettingsButton }
            #if DEBUG
            PrimaryButton(title: "Send test reminder (+10 s)", systemImage: "bell.badge", style: .secondary) {
                Task { await model.sendTestReminder() }
            }
            if let message = model.testMessage {
                Text(message).font(AppFont.mono(11, relativeTo: .caption)).foregroundStyle(Theme.textSecondary)
            }
            #endif
        }
    }

    // MARK: Location

    private var locationCard: some View {
        card("GPS uplink") {
            row("PERMISSION", model.gpsStatus, color: model.locationBlocked ? Theme.danger : Theme.textPrimary)
            Text("Your position is only shown as coordinates in the top bar. It is never drawn on the map.")
                .font(AppFont.mono(11, relativeTo: .caption)).foregroundStyle(Theme.textSecondary)
            if model.locationBlocked { systemSettingsButton }
        }
    }

    private var systemSettingsButton: some View {
        PrimaryButton(title: "Open system settings", systemImage: "gearshape", style: .secondary) {
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        }
    }

    // MARK: Data

    private var dataCard: some View {
        card("Data") {
            Text("Clears robbed vaults, bookmarks, crew notes and the waypoint. Pending reminders are cancelled.")
                .font(AppFont.mono(11, relativeTo: .caption)).foregroundStyle(Theme.textSecondary)
            PrimaryButton(title: "Reset progress", systemImage: "trash", style: .destructive) { isConfirmingReset = true }
        }
    }

    // MARK: About

    private var aboutCard: some View {
        card("About") {
            row("VERSION", AppInfo.versionLabel())
            row("AUTHORS", AppInfo.authors.joined(separator: "\n"))
            Text(AppInfo.disclaimer)
                .font(AppFont.display(13, relativeTo: .footnote))
                .foregroundStyle(Theme.textSecondary)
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
