import SwiftUI

/// Circular progress with an optional centered label, e.g. "3 / 8".
struct ProgressRing<Center: View>: View {
    let progress: Double
    var color: Color = Theme.primaryPink
    var lineWidth: CGFloat = 8
    var accessibilityLabel = "Progress"
    @ViewBuilder var center: Center

    var body: some View {
        ZStack {
            Circle().stroke(Theme.borderCard, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: ProgressMath.clamp(progress))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            center
        }
        .animation(.easeOut(duration: 0.3), value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue("\(Int((ProgressMath.clamp(progress) * 100).rounded())) percent")
    }
}

extension ProgressRing where Center == EmptyView {
    init(progress: Double, color: Color = Theme.primaryPink, lineWidth: CGFloat = 8, accessibilityLabel: String = "Progress") {
        self.init(progress: progress, color: color, lineWidth: lineWidth, accessibilityLabel: accessibilityLabel) { EmptyView() }
    }
}
