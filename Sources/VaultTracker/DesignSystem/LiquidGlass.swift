import SwiftUI

// Liquid Glass for floating elements (tab bar, map controls, header buttons, intel drawer).
// iOS 26 gets the real glass effect; older systems keep the flat translucent look.
// This file is the only place that checks the OS version.

extension View {
    /// Glass for a small floating element such as a round button, a capsule or a control.
    /// `tint` colors the glass on iOS 26 and the outline on older systems.
    @ViewBuilder
    func floatingGlass<S: InsettableShape>(in shape: S, tint: Color? = nil, interactive: Bool = true) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
                .background(Theme.card, in: shape)
                .overlay { shape.strokeBorder(tint ?? Theme.borderCard) }
        }
    }

    /// Glass for a larger floating panel such as the intel drawer. Older systems use `glassCard`.
    @ViewBuilder
    func glassPanel(radius: CGFloat = 20, active: Bool = false, padding: CGFloat = 16) -> some View {
        if #available(iOS 26, *) {
            self.padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular.tint(active ? Theme.primaryPink.opacity(0.12) : nil), in: .rect(cornerRadius: radius))
        } else {
            glassCard(active: active, radius: radius, padding: padding)
        }
    }
}

/// Lets glass shapes inside it blend and morph together on iOS 26; a plain pass-through before that.
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat?
    @ViewBuilder var content: Content

    var body: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}
