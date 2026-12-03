import SwiftUI
import SwiftData

@main
struct HechoApp: App {
    @State private var env = AppEnvironment.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(env)
        }
        .modelContainer(env.container)
    }
}

/// Chooses between onboarding and the main app.
struct RootView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        Group {
            if env.session.isRestoring {
                PaperBackground()
            } else if env.session.hasCompletedOnboarding && env.session.currentUser != nil {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingFlow()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: env.session.hasCompletedOnboarding)
        .task { await env.session.restore() }
        .tint(Theme.Colors.accent)
    }
}
