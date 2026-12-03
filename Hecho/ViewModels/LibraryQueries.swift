import Foundation

/// A list with what list cards need to render.
struct ListSummary: Identifiable, Hashable {
    var list: BucketList
    var total: Int
    var completed: Int
    var members: [User]
    var coverSeed: UUID { list.id }
    var id: UUID { list.id }
    var progress: Double { total == 0 ? 0 : Double(completed) / Double(total) }
    var collaborators: [User] { members.filter { $0.id != list.ownerID } }
}

/// A memory with its media, for collage/polaroid rendering.
struct MemorySummary: Identifiable, Hashable {
    var memory: Memory
    var media: [Media]
    var id: UUID { memory.id }
    var cover: Media? { media.first }
}

/// Composite read queries shared by several view models.
@MainActor
extension AppEnvironment {
    func summaries(for lists: [BucketList]) async throws -> [ListSummary] {
        let ids = lists.map(\.id)
        let experiences = try await self.experiences.experiences(inLists: ids)
        let byList = Dictionary(grouping: experiences, by: \.bucketListID)
        var memberIDs: [UUID: [UUID]] = [:]
        for list in lists {
            memberIDs[list.id] = try await self.lists.members(of: list.id).map(\.userID)
        }
        let allUsers = try await users.users(ids: Array(Set(memberIDs.values.flatMap { $0 })))
        let usersByID = Dictionary(uniqueKeysWithValues: allUsers.map { ($0.id, $0) })
        return lists.map { list in
            let items = byList[list.id] ?? []
            return ListSummary(list: list, total: items.count, completed: items.filter(\.isCompleted).count,
                               members: (memberIDs[list.id] ?? []).compactMap { usersByID[$0] })
        }
    }

    func memorySummaries(_ memories: [Memory]) async throws -> [MemorySummary] {
        let media = try await self.memories.media(forMemories: memories.map(\.id))
        return memories.map { MemorySummary(memory: $0, media: media[$0.id] ?? []) }
    }

    /// Memories visible to `viewerID` from `authorID`.
    func visibleMemories(of authorID: UUID, viewer viewerID: UUID) async throws -> [Memory] {
        let all = try await memories.memories(by: authorID)
        guard authorID != viewerID else { return all }
        let author = try await users.user(id: authorID)
        let isFollower = author?.followers.contains(viewerID) ?? false
        return all.filter { $0.visibility == .public || ($0.visibility == .friends && isFollower) }
    }

    func usersByID(_ ids: [UUID]) async throws -> [UUID: User] {
        let found = try await users.users(ids: Array(Set(ids)))
        return Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
    }
}
