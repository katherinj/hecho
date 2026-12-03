import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var draft: User?
    @State private var photoItem: PhotosPickerItem?
    @State private var isSaving = false
    @State private var isLoadingPhoto = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Group {
                if let draft = Binding($draft) {
                    form(draft)
                } else {
                    ProgressView()
                }
            }
            .paperBackground()
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(!isValid || isSaving)
                        .fontWeight(.semibold)
                }
            }
            .onAppear { if draft == nil { draft = env.session.currentUser } }
            .onChange(of: photoItem) { _, item in Task { await loadPhoto(item) } }
            .alert("Couldn't save", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private var usernameError: String? {
        guard let name = draft?.username else { return nil }
        return name.wholeMatch(of: OnboardingViewModel.usernameRule) == nil
            ? "3–24 characters: lowercase letters, numbers, dots or underscores." : nil
    }

    private var isValid: Bool {
        guard let draft else { return false }
        return !draft.displayName.trimmingCharacters(in: .whitespaces).isEmpty && usernameError == nil
    }

    private func form(_ draft: Binding<User>) -> some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    VStack(spacing: Theme.Spacing.xs) {
                        AvatarView(user: draft.wrappedValue, size: 104, ring: Theme.Colors.surface)
                            .printShadow()
                            .overlay { if isLoadingPhoto { ProgressView() } }
                        Text("Change photo").font(.subheadline.weight(.medium)).foregroundStyle(Theme.Colors.accent)
                    }
                }
                .accessibilityLabel("Change profile photo")

                LabeledField(label: "Name") { TextField("Your name", text: draft.displayName) }
                LabeledField(label: "Username", error: usernameError) {
                    HStack(spacing: 2) {
                        Text("@").foregroundStyle(Theme.Colors.inkTertiary)
                        TextField("username", text: draft.username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                LabeledField(label: "Bio") {
                    TextField("A line about you", text: draft.biography, axis: .vertical).lineLimit(2...5)
                }
                LabeledField(label: "Home base") { TextField("City, Country", text: draft.location) }

                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Interests").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(ExperienceCategory.allCases) { cat in
                            CategoryChip(category: cat, isSelected: draft.wrappedValue.interests.contains(cat)) {
                                if let i = draft.wrappedValue.interests.firstIndex(of: cat) {
                                    draft.wrappedValue.interests.remove(at: i)
                                } else {
                                    draft.wrappedValue.interests.append(cat)
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Theme.Spacing.screen)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            draft?.profileImageURL = try await env.media.storeImage(data)
        } catch { self.error = error.localizedDescription }
    }

    private func save() async {
        guard var draft else { return }
        isSaving = true
        defer { isSaving = false }
        draft.displayName = draft.displayName.trimmingCharacters(in: .whitespaces)
        draft.biography = draft.biography.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await env.session.update(draft)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
