import SwiftUI

/// A completed experience as a digital scrapbook page.
struct MemoryDetailView: View {
    let memoryID: UUID
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var model: MemoryDetailViewModel?
    @State private var confirmDelete = false
    @State private var reported = false

    var body: some View {
        ScrollView {
            if let model {
                switch model.state {
                case .loading: LoadingPlaceholder(height: 400).padding(Theme.Spacing.screen)
                case .missing:
                    EmptyStateView(symbol: "lock.rectangle.stack", title: "Memory unavailable",
                                   message: "It may be private or deleted.").padding(.top, 80)
                case .failed(let m): ErrorStateView(message: m) { Task { await model.load() } }.padding(.top, 80)
                case .loaded: if let m = model.memory { page(model, m) }
                }
            }
        }
        .paperBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let model, model.state == .loaded {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ShareLink(item: model.shareText) { Label("Share", systemImage: "square.and.arrow.up") }
                        if model.isAuthor {
                            Button("Delete memory", systemImage: "trash", role: .destructive) { confirmDelete = true }
                        } else {
                            Button("Report", systemImage: "flag") { Task { await model.report(); reported = true } }
                        }
                    } label: { Image(systemName: "ellipsis.circle") }
                    .accessibilityLabel("Memory options")
                }
            }
        }
        .task(id: env.changes.version) {
            if model == nil { model = MemoryDetailViewModel(memoryID: memoryID, env: env) }
            await model?.load()
        }
        .confirmationDialog("Delete this memory?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { Task { if await model?.delete() == true { dismiss() } } }
        } message: { Text("Its photos, comments and reactions will be removed. This can't be undone.") }
        .alert("Thanks for letting us know", isPresented: $reported) { Button("OK", role: .cancel) {} } message: {
            Text("Your report is saved. It will be sent for review once Hecho accounts are online.")
        }
    }

    @ViewBuilder
    private func page(_ model: MemoryDetailViewModel, _ m: Memory) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            // Masthead
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack {
                    Text(m.completionDate.formatted(.dateTime.weekday(.wide).month(.wide).day().year())).eyebrowStyle()
                    Spacer()
                    TagLabel(text: m.visibility.title, symbol: m.visibility.symbol)
                }
                Text(m.title).font(.display(34))
                if !m.locationName.isEmpty {
                    TagLabel(text: m.locationName, symbol: "mappin.and.ellipse", tint: Theme.Colors.accent)
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
            .padding(.top, Theme.Spacing.sm)

            Collage(media: model.media, memory: m)

            // Journal
            if !m.journalEntry.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Journal").eyebrowStyle()
                    Text(m.journalEntry)
                        .font(.hJournal)
                        .lineSpacing(6)
                        .foregroundStyle(Theme.Colors.ink)
                        .textSelection(.enabled)
                    HStack {
                        Spacer()
                        Text("— \(model.author?.firstName ?? "")")
                            .font(.handwritten(20))
                            .foregroundStyle(Theme.Colors.accent)
                    }
                }
                .padding(Theme.Spacing.lg)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Theme.Colors.surface)
                        .overlay(RuledLines().padding(.vertical, Theme.Spacing.lg).opacity(0.5))
                        .shadow(color: Theme.Colors.shadow, radius: 8, y: 3)
                )
                .overlay(alignment: .top) { WashiTape(width: 80, angle: 2).offset(y: -10) }
                .padding(.horizontal, Theme.Spacing.screen)
            }

            // People
            if let author = model.author {
                HStack(spacing: Theme.Spacing.sm) {
                    Button { router.push(.profile(author.id)) } label: { AvatarView(user: author, size: 36) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Kept by \(author.firstName)").font(.subheadline.weight(.semibold))
                        if !model.tagged.isEmpty {
                            Text("with " + ListFormatter.localizedString(byJoining: model.tagged.map(\.firstName)))
                                .font(.footnote).foregroundStyle(Theme.Colors.inkSecondary)
                        }
                    }
                    Spacer()
                    AvatarStack(users: model.tagged, size: 28)
                }
                .padding(.horizontal, Theme.Spacing.screen)
            }

            // Reactions
            HStack(spacing: 8) {
                ForEach(ReactionType.allCases) { r in
                    let mine = model.iReacted(r)
                    Button { Task { await model.toggle(r) } } label: {
                        HStack(spacing: 4) {
                            Text(r.emoji)
                            let n = model.count(r)
                            if n > 0 { Text("\(n)").font(.footnote.weight(.semibold)) }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Capsule().fill(mine ? Theme.Colors.accentSoft : Theme.Colors.surface))
                        .overlay(Capsule().strokeBorder(mine ? Theme.Colors.accent : Theme.Colors.divider, lineWidth: 1))
                    }
                    .buttonStyle(.card)
                    .accessibilityLabel("\(r.label), \(model.count(r))")
                    .accessibilityAddTraits(mine ? .isSelected : [])
                }
                Spacer()
            }
            .padding(.horizontal, Theme.Spacing.screen)
            .sensoryFeedback(.impact(weight: .light), trigger: model.reactions.count)

            CommentsSection(comments: model.comments, people: model.people, canComment: true) { text in
                await model.addComment(text)
            }
        }
        .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
    }
}

/// Polaroid collage: one hero print, the rest in a staggered pair grid.
private struct Collage: View {
    let media: [Media]
    let memory: Memory

    var body: some View {
        let items = media.isEmpty ? [Media(memoryID: memory.id, caption: memory.title)] : media
        VStack(spacing: Theme.Spacing.lg) {
            if let hero = items.first {
                Polaroid(caption: hero.caption, tilt: memory.id.tilt(2.5), aspect: 4 / 3.6) {
                    StoredImage(url: hero.mediaURL, category: memory.category, seed: hero.id)
                }
                .padding(.horizontal, Theme.Spacing.xl)
            }
            let rest = Array(items.dropFirst())
            if !rest.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 22), GridItem(.flexible(), spacing: 22)], spacing: 22) {
                    ForEach(Array(rest.enumerated()), id: \.element.id) { i, item in
                        Polaroid(caption: item.caption, tilt: item.id.tilt(5)) {
                            StoredImage(url: item.mediaURL, category: memory.category, seed: item.id)
                        }
                        .offset(y: i.isMultiple(of: 2) ? 0 : 18)
                    }
                }
                .padding(.horizontal, Theme.Spacing.screen + 6)
                .padding(.bottom, rest.count > 1 ? 18 : 0)
            }
        }
    }
}

/// Faint notebook ruling behind the journal text.
private struct RuledLines: View {
    var body: some View {
        Canvas { ctx, size in
            var y: CGFloat = 26
            while y < size.height {
                var p = Path()
                p.move(to: CGPoint(x: 16, y: y)); p.addLine(to: CGPoint(x: size.width - 16, y: y))
                ctx.stroke(p, with: .color(Theme.Palette.dustyBlue.opacity(0.35)), lineWidth: 0.5)
                y += 26
            }
        }
        .accessibilityHidden(true)
    }
}
