import SwiftUI

/// Rounded progress bar with a stitched track, like thread on paper.
struct StitchedProgressBar: View {
    var value: Double
    var tint: Color = Theme.Colors.accent
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.Colors.surfaceMuted)
                Capsule()
                    .strokeBorder(Theme.Colors.ink.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                Capsule()
                    .fill(tint)
                    .frame(width: max(height, geo.size.width * min(max(value, 0), 1)))
                    .opacity(value > 0 ? 1 : 0)
            }
        }
        .frame(height: height)
        .animation(Theme.Motion.gentle, value: value)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}

struct ProgressRing: View {
    var value: Double
    var lineWidth: CGFloat = 6
    var tint: Color = Theme.Colors.accent

    var body: some View {
        ZStack {
            Circle().stroke(Theme.Colors.surfaceMuted, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(value, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .animation(Theme.Motion.gentle, value: value)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}
