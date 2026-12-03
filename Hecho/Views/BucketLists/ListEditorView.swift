import SwiftUI
import PhotosUI

/// Create (`listID == nil`) or edit a bucket list.
struct ListEditorView: View {
    let listID: UUID?
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var category: ExperienceCategory = .travel
    @State private var visibility: Visibility = .private
    @State private var coverURL: URL?
    @State private var photoItem: PhotosPickerItem?
    @State private var existing: BucketList?
    @State private var isSaving = false
    @State private var isLoadingPhoto = false
    @State private var error: String?
    @FocusState private var titleFocused: Bool

    private let ideas = ["My Travel Bucket List", "Things to Do With Friends", "Couples Bucket List",
                         "2027 Goals", "Food Experiences", "Personal Challenges"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    coverPicker
                    LabeledField(label: "Title") {
                        TextField("Name your list", text: $title).focused($titleFocused)
                    }
                    if listID == nil && title.isEmpty {
                        FlowLayout(spacing: 6, lineSpacing: 6) {
                            ForEach(ideas, id: \.self) { idea in
                                Button(idea) { title = idea }.buttonStyle(PillButtonStyle())
                            }
                        }
                    }
                    LabeledField(label: "Description (optional)") {
                        TextField("What's this list about?", text: $description, axis: .vertical).lineLimit(2...4)
                    }
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text("Category").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                        FlowLayout(spacing: 8, lineSpacing: 8) {
                            ForEach(ExperienceCategory.allCases) { c in
                                CategoryChip(category: c, isSelected: category == c) { category = c }
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text("Who can see it").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                        Picker("Visibility", selection: $visibility) {
                            ForEach(Visibility.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .padding(Theme.Spacing.screen)
            }
            .scrollDismissesKeyboard(.interactively)
            .paperBackground()
            .navigationTitle(listID == nil ? "New list" : "Edit list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(listID == nil ? "Create" : "Save") { Task { await save() } }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || isSaving || isLoadingPhoto)
                }
            }
            .task { await loadExisting() }
            .onChange(of: photoItem) { _, item in Task { await loadPhoto(item) } }
            .alert("Couldn't save", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private var coverPicker: some View {
        PhotosPicker(selection: $photoItem, matching: .images) {
            StoredImage(url: coverURL, category: category, seed: existing?.id ?? listSeed)
                .frame(height: 170)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                .overlay(alignment: .bottomTrailing) {
                    Label(coverURL == nil ? "Add cover" : "Change cover", systemImage: "photo")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(Theme.Palette.paperWhite.opacity(0.92)))
                        .foregroundStyle(Theme.Colors.ink)
                        .padding(10)
                }
                .overlay { if isLoadingPhoto { ProgressView() } }
        }
        .accessibilityLabel("Choose cover photo")
    }

    @State private var listSeed = UUID()

    private func loadExisting() async {
        guard let listID, existing == nil, let list = try? await env.lists.list(id: listID) else {
            if listID == nil { titleFocused = true }
            return
        }
        existing = list
        title = list.title; description = list.description; category = list.category
        visibility = list.visibility; coverURL = list.coverImageURL
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            coverURL = try await env.media.storeImage(data)
        } catch { self.error = error.localizedDescription }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        var list = existing ?? BucketList(id: listSeed, title: "", category: category, ownerID: env.session.userID, sortIndex: -1)
        list.title = title.trimmingCharacters(in: .whitespaces)
        list.description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        list.category = category
        list.visibility = visibility
        list.coverImageURL = coverURL
        do {
            try await env.lists.save(list)
            dismiss()
            if existing == nil {
                router.selectedTab = .lists
                router.push(.bucketList(list.id))
            }
        } catch { self.error = error.localizedDescription }
    }
}
