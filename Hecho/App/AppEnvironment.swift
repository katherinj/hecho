import Foundation
import SwiftData
import Observation

/// Composition root. Owns every service and repository and is injected into the view tree.
///
/// To move to a remote backend, construct `RemoteStore` (conforming to the repository
/// protocols) here instead of `LocalStore` — nothing in the UI needs to change.
@MainActor
@Observable
final class AppEnvironment {
    let changes: DataChangeTracker
    let session: SessionStore
    let entitlements: EntitlementService

    @ObservationIgnored let container: ModelContainer
    @ObservationIgnored let localStore: LocalStore
    @ObservationIgnored let users: UserRepository
    @ObservationIgnored let lists: BucketListRepository
    @ObservationIgnored let experiences: ExperienceRepository
    @ObservationIgnored let memories: MemoryRepository
    @ObservationIgnored let social: SocialRepository
    @ObservationIgnored let events: EventRepository
    @ObservationIgnored let media: MediaStorageService
    @ObservationIgnored let ai: AIService
    @ObservationIgnored let notifications: NotificationService

    init(container: ModelContainer, defaults: UserDefaults = .standard, ai: AIService = MockAIService()) {
        let changes = DataChangeTracker()
        let store = LocalStore(container: container, changes: changes)
        self.container = container
        self.changes = changes
        self.localStore = store
        self.users = store
        self.lists = store
        self.experiences = store
        self.memories = store
        self.social = store
        self.events = store
        self.media = LocalMediaStore()
        self.ai = ai
        self.notifications = LocalNotificationService()
        self.entitlements = EntitlementService(defaults: defaults)
        self.session = SessionStore(auth: LocalAuthService(defaults: defaults), users: store, defaults: defaults)
    }

    static func live() -> AppEnvironment {
        do {
            return AppEnvironment(container: try HechoSchema.makeContainer())
        } catch {
            // A corrupt store shouldn't brick the app; fall back to memory and log.
            print("⚠️ Persistent store failed to load: \(error). Using in-memory store.")
            return AppEnvironment(container: try! HechoSchema.makeContainer(inMemory: true))
        }
    }

    /// In-memory environment seeded with sample data — for SwiftUI previews and tests.
    static func preview(onboarded: Bool = true) -> AppEnvironment {
        let defaults = UserDefaults(suiteName: "preview-\(UUID().uuidString)")!
        let env = AppEnvironment(container: try! HechoSchema.makeContainer(inMemory: true),
                                 defaults: defaults, ai: MockAIService(latency: .milliseconds(200)))
        if onboarded {
            let me = SampleData.defaultMe
            try? SampleData.seed(into: env.localStore, me: me)
            LocalAuthService(defaults: defaults).setCurrentUser(me.id)
            env.session.hasCompletedOnboarding = true
        }
        return env
    }

    /// Wipes all local data and returns to onboarding.
    func resetEverything() throws {
        try localStore.eraseAll()
        session.signOut()
    }
}
