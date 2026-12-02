import SwiftUI

/// Filter pill such as "ALL (8)". The selected pill is pink.
struct Pill: View {
    let title: String
    var count: Int?
    var isSelected = false
    var action: () -> Void = {}

    static func label(title: String, count: Int?) -> String {
        guard let count else { return title }
        return "\(title) (\(count))"
    }

    var body: some View {
        Button(action: action) {
            Text(Self.label(title: title, count: count))
                .font(AppFont.mono(12, weight: .bold, relativeTo: .caption))
                .tracking(1)
                .foregroundStyle(isSelected ? Theme.primaryPink : Theme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Theme.primaryPink.opacity(0.15) : Theme.card, in: .capsule)
                .overlay { Capsule().strokeBorder(isSelected ? Theme.primaryPink : Theme.borderCard, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
