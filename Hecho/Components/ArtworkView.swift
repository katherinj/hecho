import SwiftUI

/// Illustrated, risograph-style landscape used whenever a photo isn't available.
/// Deterministic for a given seed, tinted by category — so empty states still feel designed.
struct ArtworkView: View {
    var category: ExperienceCategory
    var seed: UUID
    var showsSymbol = true

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            var rng = SeededGenerator(seed: seed.stableHash)
            let sunX = CGFloat.random(in: 0.2...0.8, using: &rng)
            let sunY = CGFloat.random(in: 0.18...0.42, using: &rng)
            let sunR = CGFloat.random(in: 0.12...0.2, using: &rng)
            let h1 = CGFloat.random(in: 0.5...0.68, using: &rng)
            let h2 = CGFloat.random(in: 0.66...0.8, using: &rng)
            let phase = CGFloat.random(in: 0...(2 * .pi), using: &rng)
            let tint = category.tint

            ZStack {
                Theme.Palette.cream
                tint.opacity(0.28)
                Circle()
                    .fill(sunColor)
                    .frame(width: min(w, h) * sunR * 2)
                    .position(x: w * sunX, y: h * sunY)
                Hill(baseline: h1, amplitude: 0.06, phase: phase)
                    .fill(tint.opacity(0.75))
                Hill(baseline: h2, amplitude: 0.05, phase: phase + 2)
                    .fill(tint.mix(with: Theme.Palette.darkBrown, by: 0.28))
                if showsSymbol {
                    Image(systemName: category.symbol)
                        .font(.system(size: min(w, h) * 0.13, weight: .medium))
                        .foregroundStyle(Theme.Palette.paperWhite.opacity(0.85))
                        .position(x: w * 0.84, y: h * 0.86)
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private var sunColor: Color {
        switch category {
        case .nature, .fitness, .growth: Theme.Palette.mustard.opacity(0.85)
        case .travel, .adventure: Theme.Palette.paperWhite.opacity(0.9)
        default: Theme.Palette.terracotta.opacity(0.7)
        }
    }
}

private struct Hill: Shape {
    var baseline: CGFloat
    var amplitude: CGFloat
    var phase: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.maxY))
        let steps = 24
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let y = rect.height * (baseline + amplitude * sin(t * .pi * 1.6 + phase))
            p.addLine(to: CGPoint(x: rect.width * t, y: y))
        }
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

extension Color {
    /// Linear blend in sRGB (iOS 17 compatible alternative to `Color.mix`).
    func mix(with other: Color, by amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(.sRGB, red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t,
                     blue: b1 + (b2 - b1) * t, opacity: a1 + (a2 - a1) * t)
    }
}
