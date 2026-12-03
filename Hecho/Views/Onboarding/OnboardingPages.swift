import SwiftUI
import PhotosUI

// MARK: 1. Welcome

struct WelcomePage: View {
    @State private var appeared = false
    private let seeds = (0..<3).map { _ in UUID() }

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer(minLength: 0)
            ZStack {
                polaroid(.nature, seeds[0], "northern lights", tilt: -10, x: -78, y: 16)
                polaroid(.food, seeds[1], "pasta in Siena", tilt: 9, x: 82, y: 26)
                polaroid(.travel, seeds[2], "finally, Kyoto", tilt: -2, x: 0, y: -10)
                WashiTape(width: 64, angle: -4).offset(y: -112)
            }
            .frame(height: 260)

            VStack(spacing: Theme.Spacing.sm) {
                Text("hecho")
                    .font(.display(54, weight: .bold))
                    .foregroundStyle(Theme.Colors.ink)
                    .accessibilityLabel("Hecho")
                Text("Collect moments, not things.")
                    .font(.handwritten(24, relativeTo: .title3))
                    .foregroundStyle(Theme.Colors.accent)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .onAppear { withAnimation(Theme.Motion.gentle.delay(0.1)) { appeared = true } }
    }

    private func polaroid(_ cat: ExperienceCategory, _ seed: UUID, _ caption: String,
                          tilt: Double, x: CGFloat, y: CGFloat) -> some View {
        Polaroid(caption: caption, tilt: appeared ? tilt : 0) {
            ArtworkView(category: cat, seed: seed)
        }
        .frame(width: 150)
        .offset(x: appeared ? x : 0, y: appeared ? y : 40)
        .opacity(appeared ? 1 : 0)
    }
}

// MARK: 2. Purpose

struct PurposePage: View {
    private let rows: [(String, String, String)] = [
        ("sparkles", "Dream it", "Make lists of everything you want to do — alone, or with the people you love."),
        ("checkmark.seal", "Do it", "Plan dates, set reminders, and mark it hecho when it happens."),
        ("book.closed", "Keep it", "Turn each experience into a scrapbook page with photos and a journal entry."),
        ("person.2", "Share it", "Collaborate on lists and get inspired by what others are collecting."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("A scrapbook for the life you're living").eyebrowStyle()
                    Text("Less someday.\nMore remember when.")
                        .font(.display(32))
                        .foregroundStyle(Theme.Colors.ink)
                }
                .padding(.top, Theme.Spacing.lg)

                ForEach(rows, id: \.1) { symbol, title, text in
                    HStack(alignment: .top, spacing: Theme.Spacing.md) {
                        Image(systemName: symbol)
                            .font(.title3)
                            .foregroundStyle(Theme.Colors.accent)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Theme.Colors.surfaceMuted))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title).font(.hTitle3)
                            Text(text).font(.hCallout).foregroundStyle(Theme.Colors.inkSecondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

// MARK: 3. Interests

struct InterestsPage: View {
    @Binding var selection: Set<ExperienceCategory>

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Step 1 of 3").eyebrowStyle()
                    Text("What fills your cup?")
                        .font(.display(32))
                    Text("Pick a few. We'll use them to suggest experiences you might love.")
                        .font(.hCallout)
                        .foregroundStyle(Theme.Colors.inkSecondary)
                }
                .padding(.top, Theme.Spacing.lg)

                FlowLayout(spacing: 10, lineSpacing: 10) {
                    ForEach(ExperienceCategory.allCases) { cat in
                        CategoryChip(category: cat, isSelected: selection.contains(cat)) {
                            withAnimation(Theme.Motion.snappy) {
                                if selection.contains(cat) { selection.remove(cat) } else { selection.insert(cat) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
    }
}

// MARK: 4. Profile

struct ProfileSetupPage: View {
    @Bindable var model: OnboardingViewModel
    @FocusState private var focus: Field?
    enum Field { case name, username, bio }

    var body: some View {
        let previewUser = model.previewUser, loadingPhoto = model.isLoadingPhoto
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Step 2 of 3").eyebrowStyle()
                    Text("Make it yours").font(.display(32))
                }
                .padding(.top, Theme.Spacing.lg)

                HStack {
                    Spacer()
                    PhotosPicker(selection: $model.photoItem, matching: .images) {
                        ZStack(alignment: .bottomTrailing) {
                            AvatarView(user: previewUser, size: 104, ring: Theme.Colors.surface)
                                .printShadow()
                                .overlay { if loadingPhoto { ProgressView() } }
                            Image(systemName: "camera.fill")
                                .font(.footnote)
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(Theme.Colors.accent))
                        }
                    }
                    .accessibilityLabel("Choose profile photo")
                    Spacer()
                }

                VStack(spacing: Theme.Spacing.md) {
                    LabeledField(label: "Your name") {
                        TextField("e.g. Alex Rivera", text: $model.displayName)
                            .textContentType(.name)
                            .focused($focus, equals: .name)
                            .submitLabel(.next)
                            .onSubmit { model.suggestUsername(); focus = .username }
                    }
                    LabeledField(label: "Username", error: model.usernameError) {
                        HStack(spacing: 2) {
                            Text("@").foregroundStyle(Theme.Colors.inkTertiary)
                            TextField("username", text: $model.username)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .textContentType(.username)
                                .focused($focus, equals: .username)
                                .submitLabel(.next)
                                .onSubmit { focus = .bio }
                        }
                    }
                    LabeledField(label: "A line about you (optional)") {
                        TextField("Currently dreaming about…", text: $model.biography, axis: .vertical)
                            .lineLimit(2...4)
                            .focused($focus, equals: .bio)
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: focus) { old, _ in if old == .name { model.suggestUsername() } }
    }
}

/// Paper-card text field with a small label above.
struct LabeledField<Content: View>: View {
    var label: String
    var error: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.Colors.inkSecondary)
            content()
                .font(.hBody)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).fill(Theme.Colors.surface))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .strokeBorder(error == nil ? Theme.Colors.divider : Theme.Colors.destructive, lineWidth: 1))
            if let error {
                Text(error).font(.caption).foregroundStyle(Theme.Colors.destructive)
            }
        }
    }
}

// MARK: 5. Invite

struct InvitePage: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Step 3 of 3").eyebrowStyle()
                    Text("Better together").font(.display(32))
                    Text("The best memories have more than one person in them. Invite a friend, partner or family member to start a list with you.")
                        .font(.hCallout)
                        .foregroundStyle(Theme.Colors.inkSecondary)
                }
                .padding(.top, Theme.Spacing.lg)

                ZStack {
                    Polaroid(caption: "us, someday", tilt: -4) {
                        ArtworkView(category: .relationships, seed: model.previewUser.id)
                    }
                    .frame(width: 170)
                    WashiTape(color: Theme.Palette.sage.opacity(0.6), width: 60, angle: 8)
                        .offset(x: 50, y: -100)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.Spacing.sm)

                ShareLink(item: model.inviteMessage) {
                    Label("Invite friends", systemImage: "paperplane")
                }
                .buttonStyle(.secondary)

                Toggle(isOn: $model.includeSampleContent) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Start with example lists").font(.hHeadline)
                        Text("Fill your scrapbook with sample lists, memories and demo friends so you can explore. You can clear them in Settings.")
                            .font(.footnote)
                            .foregroundStyle(Theme.Colors.inkSecondary)
                    }
                }
                .tint(Theme.Colors.accent)
                .scrapCard()
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
    }
}
