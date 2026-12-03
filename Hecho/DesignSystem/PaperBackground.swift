import SwiftUI

/// Warm paper background with a faint, deterministic fibre/grain texture.
struct PaperBackground: View {
    var base: Color = Theme.Colors.background

    var body: some View {
        base
            .overlay {
                Canvas { context, size in
                    var rng = SeededGenerator(seed: 42)
                    let count = Int(size.width * size.height / 900)
                    for _ in 0..<count {
                        let x = CGFloat.random(in: 0...size.width, using: &rng)
                        let y = CGFloat.random(in: 0...size.height, using: &rng)
                        let r = CGFloat.random(in: 0.3...1.1, using: &rng)
                        let o = Double.random(in: 0.02...0.06, using: &rng)
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                                     with: .color(Theme.Palette.darkBrown.opacity(o)))
                    }
                }
                .allowsHitTesting(false)
            }
            .drawingGroup()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

extension View {
    /// Places the view on Hecho's paper background and makes ink the default text colour.
    /// Apply it before `.toolbar` so toolbar buttons keep their own (and disabled) colours.
    func paperBackground() -> some View {
        background(PaperBackground())
            .foregroundStyle(Theme.Colors.ink)
    }
}

/// Paper-coloured band behind the status bar for screens without a navigation bar.
struct StatusBarScrim: ViewModifier {
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            GeometryReader { geo in
                Theme.Colors.background.opacity(0.96)
                    .frame(height: geo.safeAreaInsets.top)
                    .offset(y: -geo.safeAreaInsets.top)
            }
            .frame(height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

extension View {
    func statusBarScrim() -> some View { modifier(StatusBarScrim()) }
}

/// Small deterministic RNG so textures and decorative rotations are stable across renders.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

extension UUID {
    /// A stable small number derived from the UUID — handy for decorative variation.
    var stableHash: UInt64 {
        withUnsafeBytes(of: uuid) { raw in
            raw.load(fromByteOffset: 0, as: UInt64.self) ^ raw.load(fromByteOffset: 8, as: UInt64.self).byteSwapped
        }
    }

    /// A stable tilt in degrees in `-range...range` for scrapbook-style layouts.
    func tilt(_ range: Double = 3) -> Double {
        var g = SeededGenerator(seed: stableHash)
        return Double.random(in: -range...range, using: &g)
    }
}

/// Flips `isPast` when a ScrollView has scrolled beyond `threshold` points.
/// Place it first inside the ScrollView and name the ScrollView's space `ScrollThresholdReader.space`.
struct ScrollThresholdReader: View {
    static let space = "hecho.scroll"
    var threshold: CGFloat
    @Binding var isPast: Bool

    var body: some View {
        GeometryReader { geo in
            Color.clear.onChange(of: geo.frame(in: .named(Self.space)).minY, initial: true) { _, y in
                let past = -y > threshold
                if past != isPast { isPast = past }
            }
        }
        .frame(height: 0)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Transparent navigation bar over a hero image that turns to paper once the hero has scrolled away,
    /// so the back button never sits on top of content.
    func heroNavigationBar(collapsed: Bool) -> some View {
        toolbarBackground(Theme.Colors.background, for: .navigationBar)
            .toolbarBackground(collapsed ? .visible : .hidden, for: .navigationBar)
            .animation(.easeOut(duration: 0.2), value: collapsed)
    }
}
