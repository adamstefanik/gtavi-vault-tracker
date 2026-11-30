import SwiftUI
import VaultTrackerCore

/// Placeholder root screen. The tab shell replaces it in issue #5.
struct RootView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text(AppInfo.name)
                .font(.title)
                .bold()
            Text(AppInfo.disclaimer)
                .font(.footnote)
                .multilineTextAlignment(.center)
        }
        .padding()
        .preferredColorScheme(.dark)
    }
}
