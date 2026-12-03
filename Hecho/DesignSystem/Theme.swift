import SwiftUI

/// Hecho's design tokens.
///
/// Views should use the *semantic* tokens (`Theme.Colors.background`, `.ink`, …)
/// rather than raw palette values so that a dark appearance can be introduced later
/// by remapping semantics in one place.
enum Theme {

    // MARK: Palette (raw values — avoid using directly in views)
    enum Palette {
        static let ivory      = Color(hex: "#F8F5EF")
        static let cream      = Color(hex: "#EFE8DC")
        static let terracotta = Color(hex: "#C98269")
        static let dustyRose  = Color(hex: "#D9B5AD")
        static let sage       = Color(hex: "#A8B5A0")
        static let darkBrown  = Color(hex: "#42372F")
        static let charcoal   = Color(hex: "#514C48")
        // Supporting tones derived from the palette.
        static let kraft      = Color(hex: "#D8C7AE")
        static let mustard    = Color(hex: "#D4A85A")
        static let dustyBlue  = Color(hex: "#9DB0BC")
        static let paperWhite = Color(hex: "#FFFDF9")
    }

    // MARK: Semantic colors
    enum Colors {
        static let background     = Palette.ivory
        static let surface        = Palette.paperWhite
        static let surfaceMuted   = Palette.cream
        static let ink            = Palette.darkBrown
        static let inkSecondary   = Palette.charcoal
        static let inkTertiary    = Palette.charcoal.opacity(0.6)
        static let accent         = Palette.terracotta
        static let accentSoft     = Palette.dustyRose
        static let success        = Palette.sage
        static let divider        = Palette.darkBrown.opacity(0.08)
        static let shadow         = Palette.darkBrown.opacity(0.12)
        static let tape           = Palette.dustyRose.opacity(0.55)
        static let destructive    = Color(hex: "#B5574B")
    }

    // MARK: Spacing (4pt grid)
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat  = 8
        static let sm: CGFloat  = 12
        static let md: CGFloat  = 16
        static let lg: CGFloat  = 24
        static let xl: CGFloat  = 32
        static let xxl: CGFloat = 48
        /// Standard horizontal inset for screen content.
        static let screen: CGFloat = 20
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 14
        static let lg: CGFloat = 20
        static let xl: CGFloat = 28
    }

    enum Motion {
        static let gentle = Animation.spring(response: 0.45, dampingFraction: 0.82)
        static let snappy = Animation.spring(response: 0.3, dampingFraction: 0.75)
    }
}

// MARK: - Typography

extension Font {
    /// Editorial serif display face (New York) — screen titles and hero headings.
    static func display(_ size: CGFloat = 34, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static let hTitle     = Font.system(.title, design: .serif).weight(.semibold)
    static let hTitle2    = Font.system(.title2, design: .serif).weight(.semibold)
    static let hTitle3    = Font.system(.title3, design: .serif).weight(.semibold)
    static let hHeadline  = Font.system(.headline, design: .default)
    static let hBody      = Font.system(.body, design: .default)
    static let hCallout   = Font.system(.callout, design: .default)
    static let hCaption   = Font.system(.caption, design: .default)
    static let hJournal   = Font.system(.body, design: .serif)

    /// Small, tracked uppercase label used above section titles.
    static let eyebrow = Font.system(.caption2, design: .default).weight(.semibold)

    /// Handwritten accent. Use sparingly — captions, stamps, notes.
    static func handwritten(_ size: CGFloat = 20, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("BradleyHandITCTT-Bold", size: size, relativeTo: style)
    }
}

extension View {
    /// Applies the eyebrow style: small, uppercase, widely tracked.
    func eyebrowStyle(color: Color = Theme.Colors.accent) -> some View {
        self.font(.eyebrow)
            .tracking(1.6)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}
