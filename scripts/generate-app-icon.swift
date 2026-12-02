// Generates the 1024x1024 app icon: a neon pink shield with a vault dial on a dark navy background.
// Usage: swift scripts/generate-app-icon.swift <output.png>
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024.0
let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write(Data("usage: generate-app-icon.swift <output.png>\n".utf8))
    exit(1)
}

func color(_ hex: UInt32, _ alpha: Double = 1) -> CGColor {
    CGColor(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255, alpha: alpha)
}

let space = CGColorSpaceCreateDeviceRGB()
// No alpha channel: the App Store rejects icons with transparency.
guard let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                          space: space, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) else { exit(1) }
// Work with the origin at the top left.
ctx.translateBy(x: 0, y: size)
ctx.scaleBy(x: 1, y: -1)

func gradient(_ colors: [CGColor], _ locations: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations)!
}

// Background: navy, with a pink haze behind the shield and a faint synthwave grid below it.
ctx.drawLinearGradient(gradient([color(0x151A2B), color(0x0A0E19)], [0, 1]),
                       start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size), options: [])
ctx.drawRadialGradient(gradient([color(0xFF2E88, 0.30), color(0xFF2E88, 0)], [0, 1]),
                       startCenter: CGPoint(x: 512, y: 500), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 500), endRadius: 560, options: [])
ctx.setStrokeColor(color(0x00F0FF, 0.10))
ctx.setLineWidth(3)
for row in 0..<6 {
    let y = 830 + Double(row * row) * 8
    ctx.move(to: CGPoint(x: 0, y: y)); ctx.addLine(to: CGPoint(x: size, y: y))
}
for column in -6...6 {
    ctx.move(to: CGPoint(x: 512 + Double(column) * 40, y: 830))
    ctx.addLine(to: CGPoint(x: 512 + Double(column) * 150, y: size))
}
ctx.strokePath()

// Shield, scaled around the center so the inner outline can reuse the same shape.
func shield(scale: Double) -> CGPath {
    let cx = 512.0, cy = 520.0
    func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: cx + (x - 512) * scale, y: cy + (y - 520) * scale) }
    let path = CGMutablePath()
    path.move(to: p(512, 190))
    path.addCurve(to: p(790, 270), control1: p(600, 250), control2: p(690, 270))
    path.addLine(to: p(790, 520))
    path.addCurve(to: p(512, 860), control1: p(790, 700), control2: p(670, 790))
    path.addCurve(to: p(234, 520), control1: p(354, 790), control2: p(234, 700))
    path.addLine(to: p(234, 270))
    path.addCurve(to: p(512, 190), control1: p(334, 270), control2: p(424, 250))
    path.closeSubpath()
    return path
}

// Neon glow: the filled shield casts a pink halo.
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 70, color: color(0xFF2E88, 0.9))
ctx.addPath(shield(scale: 1))
ctx.setFillColor(color(0xFF2E88))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(shield(scale: 1))
ctx.clip()
ctx.drawLinearGradient(gradient([color(0xFF4D9D), color(0xFF2E88)], [0, 1]),
                       start: CGPoint(x: 512, y: 190), end: CGPoint(x: 512, y: 860), options: [])
ctx.restoreGState()

// Dark face of the shield, leaving a pink rim, plus a thin cyan line.
ctx.addPath(shield(scale: 0.86))
ctx.setFillColor(color(0x0F131E))
ctx.fillPath()
ctx.addPath(shield(scale: 0.80))
ctx.setStrokeColor(color(0x00F0FF, 0.85))
ctx.setLineWidth(8)
ctx.strokePath()

// Vault dial.
let center = CGPoint(x: 512, y: 505)
ctx.setLineCap(.round)
ctx.setStrokeColor(color(0x00F0FF))
ctx.setLineWidth(16)
ctx.strokeEllipse(in: CGRect(x: center.x - 150, y: center.y - 150, width: 300, height: 300))
for tick in 0..<12 {
    let angle = Double(tick) * .pi / 6
    let inner = tick % 3 == 0 ? 168.0 : 176.0, outer = 196.0
    ctx.setLineWidth(tick % 3 == 0 ? 14 : 8)
    ctx.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
    ctx.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
    ctx.strokePath()
}
ctx.setStrokeColor(color(0xFF2E88))
ctx.setLineWidth(16)
ctx.strokeEllipse(in: CGRect(x: center.x - 78, y: center.y - 78, width: 156, height: 156))
for spoke in 0..<3 {
    let angle = Double(spoke) * 2 * .pi / 3 - .pi / 2
    ctx.move(to: center)
    ctx.addLine(to: CGPoint(x: center.x + cos(angle) * 78, y: center.y + sin(angle) * 78))
    ctx.strokePath()
}
ctx.setFillColor(color(0xFF2E88))
ctx.fillEllipse(in: CGRect(x: center.x - 20, y: center.y - 20, width: 40, height: 40))

guard let image = ctx.makeImage(),
      let destination = CGImageDestinationCreateWithURL(
          URL(fileURLWithPath: args[1]) as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { exit(1) }
print("wrote \(args[1])")
