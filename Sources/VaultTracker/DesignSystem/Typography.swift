import CoreText
import SwiftUI
import UIKit

/// Registers the bundled Space Grotesk and JetBrains Mono fonts at runtime.
/// Fonts live in the SwiftPM module bundle, so Info.plist `UIAppFonts` cannot be used.
enum FontRegistry {
    static let fileNames = [
        "SpaceGrotesk-Regular", "SpaceGrotesk-Medium", "SpaceGrotesk-Bold",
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

/// Fonts from CLAUDE.md §7.2. Falls back to system fonts when a custom font is unavailable.
enum AppFont {
    enum Family: String {
        case spaceGrotesk = "SpaceGrotesk"
        case jetBrainsMono = "JetBrainsMono"
    }

    static func postScriptName(_ family: Family, weight: Font.Weight) -> String {
        let suffix: String
        switch weight {
        case .bold, .heavy, .black: suffix = "Bold"
        case .medium, .semibold: suffix = "Medium"
        default: suffix = "Regular"
        }
        return "\(family.rawValue)-\(suffix)"
    }

    /// Space Grotesk, for headings and body text.
    static func display(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        custom(.spaceGrotesk, size, weight, style, fallbackDesign: .default)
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
    /// Uppercase Space Grotesk heading with wide letter spacing (§7.2).
    func headingStyle(size: CGFloat = 20, tracking: CGFloat = 2, relativeTo style: Font.TextStyle = .title3) -> some View {
        font(AppFont.display(size, weight: .bold, relativeTo: style))
            .textCase(.uppercase)
            .tracking(tracking)
            .foregroundStyle(Theme.textPrimary)
    }
}
