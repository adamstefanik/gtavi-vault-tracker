import SwiftUI

/// Full-width call to action, e.g. "MARK AS ROBBED".
struct PrimaryButton: View {
    enum Style {
        case primary, secondary, neutral, destructive
    }

    let title: String
    var systemImage: String?
    var style: Style = .primary
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage).accessibilityHidden(true)
                }
                Text(title)
            }
        }
        .buttonStyle(PrimaryButtonStyle(style: style))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    let style: PrimaryButton.Style

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.small)
        let label = configuration.label
            .font(AppFont.display(15, weight: .bold, relativeTo: .headline))
            .textCase(.uppercase)
            .tracking(1.5)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        if #available(iOS 26, *) {
            label.glassEffect(.regular.tint(glassTint).interactive(), in: shape)
        } else {
            label
                .background(fill(pressed: configuration.isPressed), in: shape)
                .overlay { shape.strokeBorder(border, lineWidth: 1) }
                .opacity(configuration.isPressed ? 0.9 : 1)
        }
    }

    /// Tint of the glass on iOS 26.
    private var glassTint: Color? {
        switch style {
        case .primary: Theme.primaryPink.opacity(0.85)
        case .secondary: Theme.cyan.opacity(0.3)
        case .neutral: nil
        case .destructive: Theme.danger.opacity(0.3)
        }
    }

    private var foreground: Color {
        switch style {
        case .primary: Theme.textPrimary
        case .secondary: Theme.cyan
        case .neutral: Theme.textPrimary
        case .destructive: Theme.danger
        }
    }

    private var border: Color {
        switch style {
        case .primary: Theme.primaryPink
        case .secondary: Theme.cyan.opacity(0.5)
        case .neutral: Theme.textPrimary.opacity(0.5)
        case .destructive: Theme.danger.opacity(0.6)
        }
    }

    private func fill(pressed: Bool) -> Color {
        switch style {
        case .primary: pressed ? Theme.primaryHover : Theme.primaryPink
        case .secondary, .neutral, .destructive: Theme.card
        }
    }
}
