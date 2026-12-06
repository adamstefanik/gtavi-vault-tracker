import CoreText
import SwiftUI
import UIKit

/// Registers the bundled Bungee, Chakra Petch and JetBrains Mono fonts at runtime.
/// Fonts live in the SwiftPM module bundle, so Info.plist `UIAppFonts` cannot be used.
enum FontRegistry {
    static let fileNames = [
        "Bungee-Regular",
        "ChakraPetch-Regular", "ChakraPetch-Medium", "ChakraPetch-SemiBold", "ChakraPetch-Bold",
        "JetBrainsMono-Regular", "JetBrainsMono-Medium", "JetBrainsMono-Bold",
    ]

    private static let registered: Bool = {
        var allRegistered = true
        for name in fileNames {
            let url = Bundle.module.url(forResource: name, withExtension: "ttf")
                ?? Bundle.module.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts")
            guard let url else {
                allRegistered = false
                continue
            }
            var error: Unmanaged<CFError>?
            // An already registered font reports failure; that is fine.
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error), UIFont(name: name, size: 12) == nil {
                allRegistered = false
            }
        }
        return allRegistered
    }()

    /// Idempotent. Returns true when every font is available.
    @discardableResult
    static func registerAll() -> Bool { registered }
}

/// App fonts. Falls back to system fonts when a custom font is unavailable.
enum AppFont {
    enum Family: String {
        case bungee = "Bungee"
        case chakraPetch = "ChakraPetch"
        case jetBrainsMono = "JetBrainsMono"
    }

    static func postScriptName(_ family: Family, weight: Font.Weight) -> String {
        switch family {
        case .bungee:
            return "Bungee-Regular" // single weight
        case .chakraPetch:
            switch weight {
            case .bold, .heavy, .black: return "ChakraPetch-Bold"
            case .semibold: return "ChakraPetch-SemiBold"
            case .medium: return "ChakraPetch-Medium"
            default: return "ChakraPetch-Regular"
            }
        case .jetBrainsMono:
            switch weight {
            case .bold, .heavy, .black: return "JetBrainsMono-Bold"
            case .medium, .semibold: return "JetBrainsMono-Medium"
            default: return "JetBrainsMono-Regular"
            }
        }
    }

    /// Default point size of a system text style, so views can ask for a style instead of a size.
    static func defaultSize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        default: 17
        }
    }

    /// Bungee, the neon-sign display face, for headings and big labels.
    static func display(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        custom(.bungee, size, weight, style, fallbackDesign: .default)
    }

    static func display(_ style: Font.TextStyle) -> Font {
        display(defaultSize(style) * 0.9, relativeTo: style)
    }

    /// Chakra Petch, a squared techno face, for body text and labels.
    static func text(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        custom(.chakraPetch, size, weight, style, fallbackDesign: .default)
    }

    static func text(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        text(defaultSize(style), weight: weight, relativeTo: style)
    }

    /// JetBrains Mono, for tactical data (ids, coordinates, amounts, intel).
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        custom(.jetBrainsMono, size, weight, style, fallbackDesign: .monospaced)
    }

    private static func custom(
        _ family: Family, _ size: CGFloat, _ weight: Font.Weight, _ style: Font.TextStyle, fallbackDesign: Font.Design
    ) -> Font {
        FontRegistry.registerAll()
        let name = postScriptName(family, weight: weight)
        guard UIFont(name: name, size: size) != nil else {
            return .system(size: size, weight: weight, design: fallbackDesign)
        }
        return .custom(name, size: size, relativeTo: style)
    }
}

extension View {
    /// Uppercase Bungee heading with letter spacing.
    func headingStyle(size: CGFloat = 20, tracking: CGFloat = 2, relativeTo style: Font.TextStyle = .title3) -> some View {
        font(AppFont.display(size, relativeTo: style))
            .textCase(.uppercase)
            .tracking(tracking)
            .foregroundStyle(Theme.textPrimary)
    }
}
