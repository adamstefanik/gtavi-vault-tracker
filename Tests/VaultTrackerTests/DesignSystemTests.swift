import SwiftUI
import UIKit
import XCTest
@testable import VaultTracker

final class DesignSystemTests: XCTestCase {
    private func rgba(_ color: Color) -> (r: Int, g: Int, b: Int, a: Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()), Double(a))
    }

    func testHexColorComponents() {
        let pink = rgba(Theme.primaryPink)
        XCTAssertEqual([pink.r, pink.g, pink.b], [255, 46, 136])
        XCTAssertEqual(pink.a, 1, accuracy: 0.001)

        let cyan = rgba(Theme.cyan)
        XCTAssertEqual([cyan.r, cyan.g, cyan.b], [0, 240, 255])
    }

    func testTranslucentTokensKeepOpacity() {
        XCTAssertEqual(rgba(Theme.overlay).a, 0.55, accuracy: 0.01)
        XCTAssertEqual(rgba(Theme.card).a, 0.50, accuracy: 0.01)
        XCTAssertEqual(rgba(Theme.cardActive).a, 0.65, accuracy: 0.01)
    }

    func testFontPostScriptNames() {
        XCTAssertEqual(AppFont.postScriptName(.bungee, weight: .bold), "Bungee-Regular")
        XCTAssertEqual(AppFont.postScriptName(.chakraPetch, weight: .bold), "ChakraPetch-Bold")
        XCTAssertEqual(AppFont.postScriptName(.chakraPetch, weight: .semibold), "ChakraPetch-SemiBold")
        XCTAssertEqual(AppFont.postScriptName(.jetBrainsMono, weight: .regular), "JetBrainsMono-Regular")
    }

    func testBundledFontsAreRegistered() {
        XCTAssertTrue(FontRegistry.registerAll())
        for name in FontRegistry.fileNames {
            XCTAssertNotNil(UIFont(name: name, size: 12), "\(name) is not available")
        }
    }
}

extension DesignSystemTests {
    func testBlurredBackgroundAssetIsBundled() {
        XCTAssertNotNil(UIImage(named: AppBackground.assetName, in: .module, with: nil))
    }
}
