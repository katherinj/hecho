import SwiftUI

/// A Polaroid-style print: white border, thicker bottom with a handwritten caption.
struct Polaroid<Content: View>: View {
    var caption: String?
    var tilt: Double = 0
    var aspect: CGFloat = 1
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
                .aspectRatio(aspect, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 2))
            Text(caption ?? " ")
                .font(.handwritten(15, relativeTo: .footnote))
                .foregroundStyle(Theme.Colors.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
                .padding(.bottom, 6)
        }
        .padding([.horizontal, .top], 8)
        .padding(.bottom, 4)
        .background(Theme.Palette.paperWhite)
        .printShadow()
        .rotationEffect(.degrees(tilt))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(caption.map { "Photo: \($0)" } ?? "Photo")
    }
}

/// A strip of translucent washi tape for "stuck-on" decoration.
struct WashiTape: View {
    var color: Color = Theme.Colors.tape
    var width: CGFloat = 70
    var angle: Double = -6

    var body: some View {
        Rectangle()
            .fill(color)
            .overlay(
                // Subtle diagonal stripes.
                Canvas { ctx, size in
                    var x: CGFloat = -size.height
                    while x < size.width {
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: size.height))
                        p.addLine(to: CGPoint(x: x + size.height, y: 0))
                        ctx.stroke(p, with: .color(.white.opacity(0.25)), lineWidth: 3)
                        x += 9
                    }
                }
            )
            .frame(width: width, height: 20)
            .mask(TornEdges())
            .rotationEffect(.degrees(angle))
            .accessibilityHidden(true)
    }
}

private struct TornEdges: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let teeth = 5
        let step = rect.height / CGFloat(teeth)
        p.move(to: CGPoint(x: 2, y: 0))
        p.addLine(to: CGPoint(x: rect.maxX - 2, y: 0))
        for i in 0..<teeth {
            let y = CGFloat(i) * step
            p.addLine(to: CGPoint(x: rect.maxX - (i.isMultiple(of: 2) ? 0 : 3), y: y + step / 2))
            p.addLine(to: CGPoint(x: rect.maxX - 2, y: y + step))
        }
        p.addLine(to: CGPoint(x: 2, y: rect.maxY))
        for i in (0..<teeth).reversed() {
            let y = CGFloat(i) * step
            p.addLine(to: CGPoint(x: i.isMultiple(of: 2) ? 0 : 3, y: y + step / 2))
            p.addLine(to: CGPoint(x: 2, y: y))
        }
        p.closeSubpath()
        return p
    }
}

/// A round postmark-style stamp ("hecho!") marking completed experiences.
struct CompletedStamp: View {
    var size: CGFloat = 64
    var date: Date?

    var body: some View {
        ZStack {
            Circle().strokeBorder(Theme.Colors.accent, lineWidth: 2)
            Circle().strokeBorder(Theme.Colors.accent, style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                .padding(4)
            VStack(spacing: 0) {
                Text("hecho!")
                    .font(.handwritten(size * 0.28))
                if let date {
                    Text(date.formatted(.dateTime.month(.abbreviated).year(.twoDigits)))
                        .font(.system(size: size * 0.13, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1)
                }
            }
            .foregroundStyle(Theme.Colors.accent)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-12))
        .accessibilityLabel(date.map { "Completed \($0.formatted(date: .abbreviated, time: .omitted))" } ?? "Completed")
    }
}
