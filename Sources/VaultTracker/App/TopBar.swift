import SwiftUI
import VaultTrackerCore

/// Brand header: logo, app name and game title.
struct TopBar: View {
    var body: some View {
        HStack(spacing: 20) {
            Image("LogoVI", bundle: .module)
                .resizable()
                .scaledToFit()
                .frame(height: 40)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(AppInfo.name).headingStyle(size: 17, tracking: 2, relativeTo: .headline)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text("GRAND THEFT AUTO VI")
                    .font(AppFont.mono(10, relativeTo: .caption2))
                    .tracking(1)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
