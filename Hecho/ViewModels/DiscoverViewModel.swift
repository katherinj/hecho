import Foundation
import Observation

@MainActor
@Observable
final class DiscoverViewModel {
    enum LoadState: Equatable { case loading, loaded, failed(String) }
    private(set) var state: LoadState = .loading
    private(set) var lists: [ListSummary] = []
    private(set) var people: [User] = []
    private(set) var owners: [UUID: User] = [:]
    var query = ""
    var category: ExperienceCategory?
    var errorMessage: String?

    private let env: AppEnvironment
    init(env: AppEnvironment) { self.env = env }

    var me: UUID { env.session.userID }

    func load() async {
        do {
            let blocked = try await env.users.blockedUserIDs(for: me)
            let publicLists = try await env.lists.publicLists().filter { $0.ownerID != me && !blocked.contains($0.ownerID) }
            lists = try await env.summaries(for: publicLists)
            owners = try await env.usersByID(publicLists.map(\.ownerID))
            people = try await env.users.allUsers().filter { $0.id != me && !blocked.contains($0.id) }
            state = .loaded
        } catch { state = .failed(error.localizedDescription) }
    }

    private func matches(_ text: String) -> Bool {
        query.isEmpty || text.localizedCaseInsensitiveContains(query)
    }

    var filteredLists: [ListSummary] {
        lists.filter { (category == nil || $0.list.category == category) && (matches($0.list.title) || matches($0.list.description)) }
            .sorted { $0.total > $1.total }
    }

    var trending: [ExperienceSuggestion] {
        SuggestionCatalog.all.filter {
            (category == nil || $0.category == category) && (matches($0.title) || matches($0.locationName) || matches($0.detail))
        }
    }

    var filteredPeople: [User] {
        people.filter { matches($0.displayName) || matches($0.username) || matches($0.location) }
    }

    /// Curated collections grouped from the catalog.
    var collections: [(title: String, subtitle: String, category: ExperienceCategory)] {
        [("Once-in-a-lifetime trips", "Big skies and far places", .travel),
         ("Weekend adventures", "Brave, but back by Monday", .adventure),
         ("Taste the world", "Markets, kitchens, tables", .food),
         ("Wild places", "Mountains, lights and quiet", .nature)]
    }

    func isFollowing(_ user: User) -> Bool { user.followers.contains(me) }

    func toggleFollow(_ user: User) async {
        do {
            if isFollowing(user) { try await env.users.unfollow(user.id, by: me) }
            else { try await env.users.follow(user.id, by: me) }
            await env.session.refresh()
        } catch { errorMessage = error.localizedDescription }
    }
}
