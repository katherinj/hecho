import Foundation
import Observation

@MainActor
@Observable
final class ExperienceDetailViewModel {
    enum LoadState: Equatable { case loading, loaded, missing, failed(String) }
    private(set) var state: LoadState = .loading
    private(set) var experience: Experience?
    private(set) var list: BucketList?
    private(set) var role: ListRole?
    private(set) var participants: [User] = []
    private(set) var memories: [MemorySummary] = []
    private(set) var event: ScheduledEvent?
    private(set) var comments: [Comment] = []
    private(set) var people: [UUID: User] = [:]
    var errorMessage: String?

    let experienceID: UUID
    private let env: AppEnvironment
    init(experienceID: UUID, env: AppEnvironment) { self.experienceID = experienceID; self.env = env }

    var canEdit: Bool { ListPermissions.canEdit(role) }
    var isMember: Bool { role != nil }

    func load() async {
        do {
            guard let e = try await env.experiences.experience(id: experienceID) else { state = .missing; return }
            experience = e
            list = try await env.lists.list(id: e.bucketListID)
            role = ListPermissions.role(of: env.session.userID, in: try await env.lists.members(of: e.bucketListID))
            participants = try await env.users.users(ids: e.participantIDs)
            let mems = try await env.memories.memories(forExperiences: [e.id])
            memories = try await env.memorySummaries(mems.filter { $0.authorID == env.session.userID || $0.visibility != .private })
            event = try await env.events.events(forExperience: e.id).first
            comments = try await env.social.comments(on: .experience, id: e.id)
            people = try await env.usersByID(comments.map(\.authorID))
            state = .loaded
        } catch { state = .failed(error.localizedDescription) }
    }

    func toggleComplete() async {
        guard canEdit, var e = experience else { return }
        e.isCompleted.toggle()
        e.completedAt = e.isCompleted ? .now : nil
        do {
            try await env.experiences.save(e)
            if e.isCompleted {
                try await env.social.record(ActivityItem(actorID: env.session.userID, kind: .completedExperience,
                                                         summary: "checked off “\(e.title)”", bucketListID: e.bucketListID, experienceID: e.id))
            }
        } catch { errorMessage = error.localizedDescription }
    }

    func delete() async -> Bool {
        guard canEdit else { return false }
        do { try await env.experiences.delete(experienceID: experienceID); return true }
        catch { errorMessage = error.localizedDescription; return false }
    }

    func addComment(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            try await env.social.addComment(Comment(authorID: env.session.userID, parentType: .experience,
                                                    parentID: experienceID, content: trimmed))
        } catch { errorMessage = error.localizedDescription }
    }
}
