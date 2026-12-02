import SwiftUI

/// Small outlined tag in monospace, e.g. "HIGH SEC", "READY FOR BREACH", "#VL-094".
struct Badge: View {
    let text: String
    var color: Color = Theme.cyan

    var body: some View {
        Text(text)
            .font(AppFont.mono(11, weight: .bold, relativeTo: .caption2))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(color.opacity(0.5), lineWidth: 1) }
    }
}
