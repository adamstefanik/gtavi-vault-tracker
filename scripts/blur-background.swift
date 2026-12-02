// Generates the pre-blurred app background (CLAUDE.md §7.3).
// Usage: swift scripts/blur-background.swift <input.jpg> <output.jpg> [radius]
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write(Data("usage: blur-background.swift <input> <output> [radius]\n".utf8))
    exit(1)
}
let radius = args.count > 3 ? Double(args[3]) ?? 40 : 40

guard let input = CIImage(contentsOf: URL(fileURLWithPath: args[1])) else {
    FileHandle.standardError.write(Data("cannot read \(args[1])\n".utf8))
    exit(1)
}

// Extend edge pixels before blurring so the borders do not fade to transparent.
let blurred = input.clampedToExtent()
    .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
    .cropped(to: input.extent)

let context = CIContext()
guard let cgImage = context.createCGImage(blurred, from: input.extent),
      let destination = CGImageDestinationCreateWithURL(
          URL(fileURLWithPath: args[2]) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
else {
    FileHandle.standardError.write(Data("cannot write \(args[2])\n".utf8))
    exit(1)
}
CGImageDestinationAddImage(destination, cgImage, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
guard CGImageDestinationFinalize(destination) else { exit(1) }
print("wrote \(args[2]) (radius \(radius))")
