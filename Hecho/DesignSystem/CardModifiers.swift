import SwiftUI

extension View {
    /// Rounded paper card with a soft, low shadow.
    func scrapCard(radius: CGFloat = Theme.Radius.lg, padding: CGFloat? = Theme.Spacing.md,
                   fill: Color = Theme.Colors.surface) -> some View {
        self
            .padding(padding ?? 0)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .shadow(color: Theme.Colors.shadow, radius: 10, x: 0, y: 4)
            )
    }

    /// The subtle drop shadow used for photo prints.
    func printShadow() -> some View {
        shadow(color: Theme.Colors.shadow.opacity(1.3), radius: 6, x: 0, y: 3)
    }
}
