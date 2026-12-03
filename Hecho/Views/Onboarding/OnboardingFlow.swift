import SwiftUI

struct OnboardingFlow: View {
    @Environment(AppEnvironment.self) private var env
    @State private var model: OnboardingViewModel?

    var body: some View {
        ZStack {
            PaperBackground()
            if let model {
                OnboardingContent(model: model)
            }
        }
        .onAppear { if model == nil { model = OnboardingViewModel(env: env) } }
    }
}

private struct OnboardingContent: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Group {
                switch model.step {
                case .welcome: WelcomePage()
                case .purpose: PurposePage()
                case .interests: InterestsPage(selection: $model.interests)
                case .profile: ProfileSetupPage(model: model)
                case .invite: InvitePage(model: model)
                }
            }
            .frame(maxHeight: .infinity)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .id(model.step)

            bottomBar
        }
        .animation(Theme.Motion.gentle, value: model.step)
        .alert("Hmm", isPresented: Binding(get: { model.errorMessage != nil },
                                           set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model.errorMessage ?? "") }
    }

    private var topBar: some View {
        HStack {
            if model.step != .welcome {
                Button { model.back() } label: {
                    Image(systemName: "chevron.left").font(.headline)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Back")
            }
            Spacer()
            if model.step != .invite {
                Button("Skip") { Task { await model.finish(skipping: true) } }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.Colors.inkSecondary)
                    .frame(height: 44)
                    .accessibilityHint("Skips setup and opens an example scrapbook")
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .frame(height: 52)
        .foregroundStyle(Theme.Colors.ink)
    }

    private var bottomBar: some View {
        VStack(spacing: Theme.Spacing.md) {
            PageDots(count: OnboardingViewModel.Step.allCases.count, index: model.step.rawValue)
            Button {
                if model.step == .invite { Task { await model.finish() } } else { model.next() }
            } label: {
                if model.isFinishing { ProgressView().tint(.white) } else { Text(primaryTitle) }
            }
            .buttonStyle(.primary)
            .disabled(!canContinue || model.isFinishing)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.md)
    }

    private var primaryTitle: String {
        switch model.step {
        case .welcome: "Begin"
        case .purpose: "I'm in"
        case .interests: model.interests.isEmpty ? "Skip for now" : "Continue"
        case .profile: "Continue"
        case .invite: "Open my scrapbook"
        }
    }

    private var canContinue: Bool {
        model.step != .profile || model.canContinueFromProfile
    }
}

private struct PageDots: View {
    var count: Int
    var index: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? Theme.Colors.accent : Theme.Colors.ink.opacity(0.15))
                    .frame(width: i == index ? 18 : 6, height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Step \(index + 1) of \(count)")
    }
}
