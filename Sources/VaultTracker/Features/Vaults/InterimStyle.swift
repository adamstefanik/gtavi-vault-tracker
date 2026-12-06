import SwiftUI

/// Interim subset of the palette. To be replaced with `Theme` and `GlassCard`.
enum InterimStyle {
    static let surface = Color(red: 15 / 255, green: 19 / 255, blue: 30 / 255)
    static let card = Color(red: 5 / 255, green: 7 / 255, blue: 13 / 255).opacity(0.50)
    static let border = Color.white.opacity(0.08)
    static let pink = Color(red: 1, green: 46 / 255, blue: 136 / 255)
    static let cyan = Color(red: 0, green: 240 / 255, blue: 1)
    static let amber = Color(red: 245 / 255, green: 158 / 255, blue: 11 / 255)
    static let gold = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)
    static let teal = Color(red: 45 / 255, green: 212 / 255, blue: 191 / 255)
    static let red = Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255)
    static let secondary = Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
}

extension View {
    func interimCard(border: Color = InterimStyle.border) -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(InterimStyle.card, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(border) }
    }
}

struct InterimBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(AppFont.mono(11, weight: .bold, relativeTo: .caption2))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(color.opacity(0.5)) }
    }
}
