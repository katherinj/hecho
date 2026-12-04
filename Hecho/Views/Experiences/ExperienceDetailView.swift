import SwiftUI
import MapKit

struct ExperienceDetailView: View {
    let experienceID: UUID
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var model: ExperienceDetailViewModel?
    @State private var confirmDelete = false
    @State private var navCollapsed = false
    @State private var confirmUndo = false

    var body: some View {
        ScrollView {
            ScrollThresholdReader(threshold: 250, isPast: $navCollapsed)
            if let model {
                switch model.state {
                case .loading: LoadingPlaceholder(height: 320).padding(Theme.Spacing.screen)
                case .missing:
                    EmptyStateView(symbol: "questionmark.square.dashed", title: "Not found",
                                   message: "This experience may have been deleted.").padding(.top, 80)
                case .failed(let m): ErrorStateView(message: m) { Task { await model.load() } }.padding(.top, 80)
                case .loaded: if let e = model.experience { loaded(model, e) }
                }
            }
        }
        .coordinateSpace(name: ScrollThresholdReader.space)
        .ignoresSafeArea(edges: .top)
        .paperBackground()
        .navigationBarTitleDisplayMode(.inline)
        .heroNavigationBar(collapsed: navCollapsed)
        .toolbar {
            if let model, model.canEdit {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Edit", systemImage: "pencil") { router.present(.editExperience(experienceID)) }
                        Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    } label: {
                        Image(systemName: "ellipsis")
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Theme.Palette.paperWhite.opacity(0.9)))
                    }
                    .accessibilityLabel("Experience options")
                }
            }
        }
        .task(id: env.changes.version) {
            if model == nil { model = ExperienceDetailViewModel(experienceID: experienceID, env: env) }
            await model?.load()
        }
        .confirmationDialog("Delete this experience?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { Task { if await model?.delete() == true { dismiss() } } }
        } message: { Text("Any memories attached to it will be deleted too.") }
        .confirmationDialog("Mark as not done?", isPresented: $confirmUndo, titleVisibility: .visible) {
            Button("Mark as not done") { Task { await model?.markNotDone() } }
        } message: { Text("Any memories you saved for it stay in your scrapbook.") }
        .alert("Hmm", isPresented: Binding(get: { model?.errorMessage != nil }, set: { if !$0 { model?.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model?.errorMessage ?? "") }
    }

    @ViewBuilder
    private func loaded(_ model: ExperienceDetailViewModel, _ e: Experience) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            StoredImage(url: e.coverImageURL, category: e.category, seed: e.id, showsSymbol: false)
                .frame(height: 320)
                .overlay(alignment: .bottomTrailing) {
                    if e.isCompleted { CompletedStamp(size: 86, date: e.completedAt).padding(Theme.Spacing.lg) }
                }

            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                if let list = model.list {
                    Button { router.push(.bucketList(list.id)) } label: {
                        Text(list.title).eyebrowStyle()
                    }
                }
                Text(e.title).font(.display(30))
                if !e.description.isEmpty {
                    Text(e.description).font(.hJournal).foregroundStyle(Theme.Colors.inkSecondary)
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)

            details(model, e)

            if model.canEdit {
                VStack(spacing: Theme.Spacing.sm) {
                    Button { router.present(.completeExperience(e.id)) } label: {
                        Label(e.isCompleted ? "Add a memory" : "Mark it hecho",
                              systemImage: e.isCompleted ? "book.closed" : "checkmark.seal")
                    }
                    .buttonStyle(e.isCompleted ? AnyButtonStyle(.secondary) : AnyButtonStyle(.primary))
                    if e.isCompleted {
                        Button("Mark as not done") { confirmUndo = true }
                            .font(.subheadline)
                            .foregroundStyle(Theme.Colors.inkSecondary)
                            .frame(minHeight: 44)
                    }
                }
                .padding(.horizontal, Theme.Spacing.screen)
            }

            if !model.memories.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Memories").eyebrowStyle().padding(.horizontal, Theme.Spacing.screen)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 20) {
                            ForEach(model.memories) { m in
                                Button { router.push(.memory(m.id)) } label: { MemoryPolaroid(summary: m).frame(width: 160) }
                                    .buttonStyle(.card)
                            }
                        }
                        .padding(.horizontal, Theme.Spacing.screen).padding(.vertical, 10)
                    }
                }
            }

            CommentsSection(comments: model.comments, people: model.people, canComment: model.isMember) { text in
                await model.addComment(text)
            }
        }
        .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
    }

    private func details(_ model: ExperienceDetailViewModel, _ e: Experience) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if !e.locationName.isEmpty {
                detailRow("mappin.and.ellipse", "Where", e.locationName)
            }
            if let start = model.event?.startDate ?? e.targetDate {
                detailRow("calendar", "When", "\(start.shortDate) · \(start.relativeDayLabel)")
            }
            if let reminder = model.event?.reminderDate, reminder > .now {
                detailRow("bell", "Reminder", reminder.formatted(date: .abbreviated, time: .shortened))
            }
            if let budget = e.estimatedBudget {
                detailRow("banknote", "Budget", budget.currencyString)
            }
            if !model.participants.isEmpty {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "person.2").frame(width: 22).foregroundStyle(Theme.Colors.accent)
                    Text("With").font(.subheadline).foregroundStyle(Theme.Colors.inkSecondary)
                    AvatarStack(users: model.participants, size: 26)
                    Text(ListFormatter.localizedString(byJoining: model.participants.map(\.firstName)))
                        .font(.subheadline).lineLimit(1)
                }
            }
            if !e.notes.isEmpty {
                Divider()
                Text(e.notes).font(.handwritten(18)).foregroundStyle(Theme.Colors.ink)
            }
            if let lat = e.latitude, let lon = e.longitude {
                Map(initialPosition: .region(MKCoordinateRegion(center: .init(latitude: lat, longitude: lon),
                                                                 span: .init(latitudeDelta: 0.4, longitudeDelta: 0.4)))) {
                    Annotation(e.title, coordinate: .init(latitude: lat, longitude: lon)) { MapPin(category: e.category) }
                }
                .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                .allowsHitTesting(false)
                .accessibilityLabel("Map of \(e.locationName)")
            }
        }
        .scrapCard()
        .padding(.horizontal, Theme.Spacing.screen)
    }

    private func detailRow(_ symbol: String, _ label: String, _ value: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: symbol).frame(width: 22).foregroundStyle(Theme.Colors.accent)
            Text(label).font(.subheadline).foregroundStyle(Theme.Colors.inkSecondary)
            Spacer()
            Text(value).font(.subheadline.weight(.medium)).multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Type-erased button style so a view can switch styles conditionally.
struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView
    init<S: ButtonStyle>(_ style: S) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}

/// Comment thread with composer.
struct CommentsSection: View {
    var comments: [Comment]
    var people: [UUID: User]
    var canComment: Bool
    var onSend: (String) async -> Void
    @State private var draft = ""
    @State private var sending = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(comments.isEmpty ? "Comments" : "Comments · \(comments.count)").eyebrowStyle()
            if comments.isEmpty {
                Text(canComment ? "No comments yet — say something nice." : "No comments yet.")
                    .font(.footnote).foregroundStyle(Theme.Colors.inkSecondary)
            }
            ForEach(comments) { c in
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    AvatarView(user: people[c.authorID], size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(people[c.authorID]?.firstName ?? "Someone").font(.footnote.weight(.semibold))
                            Text(c.createdAt.formatted(.relative(presentation: .named)))
                                .font(.caption2).foregroundStyle(Theme.Colors.inkTertiary)
                        }
                        Text(c.content).font(.subheadline)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if canComment {
                HStack {
                    TextField("Add a comment", text: $draft, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(Capsule().fill(Theme.Colors.surfaceMuted))
                    Button {
                        sending = true
                        Task { await onSend(draft); draft = ""; sending = false }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill").font(.title2)
                    }
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || sending)
                    .accessibilityLabel("Post comment")
                }
                .padding(.top, 4)
            }
        }
        .scrapCard()
        .padding(.horizontal, Theme.Spacing.screen)
    }
}
