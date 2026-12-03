import SwiftUI

/// Friendly empty state with an illustration and optional call to action.
struct EmptyStateView: View {
    var symbol: String
    var title: String
    var message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle().fill(Theme.Colors.surfaceMuted).frame(width: 96, height: 96)
                Image(systemName: symbol)
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(Theme.Colors.accent)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(.hTitle3)
                .foregroundStyle(Theme.Colors.ink)
            Text(message)
                .font(.hCallout)
                .foregroundStyle(Theme.Colors.inkSecondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle(fullWidth: false))
                    .padding(.top, Theme.Spacing.xs)
            }
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity)
    }
}

/// Shimmering paper placeholder blocks shown while content loads.
struct LoadingPlaceholder: View {
    var height: CGFloat = 160
    @State private var phase = false

    var body: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
            .fill(Theme.Colors.surfaceMuted)
            .frame(height: height)
            .opacity(phase ? 0.55 : 1)
            .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: phase)
            .onAppear { phase = true }
            .accessibilityLabel("Loading")
    }
}

/// Inline error card with retry.
struct ErrorStateView: View {
    var message: String
    var retry: (() -> Void)?

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title2)
                .foregroundStyle(Theme.Colors.accent)
                .accessibilityHidden(true)
            Text("Something went sideways")
                .font(.hHeadline)
                .foregroundStyle(Theme.Colors.ink)
            Text(message)
                .font(.footnote)
                .foregroundStyle(Theme.Colors.inkSecondary)
                .multilineTextAlignment(.center)
            if let retry {
                Button("Try again", action: retry)
                    .buttonStyle(PrimaryButtonStyle(fullWidth: false))
            }
        }
        .frame(maxWidth: .infinity)
        .scrapCard()
        .padding(.horizontal, Theme.Spacing.screen)
    }
}

/// Distinguishes local demo people from real accounts.
struct SampleBadge: View {
    var body: some View {
        Text("Sample")
            .font(.caption2.weight(.semibold))
            .tracking(0.6)
            .textCase(.uppercase)
            .foregroundStyle(Theme.Colors.inkSecondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(Theme.Colors.surfaceMuted))
            .accessibilityLabel("Sample profile")
    }
}
