import SwiftUI

/// Color tokens and metrics from CLAUDE.md §7.1.
enum Theme {
    // Surfaces
    static let overlay = Color(hex: 0x0F131E, opacity: 0.80)
    static let surface = Color(hex: 0x0F131E)
    static let surfaceDim = Color(hex: 0x0A0E19)
    static let card = Color(hex: 0x171B27, opacity: 0.75)
    static let cardActive = Color(hex: 0x202636, opacity: 0.85)

    // Borders
    static let borderCard = Color.white.opacity(0.08)
    static let borderSubtle = Color(hex: 0xFF2E88, opacity: 0.15)

    // Accents
    static let primaryPink = Color(hex: 0xFF2E88)
    static let primaryHover = Color(hex: 0xFF4D9D)
    static let cyan = Color(hex: 0x00F0FF)
    static let amber = Color(hex: 0xF59E0B)
    static let orange = Color(hex: 0xF97316)
    static let teal = Color(hex: 0x2DD4BF)
    static let success = Color(hex: 0x10B981)
    static let danger = Color(hex: 0xEF4444)

    // Text
    static let textPrimary = Color(hex: 0xF8FAFC)
    static let textSecondary = Color(hex: 0x94A3B8)
    static let textMuted = Color(hex: 0x64748B)
    static let textGold = Color(hex: 0xFBBF24)

    // Map
    static let mapOcean = Color(hex: 0x090D16)
    static let mapLand = Color(hex: 0x182232)
    static let mapHighway = Color(hex: 0xE2B170)

    // Semantic: security tiers and vault status (§7.4)
    static let securityHigh = danger
    static let securityMed = orange
    static let securityLow = teal
    static let statusRobbed = textGold
    static let statusReady = cyan

    enum Radius {
        static let large: CGFloat = 16
        static let small: CGFloat = 12
    }

    /// Maps a catalog `tagColor` string to a theme color. Unknown values fall back to cyan.
    static func color(named name: String?) -> Color {
        switch name?.lowercased() {
        case "pink": primaryPink
        case "amber", "yellow": amber
        case "orange": orange
        case "red": danger
        case "green": success
        case "teal": teal
        case "gold": textGold
        default: cyan
        }
    }
}

extension Color {
    /// sRGB color from a 24-bit `0xRRGGBB` value.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
