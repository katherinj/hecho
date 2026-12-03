import Foundation
import Observation

struct Achievement: Identifiable, Hashable {
    var id: String
    var title: String
    var detail: String
    var symbol: String
    var unlocked: Bool
}

@MainActor
@Observable
final class ProfileViewModel {
    enum LoadState: Equatable { case loading, loaded, failed(String), unavailable(String) }

    private(set) var state: LoadState = .loading
    private(set) var user: User?
    private(set) var lists: [ListSummary] = []
    private(set) var memories: [MemorySummary] = []
    private(set) var completedCount = 0
    private(set) var placesCount = 0
    private(set) var isBlocked = false
    var errorMessage: String?

    let requestedID: UUID?
    private let env: AppEnvironment

    init(userID: UUID?, env: AppEnvironment) {
        self.requestedID = userID
        self.env = env
    }

    var viewerID: UUID { env.session.userID }
    var isMe: Bool { user?.id == viewerID }
    var isFollowing: Bool { user.map { $0.followers.contains(viewerID) } ?? false }

    /// Precise memory locations are only shown for your own profile, or if the owner opted in.
    var showsMap: Bool { isMe || (user?.shareMemoryLocations ?? false) }

    func load() async {
        let id = requestedID ?? viewerID
        do {
            guard let user = try await env.users.user(id: id) else {
                state = .unavailable("This profile doesn't exist anymore.")
                return
            }
            self.user = user
            let blocked = try await env.users.blockedUserIDs(for: viewerID)
            isBlocked = blocked.contains(id)

            let canSeeContent = isMe || !user.isPrivateProfile || user.followers.contains(viewerID)
            guard canSeeContent, !isBlocked else {
                lists = []; memories = []
                state = .loaded
                return
            }

            var memberLists = try await env.lists.lists(forMember: id)
            if !isMe { memberLists = memberLists.filter { $0.visibility == .public && $0.ownerID == id } }
            lists = try await env.summaries(for: memberLists)

            let visible = try await env.visibleMemories(of: id, viewer: viewerID)
            memories = try await env.memorySummaries(visible)
            completedCount = isMe ? lists.reduce(0) { $0 + $1.completed } : visible.count
            placesCount = Set(visible.map(\.locationName).filter { !$0.isEmpty }).count
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    var achievements: [Achievement] {
        let categories = Set(memories.map(\.memory.category))
        let collaborative = lists.contains { $0.collaborators.count > 0 }
        return [
            Achievement(id: "first", title: "First page", detail: "Saved a first memory", symbol: "book.closed", unlocked: memories.count >= 1),
            Achievement(id: "five", title: "Scrapbooker", detail: "5 memories kept", symbol: "photo.stack", unlocked: memories.count >= 5),
            Achievement(id: "places", title: "Wanderer", detail: "Memories in 3+ places", symbol: "globe.europe.africa", unlocked: placesCount >= 3),
            Achievement(id: "range", title: "Renaissance", detail: "4 different categories", symbol: "paintpalette", unlocked: categories.count >= 4),
            Achievement(id: "together", title: "Better together", detail: "Shared a list", symbol: "person.2", unlocked: collaborative),
            Achievement(id: "ten", title: "Doer", detail: "10 experiences done", symbol: "checkmark.seal", unlocked: completedCount >= 10),
        ]
    }

    // MARK: Social actions

    func toggleFollow() async {
        guard let user, !isMe else { return }
        do {
            if isFollowing { try await env.users.unfollow(user.id, by: viewerID) }
            else { try await env.users.follow(user.id, by: viewerID) }
            await env.session.refresh()
            await load()
        } catch { errorMessage = error.localizedDescription }
    }

    func toggleBlock() async {
        guard let user, !isMe else { return }
        do {
            if isBlocked { try await env.users.unblock(user.id, by: viewerID) }
            else { try await env.users.block(user.id, by: viewerID) }
            await env.session.refresh()
            await load()
        } catch { errorMessage = error.localizedDescription }
    }

    func report(reason: ContentReport.Reason) async {
        guard let user else { return }
        do {
            try await env.social.report(ContentReport(reporterID: viewerID, parentType: .user, parentID: user.id, reason: reason))
        } catch { errorMessage = error.localizedDescription }
    }
}
