import Foundation

// Repository protocols are the seam between UI and persistence.
//
// The current implementation is `LocalStore` (SwiftData, on-device). A future
// `RemoteStore` (Spring Boot REST + PostgreSQL) can conform to the same protocols —
// view models only ever see these protocols and domain value types.
//
// All methods are `async throws` so network implementations fit without UI changes.

@MainActor
protocol UserRepository: AnyObject {
    func user(id: UUID) async throws -> User?
    func users(ids: [UUID]) async throws -> [User]
    func allUsers() async throws -> [User]
    func save(_ user: User) async throws
    func follow(_ targetID: UUID, by userID: UUID) async throws
    func unfollow(_ targetID: UUID, by userID: UUID) async throws
    func block(_ targetID: UUID, by userID: UUID) async throws
    func unblock(_ targetID: UUID, by userID: UUID) async throws
    func blockedUserIDs(for userID: UUID) async throws -> Set<UUID>
}

@MainActor
protocol BucketListRepository: AnyObject {
    /// Lists the user owns or collaborates on, in their saved order.
    func lists(forMember userID: UUID) async throws -> [BucketList]
    func publicLists() async throws -> [BucketList]
    func list(id: UUID) async throws -> BucketList?
    func save(_ list: BucketList) async throws
    /// Deletes the list and everything it owns (members, experiences, memories, media, events, comments).
    func delete(listID: UUID) async throws
    func reorder(_ orderedIDs: [UUID]) async throws
    func members(of listID: UUID) async throws -> [ListMember]
    func saveMember(_ member: ListMember) async throws
    func removeMember(id: UUID) async throws
}

@MainActor
protocol ExperienceRepository: AnyObject {
    func experiences(in listID: UUID) async throws -> [Experience]
    func experiences(inLists listIDs: [UUID]) async throws -> [Experience]
    func experience(id: UUID) async throws -> Experience?
    func save(_ experience: Experience) async throws
    func delete(experienceID: UUID) async throws
}

@MainActor
protocol MemoryRepository: AnyObject {
    func memories(by authorID: UUID) async throws -> [Memory]
    func memories(forExperiences experienceIDs: [UUID]) async throws -> [Memory]
    func memory(id: UUID) async throws -> Memory?
    func save(_ memory: Memory) async throws
    func delete(memoryID: UUID) async throws
    func media(for memoryID: UUID) async throws -> [Media]
    func media(forMemories memoryIDs: [UUID]) async throws -> [UUID: [Media]]
    func saveMedia(_ media: [Media]) async throws
    func deleteMedia(id: UUID) async throws
}

@MainActor
protocol SocialRepository: AnyObject {
    func comments(on parentType: ParentType, id: UUID) async throws -> [Comment]
    func commentCounts(for parentIDs: [UUID]) async throws -> [UUID: Int]
    func addComment(_ comment: Comment) async throws
    func deleteComment(id: UUID) async throws
    func reactions(on parentType: ParentType, id: UUID) async throws -> [Reaction]
    func toggleReaction(_ type: ReactionType, on parentType: ParentType, id: UUID, by userID: UUID) async throws
    func activity(for actorIDs: [UUID], limit: Int) async throws -> [ActivityItem]
    func record(_ item: ActivityItem) async throws
    func report(_ report: ContentReport) async throws
}

@MainActor
protocol EventRepository: AnyObject {
    func allEvents() async throws -> [ScheduledEvent]
    func events(forExperience experienceID: UUID) async throws -> [ScheduledEvent]
    func save(_ event: ScheduledEvent) async throws
    func delete(eventID: UUID) async throws
}

/// Errors surfaced by repositories.
enum RepositoryError: LocalizedError {
    case notFound
    case forbidden(String)

    var errorDescription: String? {
        switch self {
        case .notFound: "We couldn't find that — it may have been deleted."
        case .forbidden(let reason): reason
        }
    }
}
