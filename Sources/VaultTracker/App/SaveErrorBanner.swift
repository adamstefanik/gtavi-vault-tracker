import SwiftUI
import VaultTrackerCore

/// Unobtrusive banner above the tab bar when progress could not be written to disk. Tap to dismiss;
/// it also goes away on its own after a few seconds.
struct SaveErrorBanner: View {
    let message: String
    var onDismiss: () -> Void

    var body: some View {
        Button(action: onDismiss) {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(AppFont.mono(11, weight: .bold, relativeTo: .caption))
                .tracking(1)
                .foregroundStyle(Theme.danger)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(Theme.surfaceDim.opacity(0.9))
                .overlay(alignment: .top) { Rectangle().fill(Theme.danger.opacity(0.5)).frame(height: 1) }
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityHint("Dismiss")
        .task(id: message) {
            AccessibilityNotification.Announcement(message).post()
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { onDismiss() }
        }
    }
}
