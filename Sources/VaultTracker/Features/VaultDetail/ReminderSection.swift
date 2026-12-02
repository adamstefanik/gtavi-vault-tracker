import SwiftUI
import VaultTrackerCore

/// "Remind me before the cash truck window" switch; only shown for vaults whose heist plan has a window.
struct ReminderSection: View {
    let model: VaultDetailViewModel

    var body: some View {
        if model.showsReminder {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Heist reminder").headingStyle(size: 13, tracking: 2, relativeTo: .subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityAddTraits(.isHeader)
                    Toggle(isOn: Binding(
                        get: { model.isReminderOn },
                        set: { on in Task { await model.setReminder(on) } }
                    )) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Remind me before the cash truck window")
                                .font(AppFont.display(16, weight: .medium, relativeTo: .body))
                            if let window = model.reminderWindow {
                                Badge(text: "WINDOW \(window)", color: Theme.amber)
                            }
                        }
                    }
                    .tint(Theme.primaryPink)
                    .foregroundStyle(Theme.textPrimary)
                    .disabled(!model.isReminderAvailable)
                    Text(model.reminderCaption)
                        .font(AppFont.mono(11, relativeTo: .caption))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}
