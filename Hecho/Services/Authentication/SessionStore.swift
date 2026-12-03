import Foundation
import Observation

/// The signed-in user and onboarding state, observed by the whole app.
@MainActor
@Observable
final class SessionStore {
    private(set) var currentUser: User?
    private(set) var isRestoring = true
    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Self.onboardingKey) }
    }

    @ObservationIgnored private let auth: AuthService
    @ObservationIgnored private let users: UserRepository
    @ObservationIgnored private let defaults: UserDefaults
    private static let onboardingKey = "session.hasCompletedOnboarding"

    init(auth: AuthService, users: UserRepository, defaults: UserDefaults = .standard) {
        self.auth = auth
        self.users = users
        self.defaults = defaults
        self.hasCompletedOnboarding = defaults.bool(forKey: Self.onboardingKey)
    }

    /// The current user's ID. Only valid after onboarding.
    var userID: UUID { currentUser?.id ?? UUID() }

    func restore() async {
        defer { isRestoring = false }
        guard let id = auth.currentUserID else {
            hasCompletedOnboarding = false
            return
        }
        currentUser = try? await users.user(id: id)
        if currentUser == nil { hasCompletedOnboarding = false }
    }

    /// Creates the local account at the end of onboarding.
    func signUp(_ user: User) async throws {
        try await users.save(user)
        auth.setCurrentUser(user.id)
        currentUser = user
    }

    func refresh() async {
        guard let id = currentUser?.id else { return }
        if let fresh = try? await users.user(id: id) { currentUser = fresh }
    }

    func update(_ user: User) async throws {
        try await users.save(user)
        currentUser = user
    }

    func signOut() {
        auth.signOut()
        currentUser = nil
        hasCompletedOnboarding = false
    }
}
