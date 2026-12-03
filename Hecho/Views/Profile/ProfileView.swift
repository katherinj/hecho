import SwiftUI
import MapKit

/// Your own profile (`userID == nil`) or someone else's.
struct ProfileView: View {
    let userID: UUID?
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @State private var model: ProfileViewModel?
    @State private var section: ProfileSection = .memories
    @State private var showReport = false
    @State private var confirmBlock = false

    enum ProfileSection: String, CaseIterable, Identifiable {
        case memories = "Memories", lists = "Lists", map = "Map"
        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            if let model {
                switch model.state {
                case .loading:
                    VStack(spacing: Theme.Spacing.md) {
                        LoadingPlaceholder(height: 260)
                        LoadingPlaceholder(height: 120)
                    }.padding(Theme.Spacing.screen)
                case .failed(let message):
                    ErrorStateView(message: message) { Task { await model.load() } }
                        .padding(.top, Theme.Spacing.xxl)
                case .unavailable(let message):
                    EmptyStateView(symbol: "person.crop.circle.badge.questionmark", title: "Not found", message: message)
                case .loaded:
                    if let user = model.user { loaded(model, user: user) }
                }
            }
        }
        .paperBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .task(id: env.changes.version) {
            if model == nil { model = ProfileViewModel(userID: userID, env: env) }
            await model?.load()
        }
        .confirmationDialog("Report this profile", isPresented: $showReport, titleVisibility: .visible) {
            ForEach(ContentReport.Reason.allCases, id: \.self) { reason in
                Button(reason.rawValue.capitalized) { Task { await model?.report(reason: reason) } }
            }
        } message: { Text("Reports are reviewed by Hecho's moderation team once accounts are online. For now, reports are saved on this device.") }
        .confirmationDialog(model?.isBlocked == true ? "Unblock?" : "Block this person?",
                            isPresented: $confirmBlock, titleVisibility: .visible) {
            Button(model?.isBlocked == true ? "Unblock" : "Block", role: .destructive) {
                Task { await model?.toggleBlock() }
            }
        } message: {
            Text(model?.isBlocked == true ? "They'll be able to see your public content again."
                 : "They won't appear in your feed, and you'll stop following each other.")
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if let model, model.user != nil {
            ToolbarItem(placement: .topBarTrailing) {
                if model.isMe {
                    Button { router.push(.settings) } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                } else {
                    Menu {
                        Button(model.isBlocked ? "Unblock" : "Block", systemImage: "hand.raised") { confirmBlock = true }
                        Button("Report", systemImage: "flag") { showReport = true }
                    } label: { Image(systemName: "ellipsis.circle") }
                    .accessibilityLabel("More options")
                }
            }
        }
    }

    @ViewBuilder
    private func loaded(_ model: ProfileViewModel, user: User) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            ProfileHeader(user: user, model: model)

            if model.isBlocked {
                EmptyStateView(symbol: "hand.raised", title: "You blocked \(user.firstName)",
                               message: "Unblock them from the ••• menu to see their scrapbook.")
            } else if !model.isMe && user.isPrivateProfile && !model.isFollowing {
                EmptyStateView(symbol: "lock", title: "This scrapbook is private",
                               message: "Follow \(user.firstName) to see their lists and memories.")
            } else {
                StatsRow(model: model, user: user)
                AchievementsStrip(achievements: model.achievements)

                Picker("Section", selection: $section) {
                    ForEach(ProfileSection.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Theme.Spacing.screen)

                switch section {
                case .memories: MemoriesGrid(memories: model.memories, isMe: model.isMe)
                case .lists: ProfileLists(lists: model.lists, isMe: model.isMe)
                case .map: ProfileMap(memories: model.memories.map(\.memory), allowed: model.showsMap, name: user.firstName)
                }
            }
        }
        .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
    }
}

// MARK: - Header

private struct ProfileHeader: View {
    let user: User
    let model: ProfileViewModel
    @Environment(Router.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            ArtworkView(category: user.interests.first ?? .travel, seed: user.id, showsSymbol: false)
                .frame(height: 150)
                .overlay(alignment: .bottomLeading) {
                    WashiTape(width: 74, angle: -8).offset(x: 24, y: 10)
                }

            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                HStack(alignment: .bottom) {
                    AvatarView(user: user, size: 96, ring: Theme.Colors.background)
                        .printShadow()
                        .offset(y: -48)
                        .padding(.bottom, -48)
                    Spacer()
                    if model.isMe {
                        Button("Edit profile") { router.present(.editProfile) }
                            .buttonStyle(SecondaryButtonStyle(fullWidth: false))
                    } else if !model.isBlocked {
                        Button(model.isFollowing ? "Following" : "Follow") {
                            Task { await model.toggleFollow() }
                        }
                        .buttonStyle(PillButtonStyle(isSelected: !model.isFollowing))
                        .sensoryFeedback(.success, trigger: model.isFollowing)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(user.displayName).font(.display(28))
                        if user.isSampleProfile { SampleBadge() }
                    }
                    Text("@\(user.username)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.Colors.inkSecondary)
                }
                if !user.biography.isEmpty {
                    Text(user.biography)
                        .font(.handwritten(19, relativeTo: .body))
                        .foregroundStyle(Theme.Colors.ink)
                }
                if !user.location.isEmpty {
                    TagLabel(text: user.location, symbol: "mappin.and.ellipse")
                }
                if !user.interests.isEmpty {
                    FlowLayout(spacing: 6, lineSpacing: 6) {
                        ForEach(user.interests) { cat in
                            TagLabel(text: cat.title, symbol: cat.symbol, tint: Theme.Colors.ink)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Capsule().fill(cat.tint.opacity(0.25)))
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }
}

private struct StatsRow: View {
    let model: ProfileViewModel
    let user: User

    var body: some View {
        HStack(spacing: 0) {
            stat(user.followers.count, "Followers")
            divider
            stat(user.following.count, "Following")
            divider
            stat(model.completedCount, "Done")
            divider
            stat(model.placesCount, "Places")
        }
        .scrapCard(padding: Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.screen)
    }

    private var divider: some View {
        Rectangle().fill(Theme.Colors.divider).frame(width: 1, height: 30)
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.system(.title3, design: .serif).weight(.semibold))
            Text(label).font(.caption).foregroundStyle(Theme.Colors.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct AchievementsStrip: View {
    let achievements: [Achievement]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Badges").eyebrowStyle().padding(.horizontal, Theme.Spacing.screen)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    ForEach(achievements) { a in
                        VStack(spacing: 6) {
                            Image(systemName: a.symbol)
                                .font(.title3)
                                .foregroundStyle(a.unlocked ? Theme.Palette.paperWhite : Theme.Colors.inkTertiary)
                                .frame(width: 52, height: 52)
                                .background(Circle().fill(a.unlocked ? Theme.Colors.accent : Theme.Colors.surfaceMuted))
                                .overlay(Circle().strokeBorder(Theme.Palette.paperWhite, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])).padding(3))
                            Text(a.title).font(.caption.weight(.semibold))
                            Text(a.detail).font(.caption2).foregroundStyle(Theme.Colors.inkSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(width: 92)
                        .opacity(a.unlocked ? 1 : 0.6)
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(a.unlocked ? "Earned" : "Not yet earned")
                    }
                }
                .padding(.horizontal, Theme.Spacing.screen)
            }
        }
    }
}

// MARK: - Sections

private struct MemoriesGrid: View {
    let memories: [MemorySummary]
    let isMe: Bool
    @Environment(Router.self) private var router
    private let columns = [GridItem(.flexible(), spacing: 18), GridItem(.flexible(), spacing: 18)]

    var body: some View {
        if memories.isEmpty {
            EmptyStateView(symbol: "photo.on.rectangle", title: "No memories yet",
                           message: isMe ? "Check off an experience to create your first scrapbook page."
                                         : "Nothing shared here yet.")
        } else {
            LazyVGrid(columns: columns, spacing: 22) {
                ForEach(memories) { m in
                    Button { router.push(.memory(m.id)) } label: { MemoryPolaroid(summary: m) }
                        .buttonStyle(.card)
                }
            }
            .padding(.horizontal, Theme.Spacing.screen + 4)
        }
    }
}

private struct ProfileLists: View {
    let lists: [ListSummary]
    let isMe: Bool
    @Environment(Router.self) private var router

    var body: some View {
        if lists.isEmpty {
            EmptyStateView(symbol: "list.star", title: "No lists to show",
                           message: isMe ? "Create a list to start dreaming." : "No public lists yet.")
        } else {
            VStack(spacing: Theme.Spacing.md) {
                ForEach(lists) { s in
                    Button { router.push(.bucketList(s.id)) } label: { ListCard(summary: s, width: nil, coverHeight: 110) }
                        .buttonStyle(.card)
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }
}

private struct ProfileMap: View {
    let memories: [Memory]
    let allowed: Bool
    let name: String
    @Environment(Router.self) private var router

    var body: some View {
        let pinned = memories.filter { $0.latitude != nil && $0.longitude != nil }
        if !allowed {
            EmptyStateView(symbol: "location.slash", title: "Map is private",
                           message: "\(name) hasn't chosen to share where their memories happened.")
        } else if pinned.isEmpty {
            EmptyStateView(symbol: "map", title: "No places yet", message: "Memories with a location will appear on this map.")
        } else {
            Map {
                ForEach(pinned) { m in
                    Annotation(m.title, coordinate: CLLocationCoordinate2D(latitude: m.latitude!, longitude: m.longitude!)) {
                        Button { router.push(.memory(m.id)) } label: { MapPin(category: m.category) }
                    }
                }
            }
            .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }
}

/// Map marker in the scrapbook style.
struct MapPin: View {
    var category: ExperienceCategory
    var body: some View {
        Image(systemName: category.symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.Palette.paperWhite)
            .frame(width: 32, height: 32)
            .background(Circle().fill(category.tint.mix(with: Theme.Palette.darkBrown, by: 0.2)))
            .overlay(Circle().strokeBorder(Theme.Palette.paperWhite, lineWidth: 2.5))
            .shadow(color: Theme.Colors.shadow, radius: 4, y: 2)
    }
}
