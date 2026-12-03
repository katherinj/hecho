import SwiftUI

/// The "+" menu: start a list or add an experience.
struct QuickAddSheet: View {
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("What are we adding?")
                .font(.hTitle2)
                .padding(.top, Theme.Spacing.lg)
            option("sparkles", "An experience", "Something you want to do, see, taste or try.") {
                switchTo(.newExperience(listID: nil, suggestion: nil))
            }
            option("list.star", "A new list", "A collection — a trip, a year, a person, a dream.") {
                switchTo(.newList)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.screen)
        .presentationDetents([.height(300)])
        .foregroundStyle(Theme.Colors.ink)
        .presentationBackground(Theme.Colors.background)
        .presentationCornerRadius(Theme.Radius.xl)
    }

    private func switchTo(_ sheet: SheetRoute) {
        dismiss()
        // Present the next sheet once this one has gone.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            router.present(sheet)
        }
    }

    private func option(_ symbol: String, _ title: String, _ detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(Theme.Colors.accent)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Theme.Colors.surfaceMuted))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.hHeadline).foregroundStyle(Theme.Colors.ink)
                    Text(detail).font(.footnote).foregroundStyle(Theme.Colors.inkSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.Colors.inkTertiary)
            }
            .scrapCard(padding: Theme.Spacing.sm)
        }
        .buttonStyle(.card)
    }
}
