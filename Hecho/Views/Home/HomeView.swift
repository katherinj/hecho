import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @State private var model: HomeViewModel?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    HomeHeader(user: env.session.currentUser) { router.select(.profile) }
                    if let model {
                        content(model)
                    }
                }
                .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
            }
            .refreshable { await model?.load() }

            QuickAddButton { router.present(.quickAdd) }
                .padding(.trailing, Theme.Spacing.screen)
                .padding(.bottom, ScrapbookTabBar.clearance)
        }
        .statusBarScrim()
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
        .task(id: env.changes.version) {
            if model == nil { model = HomeViewModel(env: env) }
            await model?.load()
        }
    }

    @ViewBuilder
    private func content(_ model: HomeViewModel) -> some View {
        switch model.state {
        case .loading:
            VStack(spacing: Theme.Spacing.md) {
                LoadingPlaceholder(height: 280)
                LoadingPlaceholder(height: 180)
            }
            .padding(.horizontal, Theme.Spacing.screen)
        case .failed(let message):
            ErrorStateView(message: message) { Task { await model.load() } }
        case .loaded:
            LifeLatelySection(model: model)
            UpcomingSection(experiences: model.upcoming)
            ListsSection(lists: model.lists)
            if !model.activity.isEmpty {
                ActivitySection(items: model.activity, people: model.people)
            }
            if !model.suggestions.isEmpty {
                SuggestionsSection(suggestions: model.suggestions)
            }
        }
    }
}

private struct HomeHeader: View {
    var user: User?
    var onAvatarTap: () -> Void

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date.now.longDate).eyebrowStyle()
                Text("\(Greeting.forNow()),\n\(user?.firstName ?? "friend")")
                    .font(.display(32))
                    .foregroundStyle(Theme.Colors.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button(action: onAvatarTap) {
                AvatarView(user: user, size: 52, ring: Theme.Colors.surface)
                    .printShadow()
            }
            .accessibilityLabel("Your profile")
        }
        .padding(.horizontal, Theme.Spacing.screen)
        .padding(.top, Theme.Spacing.md)
    }
}

/// Floating "+" for quick add.
struct QuickAddButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.Palette.paperWhite)
                .frame(width: 58, height: 58)
                .background(Circle().fill(Theme.Colors.accent))
                .shadow(color: Theme.Colors.accent.opacity(0.35), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.card)
        .accessibilityLabel("Add something new")
        .accessibilityHint("Create a list or add an experience")
    }
}
