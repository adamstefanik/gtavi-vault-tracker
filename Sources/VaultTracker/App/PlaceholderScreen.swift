import SwiftUI

/// Stand-in for tabs whose screens arrive in later issues (Map #9, Settings #14).
struct PlaceholderScreen: View {
    let title: String
    let systemImage: String

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
                .font(AppFont.mono(15, weight: .bold))
                .tracking(1.5)
        } description: {
            Text("INTEL PENDING")
                .font(AppFont.mono(12))
                .foregroundStyle(Theme.textMuted)
        }
        .appBackground()
    }
}
