import SwiftUI

/// Panel: dark translucent fill so the app background shows through, 1 px border, no shadows.
struct GlassCardModifier: ViewModifier {
    var active = false
    var radius: CGFloat = Theme.Radius.large
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape.fill(active ? Theme.cardActive : Theme.card)
            }
            .overlay { shape.strokeBorder(active ? Theme.borderSubtle : Theme.borderCard, lineWidth: 1) }
    }
}

extension View {
    func glassCard(active: Bool = false, radius: CGFloat = Theme.Radius.large, padding: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(active: active, radius: radius, padding: padding))
    }
}

struct GlassCard<Content: View>: View {
    var active = false
    var radius: CGFloat = Theme.Radius.large
    @ViewBuilder var content: Content

    var body: some View {
        content.glassCard(active: active, radius: radius)
    }
}
