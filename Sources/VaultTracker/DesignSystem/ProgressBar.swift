import SwiftUI

enum ProgressMath {
    /// Clamps to 0...1; NaN becomes 0.
    static func clamp(_ value: Double) -> Double {
        value.isNaN ? 0 : min(max(value, 0), 1)
    }
}

/// Thin flat progress bar (no gradients or glows).
struct ProgressBar: View {
    let progress: Double
    var color: Color = Theme.primaryPink
    var height: CGFloat = 6
    var accessibilityLabel = "Progress"

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.borderCard)
                Capsule().fill(color).frame(width: proxy.size.width * ProgressMath.clamp(progress))
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.3), value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue("\(Int((ProgressMath.clamp(progress) * 100).rounded())) percent")
    }
}
