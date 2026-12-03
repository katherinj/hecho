import SwiftUI
import PhotosUI
import MapKit

/// Create or edit an experience.
struct ExperienceEditorView: View {
    let experienceID: UUID?
    let preselectedListID: UUID?
    let suggestion: ExperienceSuggestion?

    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var model: ExperienceEditorViewModel?
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Group {
                if let model { form(model) } else { ProgressView() }
            }
            .paperBackground()
            .navigationTitle(experienceID == nil ? "New experience" : "Edit experience")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(experienceID == nil ? "Add" : "Save") {
                        Task {
                            if let saved = await model?.save() {
                                dismiss()
                                if experienceID == nil, preselectedListID == nil {
                                    router.push(.experience(saved.id))
                                }
                            }
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(!(model?.canSave ?? false))
                }
            }
        }
        .task {
            if model == nil {
                model = ExperienceEditorViewModel(env: env, experienceID: experienceID,
                                                  preselectedListID: preselectedListID, suggestion: suggestion)
                await model?.load()
            }
        }
        .onChange(of: photoItem) { _, item in Task { await model?.loadPhoto(item) } }
    }

    private func form(_ model: ExperienceEditorViewModel) -> some View {
        @Bindable var model = model
        let coverURL = model.coverURL, coverCategory = model.category, loadingPhoto = model.isLoadingPhoto
        let coverSeed = experienceID ?? suggestion?.id ?? UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        return ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                if model.editableLists.isEmpty {
                    EmptyStateView(symbol: "list.star", title: "You'll need a list first",
                                   message: "Experiences live inside bucket lists.",
                                   actionTitle: "Create a list") {
                        dismiss()
                        Task { try? await Task.sleep(for: .milliseconds(450)); router.present(.newList) }
                    }
                } else {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        StoredImage(url: coverURL, category: coverCategory, seed: coverSeed)
                            .frame(height: 150)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                            .overlay(alignment: .bottomTrailing) {
                                Label(coverURL == nil ? "Add photo" : "Change photo", systemImage: "photo")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Capsule().fill(Theme.Palette.paperWhite.opacity(0.92)))
                                    .foregroundStyle(Theme.Colors.ink)
                                    .padding(10)
                            }
                            .overlay { if loadingPhoto { ProgressView() } }
                    }
                    .accessibilityLabel("Choose a cover photo")

                    LabeledField(label: "What do you want to do?") {
                        TextField("e.g. Run a half marathon", text: $model.title, axis: .vertical).lineLimit(1...3)
                    }
                    LabeledField(label: "Description") {
                        TextField("Why it matters, what it looks like…", text: $model.description, axis: .vertical).lineLimit(2...5)
                    }

                    LabeledField(label: "List") {
                        Picker("List", selection: $model.listID) {
                            ForEach(model.editableLists) { Text($0.title).tag(Optional($0.id)) }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .labelsHidden()
                    }
                    .onChange(of: model.listID) { Task { await model.loadMembers() } }

                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text("Category").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ExperienceCategory.allCases) { c in
                                    CategoryChip(category: c, isSelected: model.category == c) { model.category = c }
                                }
                            }
                        }
                    }

                    LocationField(model: model)

                    VStack(spacing: Theme.Spacing.sm) {
                        Toggle("Set a target date", isOn: $model.hasTargetDate.animation())
                            .font(.hHeadline)
                        if model.hasTargetDate {
                            DatePicker("Target date", selection: $model.targetDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                        }
                    }
                    .tint(Theme.Colors.accent)
                    .scrapCard()

                    LabeledField(label: "Estimated budget (optional)") {
                        HStack {
                            Text(Locale.current.currencySymbol ?? "$").foregroundStyle(Theme.Colors.inkTertiary)
                            TextField("0", text: $model.budgetText).keyboardType(.decimalPad)
                        }
                    }

                    if !model.listMembers.isEmpty {
                        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                            Text("Who's coming?").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                            FlowLayout(spacing: 8, lineSpacing: 8) {
                                ForEach(model.listMembers) { user in
                                    let on = model.participantIDs.contains(user.id)
                                    Button {
                                        if on { model.participantIDs.remove(user.id) } else { model.participantIDs.insert(user.id) }
                                    } label: {
                                        HStack(spacing: 6) {
                                            AvatarView(user: user, size: 24)
                                            Text(user.firstName)
                                        }
                                    }
                                    .buttonStyle(PillButtonStyle(isSelected: on))
                                    .accessibilityAddTraits(on ? .isSelected : [])
                                }
                            }
                        }
                    }

                    LabeledField(label: "Notes") {
                        TextField("Things to book, pack or remember", text: $model.notes, axis: .vertical).lineLimit(2...6)
                    }
                }
            }
            .padding(Theme.Spacing.screen)
        }
        .scrollDismissesKeyboard(.interactively)
        .alert("Hmm", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model.errorMessage ?? "") }
    }
}

/// Location search with MapKit autocomplete.
private struct LocationField: View {
    @Bindable var model: ExperienceEditorViewModel

    var body: some View {
        @Bindable var search = model.location
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            if let place = model.place {
                LabeledField(label: "Location") {
                    HStack {
                        Image(systemName: "mappin.circle.fill").foregroundStyle(Theme.Colors.accent)
                        Text(place.name).lineLimit(1)
                        Spacer()
                        Button { model.place = nil } label: { Image(systemName: "xmark.circle.fill") }
                            .foregroundStyle(Theme.Colors.inkTertiary)
                            .accessibilityLabel("Remove location")
                    }
                }
            } else {
                LabeledField(label: "Location") {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.Colors.inkTertiary)
                        TextField("Search a place", text: $search.query)
                            .autocorrectionDisabled()
                        if model.location.isResolving { ProgressView() }
                    }
                }
                if !model.location.results.isEmpty && !model.location.query.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(model.location.results, id: \.self) { r in
                            Button { Task { await model.choose(r) } } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.title).font(.subheadline).foregroundStyle(Theme.Colors.ink)
                                    if !r.subtitle.isEmpty {
                                        Text(r.subtitle).font(.caption).foregroundStyle(Theme.Colors.inkSecondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Divider()
                        }
                    }
                    .scrapCard(radius: Theme.Radius.md, padding: Theme.Spacing.sm)
                }
            }
        }
    }
}
