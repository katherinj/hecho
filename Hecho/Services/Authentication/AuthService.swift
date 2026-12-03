import Foundation

/// Identifies the signed-in user.
///
/// Local implementation: a single on-device account created during onboarding.
/// Remote implementation: Sign in with Apple → backend issues a session token (stored in the
/// Keychain) → `currentUserID` comes from the backend's `/me` endpoint.
@MainActor
protocol AuthService: AnyObject {
    var currentUserID: UUID? { get }
    func setCurrentUser(_ id: UUID)
    func signOut()
}

@MainActor
final class LocalAuthService: AuthService {
    private let defaults: UserDefaults
    private let key = "auth.currentUserID"

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var currentUserID: UUID? {
        defaults.string(forKey: key).flatMap(UUID.init(uuidString:))
    }

    func setCurrentUser(_ id: UUID) { defaults.set(id.uuidString, forKey: key) }
    func signOut() { defaults.removeObject(forKey: key) }
}
