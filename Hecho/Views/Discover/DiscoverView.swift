import SwiftUI

struct DiscoverView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @State private var model: DiscoverViewModel?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Find your next someday").eyebrowStyle()
                    Text("Discover").font(.display(34))
                }
                .padding(.horizontal, Theme.Spacing.screen)

                if let model { content(model) }
            }
            .padding(.top, Theme.Spacing.xs)
            .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
        }
        .paperBackground()
        .searchable(text: Binding(get: { model?.query ?? "" }, set: { model?.query = $0 }),
                    prompt: "Places, ideas, people")
        .task(id: env.changes.version) {
            if model == nil { model = DiscoverViewModel(env: env) }
            await model?.load()
        }
    }

    @ViewBuilder
    private func content(_ model: DiscoverViewModel) -> some View {
        switch model.state {
        case .loading:
            VStack(spacing: Theme.Spacing.md) { LoadingPlaceholder(); LoadingPlaceholder() }
                .padding(.horizontal, Theme.Spacing.screen)
        case .failed(let m):
            ErrorStateView(message: m) { Task { await model.load() } }
        case .loaded:
            categoryFilter(model)
            if model.query.isEmpty && model.category == nil { collections(model) }
            trending(model)
            popularLists(model)
            peopleSection(model)
            Text("Lists and people here are sample content stored on your device. Real community content arrives with Hecho accounts.")
                .font(.caption2)
                .foregroundStyle(Theme.Colors.inkTertiary)
                .padding(.horizontal, Theme.Spacing.screen)
        }
    }

    private func categoryFilter(_ model: DiscoverViewModel) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button("For you") { model.category = nil }
                    .buttonStyle(PillButtonStyle(isSelected: model.category == nil))
                ForEach(ExperienceCategory.allCases) { c in
                    Button { model.category = model.category == c ? nil : c } label: {
                        Label(c.title, systemImage: c.symbol)
                    }
                    .buttonStyle(PillButtonStyle(isSelected: model.category == c))
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }

    private func collections(_ model: DiscoverViewModel) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            SectionHeader(eyebrow: "Curated", title: "Featured collections")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.md) {
                    ForEach(model.collections, id: \.title) { c in
                        Button { withAnimation { model.category = c.category } } label: {
                            ZStack(alignment: .bottomLeading) {
                                ArtworkView(category: c.category, seed: UUID(uuidString: "00000000-0000-0000-0000-0000000000\(10 + (ExperienceCategory.allCases.firstIndex(of: c.category) ?? 0))")!, showsSymbol: false)
                                LinearGradient(colors: [.clear, Theme.Palette.darkBrown.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.title).font(.system(.title3, design: .serif).weight(.semibold))
                                    Text(c.subtitle).font(.footnote)
                                }
                                .foregroundStyle(Theme.Palette.paperWhite)
                                .padding(Theme.Spacing.md)
                            }
                            .frame(width: 240, height: 170)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                            .shadow(color: Theme.Colors.shadow, radius: 8, y: 4)
                        }
                        .buttonStyle(.card)
                        .accessibilityLabel("\(c.title). \(c.subtitle)")
                    }
                }
                .padding(.horizontal, Theme.Spacing.screen).padding(.vertical, 6)
            }
        }
    }

    @ViewBuilder
    private func trending(_ model: DiscoverViewModel) -> some View {
        let items = Array(model.trending.prefix(8))
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                SectionHeader(eyebrow: "Trending", title: "Experiences people are saving")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.Spacing.md), GridItem(.flexible(), spacing: Theme.Spacing.md)],
                          spacing: Theme.Spacing.md) {
                    ForEach(items) { s in
                        SuggestionCard(suggestion: s) { router.present(.newExperience(listID: nil, suggestion: s)) }
                    }
                }
                .padding(.horizontal, Theme.Spacing.screen)
            }
        }
    }

    @ViewBuilder
    private func popularLists(_ model: DiscoverViewModel) -> some View {
        let items = model.filteredLists
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                SectionHeader(eyebrow: "Popular", title: "Public bucket lists")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Spacing.md) {
                        ForEach(items) { s in
                            Button { router.push(.bucketList(s.id)) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    ListCard(summary: s)
                                    if let owner = model.owners[s.list.ownerID] {
                                        HStack(spacing: 6) {
                                            AvatarView(user: owner, size: 22)
                                            Text("by \(owner.displayName)").font(.caption).foregroundStyle(Theme.Colors.inkSecondary)
                                        }
                                        .padding(.leading, 6)
                                    }
                                }
                            }
                            .buttonStyle(.card)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.screen).padding(.vertical, 8)
                }
            }
        }
    }

    @ViewBuilder
    private func peopleSection(_ model: DiscoverViewModel) -> some View {
        let people = model.filteredPeople
        if !people.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                SectionHeader(eyebrow: "People", title: "Collectors to follow")
                VStack(spacing: 0) {
                    ForEach(Array(people.enumerated()), id: \.element.id) { i, user in
                        HStack(spacing: Theme.Spacing.sm) {
                            Button { router.push(.profile(user.id)) } label: {
                                HStack(spacing: Theme.Spacing.sm) {
                                    AvatarView(user: user, size: 44)
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(user.displayName).font(.subheadline.weight(.semibold))
                                            if user.isSampleProfile { SampleBadge() }
                                        }
                                        Text(user.biography).font(.caption).foregroundStyle(Theme.Colors.inkSecondary).lineLimit(1)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            let following = model.isFollowing(user)
                            Button(following ? "Following" : "Follow") { Task { await model.toggleFollow(user) } }
                                .buttonStyle(PillButtonStyle(isSelected: !following))
                        }
                        .padding(.vertical, 10)
                        if i < people.count - 1 { Divider() }
                    }
                }
                .scrapCard(padding: Theme.Spacing.sm)
                .padding(.horizontal, Theme.Spacing.screen)
            }
        }
    }
}
