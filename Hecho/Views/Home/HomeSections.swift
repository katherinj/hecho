import SwiftUI

// MARK: Your life lately

struct LifeLatelySection: View {
    let model: HomeViewModel
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            SectionHeader(eyebrow: "Your life lately", title: "Memories you recently made",
                          actionTitle: model.recentMemories.isEmpty ? nil : "All",
                          action: { router.select(.profile) })

            if model.recentMemories.isEmpty {
                EmptyStateView(symbol: "photo.on.rectangle.angled", title: "Your first page is waiting",
                               message: "When you check something off, it becomes a scrapbook page here.")
                    .scrapCard()
                    .padding(.horizontal, Theme.Spacing.screen)
            } else {
                collage
                stats
            }
        }
    }

    private var collage: some View {
        let items = Array(model.recentMemories.prefix(3))
        return ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Theme.Colors.surfaceMuted)
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let layout = Self.layout[index]
                Button { router.push(.memory(item.memory.id)) } label: {
                    Polaroid(caption: item.cover?.caption ?? item.memory.title, tilt: layout.tilt) {
                        StoredImage(url: item.cover?.mediaURL, category: item.memory.category,
                                    seed: item.cover?.id ?? item.memory.id)
                    }
                    .frame(width: index == 0 ? 170 : 140)
                }
                .buttonStyle(.card)
                .offset(x: layout.x, y: layout.y)
                .zIndex(Double(3 - index))
                .accessibilityLabel("Memory: \(item.memory.title)")
            }
            WashiTape(width: 58, angle: -10).offset(x: -40, y: -128).zIndex(5)
            WashiTape(color: Theme.Palette.sage.opacity(0.55), width: 50, angle: 14).offset(x: 112, y: -92).zIndex(5)
        }
        .frame(height: 300)
        .padding(.horizontal, Theme.Spacing.screen)
    }

    private static let layout: [(x: CGFloat, y: CGFloat, tilt: Double)] = [
        (-30, -6, -4), (88, 26, 6), (-96, 50, -8),
    ]

    private var stats: some View {
        HStack(spacing: Theme.Spacing.md) {
            ProgressRing(value: model.overallProgress, lineWidth: 5)
                .frame(width: 44, height: 44)
                .overlay(Text("\(Int(model.overallProgress * 100))%").font(.caption2.weight(.semibold)))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(model.totalCompleted) of \(model.totalExperiences) experiences done")
                    .font(.hHeadline)
                Text(model.completedThisYear == 0
                     ? "Your year's first memory is out there."
                     : "\(model.completedThisYear) checked off this year — keep going.")
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.inkSecondary)
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
        .scrapCard()
        .padding(.horizontal, Theme.Spacing.screen)
    }
}

// MARK: Adventures coming up

struct UpcomingSection: View {
    let experiences: [Experience]
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            SectionHeader(eyebrow: "Adventures coming up", title: "On the calendar")
            if experiences.isEmpty {
                HStack(spacing: Theme.Spacing.md) {
                    Image(systemName: "calendar.badge.plus")
                        .font(.title2).foregroundStyle(Theme.Colors.accent)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Nothing scheduled yet").font(.hHeadline)
                        Text("Give an experience a date and it'll show up here.")
                            .font(.footnote).foregroundStyle(Theme.Colors.inkSecondary)
                    }
                    Spacer()
                }
                .scrapCard()
                .padding(.horizontal, Theme.Spacing.screen)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: Theme.Spacing.md) {
                        ForEach(experiences) { exp in
                            Button { router.push(.experience(exp.id)) } label: {
                                ExperiencePostcard(experience: exp)
                            }
                            .buttonStyle(.card)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.screen)
                    .padding(.vertical, 8)
                }
            }
        }
    }
}

// MARK: Lists you're working on

struct ListsSection: View {
    let lists: [ListSummary]
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            SectionHeader(eyebrow: "Lists you're working on", title: "Your bucket lists",
                          actionTitle: lists.isEmpty ? nil : "See all", action: { router.select(.lists) })
            if lists.isEmpty {
                EmptyStateView(symbol: "list.star", title: "Start your first list",
                               message: "Travel dreams, date ideas, 2027 goals — anything goes.",
                               actionTitle: "Create a list") { router.present(.newList) }
                    .scrapCard()
                    .padding(.horizontal, Theme.Spacing.screen)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: Theme.Spacing.md) {
                        ForEach(lists) { summary in
                            Button { router.push(.bucketList(summary.list.id)) } label: {
                                ListCard(summary: summary)
                            }
                            .buttonStyle(.card)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.screen)
                    .padding(.vertical, 8)
                }
            }
        }
    }
}

// MARK: From your people

struct ActivitySection: View {
    let items: [ActivityItem]
    let people: [UUID: User]
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            SectionHeader(eyebrow: "From your people", title: "What friends are up to")
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    Button { open(item) } label: {
                        ActivityRow(item: item, actor: people[item.actorID])
                            .padding(.vertical, Theme.Spacing.sm)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < items.count - 1 { Divider().overlay(Theme.Colors.divider) }
                }
                if items.contains(where: { people[$0.actorID]?.isSampleProfile == true }) {
                    Text("This is sample activity from demo friends. Real activity will appear once accounts sync through Hecho's servers.")
                        .font(.caption2)
                        .foregroundStyle(Theme.Colors.inkTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, Theme.Spacing.xs)
                }
            }
            .scrapCard()
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }

    private func open(_ item: ActivityItem) {
        if let id = item.memoryID { router.push(.memory(id)) }
        else if let id = item.experienceID { router.push(.experience(id)) }
        else if let id = item.bucketListID { router.push(.bucketList(id)) }
        else { router.push(.profile(item.actorID)) }
    }
}

// MARK: Inspired by the community

struct SuggestionsSection: View {
    let suggestions: [ExperienceSuggestion]
    @Environment(Router.self) private var router
    private let columns = [GridItem(.flexible(), spacing: Theme.Spacing.md), GridItem(.flexible(), spacing: Theme.Spacing.md)]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            SectionHeader(eyebrow: "Inspired by the community", title: "Ideas for you")
            LazyVGrid(columns: columns, spacing: Theme.Spacing.md) {
                ForEach(suggestions) { s in
                    SuggestionCard(suggestion: s) {
                        router.present(.newExperience(listID: nil, suggestion: s))
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }
}

struct SuggestionCard: View {
    var suggestion: ExperienceSuggestion
    var onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ArtworkView(category: suggestion.category, seed: suggestion.id)
                .frame(height: 96)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: Theme.Radius.md, topTrailingRadius: Theme.Radius.md, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(suggestion.title)
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .lineLimit(3, reservesSpace: true)
                HStack {
                    TagLabel(text: suggestion.category.title, symbol: suggestion.category.symbol)
                    Spacer(minLength: 0)
                    Button(action: onAdd) {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.Palette.paperWhite)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Theme.Colors.ink))
                    }
                    .accessibilityLabel("Add “\(suggestion.title)” to a list")
                }
            }
            .padding(10)
        }
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Theme.Colors.surface)
                .shadow(color: Theme.Colors.shadow, radius: 8, x: 0, y: 3)
        )
    }
}
