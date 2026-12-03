import Foundation
import Observation

@MainActor
@Observable
final class BucketListDetailViewModel {
    enum LoadState: Equatable { case loading, loaded, failed(String), missing }
    private(set) var state: LoadState = .loading
    private(set) var list: BucketList?
    private(set) var experiences: [Experience] = []
    private(set) var members: [ListMember] = []
    private(set) var people: [UUID: User] = [:]
    private(set) var commentCounts: [UUID: Int] = [:]
    var errorMessage: String?

    let listID: UUID
    private let env: AppEnvironment
    init(listID: UUID, env: AppEnvironment) { self.listID = listID; self.env = env }

    var myRole: ListRole? { ListPermissions.role(of: env.session.userID, in: members) }
    var canEdit: Bool { ListPermissions.canEdit(myRole) }
    var isOwner: Bool { ListPermissions.canDelete(myRole) }

    var upcoming: [Experience] {
        experiences.filter { !$0.isCompleted }
            .sorted { ($0.targetDate ?? .distantFuture) < ($1.targetDate ?? .distantFuture) }
    }
    var completed: [Experience] {
        experiences.filter(\.isCompleted).sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }
    var progress: Double { experiences.isEmpty ? 0 : Double(completed.count) / Double(experiences.count) }
    var memberUsers: [User] { members.compactMap { people[$0.userID] } }

    func load() async {
        do {
            guard let list = try await env.lists.list(id: listID) else { state = .missing; return }
            self.list = list
            members = try await env.lists.members(of: listID)
            // Respect visibility for people who aren't members.
            let isMember = members.contains { $0.userID == env.session.userID }
            if !isMember && list.visibility == .private { state = .missing; return }
            experiences = try await env.experiences.experiences(in: listID)
            people = try await env.usersByID(members.map(\.userID) + experiences.flatMap(\.participantIDs))
            commentCounts = try await env.social.commentCounts(for: experiences.map(\.id))
            state = .loaded
        } catch { state = .failed(error.localizedDescription) }
    }

    func deleteList() async -> Bool {
        guard isOwner else { return false }
        do { try await env.lists.delete(listID: listID); return true }
        catch { errorMessage = error.localizedDescription; return false }
    }

    func toggleComplete(_ e: Experience) async {
        guard canEdit else { return }
        var e = e
        e.isCompleted.toggle()
        e.completedAt = e.isCompleted ? .now : nil
        do { try await env.experiences.save(e) } catch { errorMessage = error.localizedDescription }
    }

    var shareText: String {
        guard let list else { return "" }
        let items = experiences.prefix(10).map { "\($0.isCompleted ? "✓" : "○") \($0.title)" }.joined(separator: "\n")
        return "\(list.title)\n\(list.description)\n\n\(items)\n\nMade with Hecho — collect moments, not things."
    }
}
