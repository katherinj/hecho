import SwiftUI

struct MyListsView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @State private var model: MyListsViewModel?
    @State private var showReorder = false
    @State private var pendingDelete: ListSummary?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Collections").eyebrowStyle()
                    Text("My Lists").font(.display(34))
                }
                .padding(.horizontal, Theme.Spacing.screen)
                if let model { content(model) }
            }
            .padding(.top, Theme.Spacing.xs)
            .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.md)
        }
        .paperBackground()
        .searchable(text: Binding(get: { model?.searchText ?? "" }, set: { model?.searchText = $0 }),
                    prompt: "Search your lists")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { showReorder = true } label: { Image(systemName: "arrow.up.arrow.down") }
                    .accessibilityLabel("Reorder lists")
                    .disabled((model?.summaries.count ?? 0) < 2)
                Button { router.present(.newList) } label: { Image(systemName: "plus") }
                    .accessibilityLabel("New list")
            }
        }
        .task(id: env.changes.version) {
            if model == nil { model = MyListsViewModel(env: env) }
            await model?.load()
        }
        .sheet(isPresented: $showReorder) {
            if let model { ReorderListsSheet(model: model) }
        }
        .confirmationDialog("Delete “\(pendingDelete?.list.title ?? "")”?", isPresented: Binding(
            get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible) {
            Button("Delete list", role: .destructive) {
                if let s = pendingDelete { Task { await model?.delete(s) } }
            }
        } message: { Text("This deletes the list, its experiences and their memories. It can't be undone.") }
        .alert("Hmm", isPresented: Binding(get: { model?.errorMessage != nil }, set: { if !$0 { model?.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model?.errorMessage ?? "") }
    }

    @ViewBuilder
    private func content(_ model: MyListsViewModel) -> some View {
        switch model.state {
        case .loading:
            VStack(spacing: Theme.Spacing.md) { LoadingPlaceholder(); LoadingPlaceholder() }
                .padding(.horizontal, Theme.Spacing.screen)
        case .failed(let msg):
            ErrorStateView(message: msg) { Task { await model.load() } }
        case .loaded:
            if model.summaries.isEmpty {
                EmptyStateView(symbol: "list.star", title: "No lists yet",
                               message: "Make your first bucket list — a trip, a year, a person, a dream.",
                               actionTitle: "Create a list") { router.present(.newList) }
            } else {
                if model.usedCategories.count > 1 { filters(model) }
                let items = model.filtered
                if items.isEmpty {
                    EmptyStateView(symbol: "magnifyingglass", title: "No matches",
                                   message: "Try a different search or filter.")
                }
                LazyVStack(spacing: Theme.Spacing.md) {
                    ForEach(items) { s in
                        Button { router.push(.bucketList(s.id)) } label: {
                            ListCard(summary: s, width: nil, coverHeight: 120)
                        }
                        .buttonStyle(.card)
                        .contextMenu {
                            Button("Edit", systemImage: "pencil") { router.present(.editList(s.id)) }
                                .disabled(!model.canDelete(s))
                            Button("Duplicate", systemImage: "plus.square.on.square") { Task { await model.duplicate(s) } }
                            if model.canDelete(s) {
                                Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = s }
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.screen)
            }
        }
    }

    private func filters(_ model: MyListsViewModel) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button("All") { model.categoryFilter = nil }
                    .buttonStyle(PillButtonStyle(isSelected: model.categoryFilter == nil))
                ForEach(model.usedCategories) { c in
                    Button(c.title) { model.categoryFilter = model.categoryFilter == c ? nil : c }
                        .buttonStyle(PillButtonStyle(isSelected: model.categoryFilter == c))
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
        }
    }
}

private struct ReorderListsSheet: View {
    let model: MyListsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.summaries) { s in
                    HStack(spacing: Theme.Spacing.sm) {
                        StoredImage(url: s.list.coverImageURL, category: s.list.category, seed: s.id)
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Text(s.list.title).font(.hBody)
                    }
                    .listRowBackground(Theme.Colors.surface)
                }
                .onMove { from, to in Task { await model.move(from: from, to: to) } }
            }
            .environment(\.editMode, .constant(.active))
            .scrollContentBackground(.hidden)
            .paperBackground()
            .navigationTitle("Reorder lists")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
