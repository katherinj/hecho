import Foundation
import Observation

@MainActor
@Observable
final class MemoryDetailViewModel {
    enum LoadState: Equatable { case loading, loaded, missing, failed(String) }
    private(set) var state: LoadState = .loading
    private(set) var memory: Memory?
    private(set) var media: [Media] = []
    private(set) var author: User?
    private(set) var tagged: [User] = []
    private(set) var comments: [Comment] = []
    private(set) var reactions: [Reaction] = []
    private(set) var people: [UUID: User] = [:]
    var errorMessage: String?

    let memoryID: UUID
    private let env: AppEnvironment
    init(memoryID: UUID, env: AppEnvironment) { self.memoryID = memoryID; self.env = env }

    var me: UUID { env.session.userID }
    var isAuthor: Bool { memory?.authorID == me }

    func load() async {
        do {
            guard let m = try await env.memories.memory(id: memoryID) else { state = .missing; return }
            // Enforce visibility for non-authors.
            if m.authorID != me {
                let author = try await env.users.user(id: m.authorID)
                let allowed = m.visibility == .public
                    || (m.visibility == .friends && (author?.followers.contains(me) ?? false))
                    || m.taggedUserIDs.contains(me)
                guard allowed else { state = .missing; return }
            }
            memory = m
            media = try await env.memories.media(for: m.id)
            comments = try await env.social.comments(on: .memory, id: m.id)
            reactions = try await env.social.reactions(on: .memory, id: m.id)
            people = try await env.usersByID([m.authorID] + m.taggedUserIDs + comments.map(\.authorID))
            author = people[m.authorID]
            tagged = m.taggedUserIDs.compactMap { people[$0] }
            state = .loaded
        } catch { state = .failed(error.localizedDescription) }
    }

    func count(_ type: ReactionType) -> Int { reactions.filter { $0.reactionType == type }.count }
    func iReacted(_ type: ReactionType) -> Bool { reactions.contains { $0.reactionType == type && $0.userID == me } }

    func toggle(_ type: ReactionType) async {
        do { try await env.social.toggleReaction(type, on: .memory, id: memoryID, by: me) }
        catch { errorMessage = error.localizedDescription }
    }

    func addComment(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do { try await env.social.addComment(Comment(authorID: me, parentType: .memory, parentID: memoryID, content: trimmed)) }
        catch { errorMessage = error.localizedDescription }
    }

    func delete() async -> Bool {
        guard isAuthor else { return false }
        do { try await env.memories.delete(memoryID: memoryID); return true }
        catch { errorMessage = error.localizedDescription; return false }
    }

    func report() async {
        do { try await env.social.report(ContentReport(reporterID: me, parentType: .memory, parentID: memoryID, reason: .inappropriate)) }
        catch { errorMessage = error.localizedDescription }
    }

    var shareText: String {
        guard let memory else { return "" }
        return "\(memory.title) — \(memory.completionDate.shortDate)\n\n\(memory.journalEntry)\n\nKept on Hecho."
    }
}
