import SwiftUI

/// The "Hecho!" moment: shown when someone checks off an experience, or adds a memory to one
/// that's already done. Completes the experience and optionally starts a scrapbook memory.
struct CompleteExperienceView: View {
    let experienceID: UUID

    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: CompleteExperienceViewModel?
    @State private var stamped = false
    @State private var celebrate = 0

    var body: some View {
        NavigationStack {
            Group {
                if let model {
                    switch model.state {
                    case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                    case .missing:
                        EmptyStateView(symbol: "questionmark.square.dashed", title: "Not found",
                                       message: "This experience may have been deleted.")
                    case .notAllowed:
                        EmptyStateView(symbol: "lock", title: "View only",
                                       message: "Only the list's owner and editors can check experiences off.")
                    case .failed(let m):
                        ErrorStateView(message: m) { Task { await model.load() } }
                    case .ready:
                        if let e = model.experience { content(model, e) }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .paperBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Not yet") { dismiss() } }
            }
        }
        .tint(Theme.Colors.accent)
        .interactiveDismissDisabled(model?.isSaving ?? false)
        .sensoryFeedback(.success, trigger: celebrate)
        .task {
            if model == nil {
                let m = CompleteExperienceViewModel(experienceID: experienceID, env: env)
                model = m
                await m.load()
                if m.state == .ready {
                    try? await Task.sleep(for: .milliseconds(250))
                    withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.38, dampingFraction: 0.55)) {
                        stamped = true
                    }
                    if !m.isAddingMemoryOnly { celebrate += 1 }
                }
            }
        }
        .alert("Hmm", isPresented: Binding(get: { model?.errorMessage != nil },
                                           set: { if !$0 { model?.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model?.errorMessage ?? "") }
    }

    // MARK: - Content

    private func content(_ model: CompleteExperienceViewModel, _ e: Experience) -> some View {
        @Bindable var model = model
        return ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                hero(model, e)

                LabeledField(label: "When did it happen?") {
                    DatePicker("Completion date", selection: $model.completionDate,
                               in: ...model.latestAllowedDate, displayedComponents: .date)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    LabeledField(label: "Where") {
                        HStack(spacing: 8) {
                            Image(systemName: "mappin").foregroundStyle(Theme.Colors.accent)
                            TextField("Add a place", text: $model.locationName)
                                .textInputAutocapitalization(.words)
                        }
                    }
                    if model.hasCoordinate && model.locationName == e.locationName {
                        Toggle(isOn: $model.pinOnMap) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Pin it on my map").font(.subheadline.weight(.medium))
                                Text("Only you see the exact spot unless you share memory locations in Settings.")
                                    .font(.caption).foregroundStyle(Theme.Colors.inkSecondary)
                            }
                        }
                        .tint(Theme.Colors.accent)
                        .padding(.horizontal, 4)
                    }
                }

                if !model.companions.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text("Who was there?").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                        FlowLayout(spacing: 8, lineSpacing: 8) {
                            ForEach(model.companions) { user in
                                let on = model.taggedIDs.contains(user.id)
                                Button {
                                    if on { model.taggedIDs.remove(user.id) } else { model.taggedIDs.insert(user.id) }
                                } label: {
                                    HStack(spacing: 6) {
                                        AvatarView(user: user, size: 24)
                                        Text(user.firstName)
                                    }
                                }
                                .buttonStyle(PillButtonStyle(isSelected: on))
                                .accessibilityLabel(user.firstName)
                                .accessibilityAddTraits(on ? .isSelected : [])
                            }
                        }
                    }
                }

                LabeledField(label: "A few words to remember it by") {
                    TextField("What made it special?", text: $model.note, axis: .vertical)
                        .font(.hJournal)
                        .lineLimit(3...8)
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Who can see this memory").font(.footnote.weight(.medium)).foregroundStyle(Theme.Colors.inkSecondary)
                    HStack(spacing: 8) {
                        ForEach(Visibility.allCases) { v in
                            Button { model.visibility = v } label: {
                                Label(v.title, systemImage: v.symbol)
                            }
                            .buttonStyle(PillButtonStyle(isSelected: model.visibility == v))
                            .accessibilityAddTraits(model.visibility == v ? .isSelected : [])
                        }
                    }
                }

                actions(model)
            }
            .padding(Theme.Spacing.screen)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func hero(_ model: CompleteExperienceViewModel, _ e: Experience) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            Polaroid(caption: e.title, tilt: -3) {
                StoredImage(url: e.coverImageURL, category: e.category, seed: e.id)
            }
            .frame(width: 210)
            .overlay(alignment: .topTrailing) {
                CompletedStamp(size: 92, date: stamped ? model.completionDate : nil)
                    .background(Circle().fill(Theme.Colors.background.opacity(0.55)))
                    .scaleEffect(stamped ? 1 : 2.2)
                    .opacity(stamped ? 1 : 0)
                    .offset(x: 36, y: -22)
                    .accessibilityHidden(!stamped)
            }
            .padding(.top, Theme.Spacing.sm)

            VStack(spacing: 4) {
                Text(model.isAddingMemoryOnly ? "Add it to your scrapbook" : "You did it!")
                    .font(.display(30))
                    .multilineTextAlignment(.center)
                if let list = model.list {
                    Text(model.isAddingMemoryOnly ? "From \(list.title)" : "Checking it off \(list.title)")
                        .font(.handwritten(19))
                        .foregroundStyle(Theme.Colors.inkSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
    }

    private func actions(_ model: CompleteExperienceViewModel) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Button { Task { await finish(model, saveMemory: true) } } label: {
                HStack {
                    if model.isSaving { ProgressView().tint(Theme.Palette.paperWhite) }
                    Label("Save to my scrapbook", systemImage: "book.closed")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.primary)

            if !model.isAddingMemoryOnly {
                Button("Just check it off") { Task { await finish(model, saveMemory: false) } }
                    .buttonStyle(.secondary)
            }
        }
        .disabled(model.isSaving)
        .padding(.top, Theme.Spacing.sm)
    }

    private func finish(_ model: CompleteExperienceViewModel, saveMemory: Bool) async {
        guard let outcome = await model.finish(saveMemory: saveMemory) else { return }
        dismiss()
        if case .memory(let id) = outcome {
            // Let the sheet finish dismissing before pushing the new page.
            try? await Task.sleep(for: .milliseconds(450))
            router.push(.memory(id))
        }
    }
}
