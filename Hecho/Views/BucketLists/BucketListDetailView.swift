import SwiftUI

struct BucketListDetailView: View {
    let listID: UUID
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var model: BucketListDetailViewModel?
    @AppStorage("listDetail.layout") private var layout: Layout = .list
    @State private var confirmDelete = false
    @State private var navCollapsed = false

    enum Layout: String { case list, grid }

    var body: some View {
        ScrollView {
            ScrollThresholdReader(threshold: 230, isPast: $navCollapsed)
            if let model {
                switch model.state {
                case .loading: LoadingPlaceholder(height: 320).padding(Theme.Spacing.screen)
                case .failed(let m): ErrorStateView(message: m) { Task { await model.load() } }.padding(.top, 80)
                case .missing:
                    EmptyStateView(symbol: "questionmark.folder", title: "List unavailable",
                                   message: "It may have been deleted, or it's private.")
                        .padding(.top, 80)
                case .loaded:
                    if let list = model.list { loaded(model, list) }
                }
            }
        }
        .coordinateSpace(name: ScrollThresholdReader.space)
        .ignoresSafeArea(edges: .top)
        .paperBackground()
        .navigationBarTitleDisplayMode(.inline)
        .heroNavigationBar(collapsed: navCollapsed)
        .toolbar { toolbar }
        .task(id: env.changes.version) {
            if model == nil { model = BucketListDetailViewModel(listID: listID, env: env) }
            await model?.load()
        }
        .confirmationDialog("Delete this list?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete list", role: .destructive) {
                Task { if await model?.deleteList() == true { dismiss() } }
            }
        } message: { Text("Its experiences and memories will be deleted too. This can't be undone.") }
        .alert("Hmm", isPresented: Binding(get: { model?.errorMessage != nil }, set: { if !$0 { model?.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model?.errorMessage ?? "") }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if let model, model.state == .loaded {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Layout", selection: $layout) {
                        Label("List", systemImage: "list.bullet").tag(Layout.list)
                        Label("Grid", systemImage: "square.grid.2x2").tag(Layout.grid)
                    }
                    ShareLink(item: model.shareText) { Label("Share list", systemImage: "square.and.arrow.up") }
                    if model.isOwner {
                        Button("Edit list", systemImage: "pencil") { router.present(.editList(listID)) }
                        Button("Delete list", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Theme.Palette.paperWhite.opacity(0.9)))
                }
                .accessibilityLabel("List options")
            }
        }
    }

    @ViewBuilder
    private func loaded(_ model: BucketListDetailViewModel, _ list: BucketList) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            StoredImage(url: list.coverImageURL, category: list.category, seed: list.id, showsSymbol: false)
                .frame(height: 300)
                .overlay(alignment: .bottom) {
                    LinearGradient(colors: [.clear, Theme.Colors.background], startPoint: .center, endPoint: .bottom)
                        .frame(height: 120)
                }

            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                HStack(spacing: 6) {
                    TagLabel(text: list.category.title, symbol: list.category.symbol, tint: Theme.Colors.accent)
                    Text("·").foregroundStyle(Theme.Colors.inkTertiary)
                    TagLabel(text: list.visibility.title, symbol: list.visibility.symbol)
                }
                Text(list.title).font(.display(32))
                if !list.description.isEmpty {
                    Text(list.description).font(.hJournal).foregroundStyle(Theme.Colors.inkSecondary)
                }
                HStack {
                    AvatarStack(users: model.memberUsers, size: 30)
                    if model.memberUsers.count > 1 {
                        Text("\(model.memberUsers.count) people").font(.footnote).foregroundStyle(Theme.Colors.inkSecondary)
                    }
                    Spacer()
                    if let role = model.myRole, role != .owner {
                        Text("You're \(role == .editor ? "an editor" : "a viewer")")
                            .font(.caption).foregroundStyle(Theme.Colors.inkSecondary)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    StitchedProgressBar(value: model.progress)
                    Text("\(model.completed.count) of \(model.experiences.count) experiences done")
                        .font(.caption).foregroundStyle(Theme.Colors.inkSecondary)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, Theme.Spacing.screen)
            .padding(.top, -60)

            if model.canEdit {
                Button { router.present(.newExperience(listID: list.id, suggestion: nil)) } label: {
                    Label("Add an experience", systemImage: "plus")
                }
                .buttonStyle(.primary)
                .padding(.horizontal, Theme.Spacing.screen)
            }

            if model.experiences.isEmpty {
                EmptyStateView(symbol: "sparkles", title: "A blank page",
                               message: "Add the first thing you'd love to do.")
            } else {
                ExperienceSection(title: "Still to do", items: model.upcoming, model: model, layout: layout)
                ExperienceSection(title: "Hecho", items: model.completed, model: model, layout: layout)
            }
        }
        .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
    }
}

private struct ExperienceSection: View {
    let title: String
    let items: [Experience]
    let model: BucketListDetailViewModel
    let layout: BucketListDetailView.Layout
    @Environment(Router.self) private var router
    @State private var undoTarget: Experience?
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("\(title) · \(items.count)").eyebrowStyle()
                    .padding(.horizontal, Theme.Spacing.screen)
                if layout == .grid {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(items) { e in
                            Button { router.push(.experience(e.id)) } label: { ExperienceGridCell(experience: e) }
                                .buttonStyle(.card)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.screen)
                } else {
                    VStack(spacing: Theme.Spacing.sm) {
                        ForEach(items) { e in
                            Button { router.push(.experience(e.id)) } label: {
                                ExperienceRow(experience: e,
                                              participants: e.participantIDs.compactMap { model.people[$0] },
                                              commentCount: model.commentCounts[e.id] ?? 0,
                                              canToggle: model.canEdit) {
                                    if e.isCompleted { undoTarget = e } else { router.present(.completeExperience(e.id)) }
                                }
                            }
                            .buttonStyle(.card)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.screen)
                }
            }
            .confirmationDialog("Mark “\(undoTarget?.title ?? "")” as not done?",
                                isPresented: Binding(get: { undoTarget != nil }, set: { if !$0 { undoTarget = nil } }),
                                titleVisibility: .visible, presenting: undoTarget) { e in
                Button("Mark as not done") { Task { await model.markNotDone(e) } }
            } message: { _ in Text("Any memories you saved for it stay in your scrapbook.") }
        }
    }
}

/// Row card for an experience in a list.
struct ExperienceRow: View {
    var experience: Experience
    var participants: [User]
    var commentCount: Int
    var canToggle: Bool
    var onToggle: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            StoredImage(url: experience.coverImageURL, category: experience.category, seed: experience.id)
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                .overlay {
                    if experience.isCompleted {
                        RoundedRectangle(cornerRadius: Theme.Radius.sm).fill(Theme.Palette.paperWhite.opacity(0.35))
                        CompletedStamp(size: 50)
                    }
                }
            VStack(alignment: .leading, spacing: 5) {
                Text(experience.title)
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(Theme.Colors.ink)
                    .strikethrough(false)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                if !experience.locationName.isEmpty {
                    TagLabel(text: experience.locationName, symbol: "mappin")
                }
                HStack(spacing: 10) {
                    if let d = experience.completedAt ?? experience.targetDate {
                        TagLabel(text: experience.isCompleted ? d.shortDate : d.relativeDayLabel,
                                 symbol: experience.isCompleted ? "checkmark" : "calendar")
                    }
                    if commentCount > 0 { TagLabel(text: "\(commentCount)", symbol: "bubble.left") }
                    Spacer(minLength: 0)
                    if !participants.isEmpty { AvatarStack(users: participants, size: 20, maxVisible: 3) }
                }
            }
            Spacer(minLength: 0)
            if canToggle {
                Button(action: onToggle) {
                    Image(systemName: experience.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(experience.isCompleted ? Theme.Colors.accent : Theme.Colors.inkTertiary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(experience.isCompleted ? "Mark as not done" : "Mark as done")
                .sensoryFeedback(.success, trigger: experience.isCompleted)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).fill(Theme.Colors.surface)
            .shadow(color: Theme.Colors.shadow, radius: 6, x: 0, y: 2))
        .accessibilityElement(children: .contain)
    }
}

struct ExperienceGridCell: View {
    var experience: Experience
    var body: some View {
        Polaroid(caption: experience.title, tilt: experience.id.tilt(2)) {
            StoredImage(url: experience.coverImageURL, category: experience.category, seed: experience.id)
                .overlay(alignment: .topTrailing) {
                    if experience.isCompleted { CompletedStamp(size: 48).padding(6) }
                }
        }
        .accessibilityLabel("\(experience.title)\(experience.isCompleted ? ", done" : "")")
    }
}
