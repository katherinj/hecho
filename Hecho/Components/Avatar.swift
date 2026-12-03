import SwiftUI

/// Circular profile picture with initials fallback.
struct AvatarView: View {
    var user: User?
    var size: CGFloat = 40
    var ring: Color? = nil

    var body: some View {
        ZStack {
            Circle().fill(fill)
            if let url = user?.profileImageURL {
                StoredImage(url: url, category: .relationships, seed: user?.id ?? UUID())
                    .clipShape(Circle())
            } else {
                Text(user?.initials ?? "?")
                    .font(.system(size: size * 0.38, weight: .semibold, design: .serif))
                    .foregroundStyle(Theme.Palette.paperWhite)
            }
        }
        .frame(width: size, height: size)
        .overlay {
            if let ring { Circle().strokeBorder(ring, lineWidth: max(2, size * 0.05)) }
        }
        .accessibilityElement()
        .accessibilityLabel(user?.displayName ?? "Unknown person")
    }

    private var fill: Color {
        guard let id = user?.id else { return Theme.Palette.kraft }
        let tones = [Theme.Palette.terracotta, Theme.Palette.sage, Theme.Palette.dustyRose,
                     Theme.Palette.mustard, Theme.Palette.dustyBlue, Theme.Palette.charcoal]
        return tones[Int(id.stableHash % UInt64(tones.count))]
    }
}

/// Overlapping avatars, e.g. list collaborators.
struct AvatarStack: View {
    var users: [User]
    var size: CGFloat = 28
    var maxVisible = 4

    var body: some View {
        HStack(spacing: -size * 0.32) {
            ForEach(users.prefix(maxVisible)) { user in
                AvatarView(user: user, size: size, ring: Theme.Colors.surface)
            }
            if users.count > maxVisible {
                Text("+\(users.count - maxVisible)")
                    .font(.system(size: size * 0.36, weight: .semibold))
                    .foregroundStyle(Theme.Colors.ink)
                    .frame(width: size, height: size)
                    .background(Circle().fill(Theme.Colors.surfaceMuted))
                    .overlay(Circle().strokeBorder(Theme.Colors.surface, lineWidth: 2))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(users.isEmpty ? "No collaborators"
                            : "With " + ListFormatter.localizedString(byJoining: users.map(\.firstName)))
    }
}
