import Foundation
import SwiftData

/// On-device implementation of every repository protocol, backed by SwiftData.
///
/// This is a single-user store: other people in it are local sample profiles. Nothing
/// here talks to other devices — real collaboration requires the remote backend.
@MainActor
final class LocalStore {
    let context: ModelContext
    private let changes: DataChangeTracker

    init(container: ModelContainer, changes: DataChangeTracker) {
        self.context = container.mainContext
        self.changes = changes
    }

    // MARK: Helpers

    func fetch<T: PersistentModel>(_ predicate: Predicate<T>? = nil,
                                   sort: [SortDescriptor<T>] = []) throws -> [T] {
        try context.fetch(FetchDescriptor<T>(predicate: predicate, sortBy: sort))
    }

    func commit() throws {
        if context.hasChanges { try context.save() }
        changes.bump()
    }

    /// True when the store has no users yet (first launch).
    var isEmpty: Bool {
        ((try? context.fetchCount(FetchDescriptor<UserEntity>())) ?? 0) == 0
    }

    /// Removes all data (used by "Reset app" in Settings).
    func eraseAll() throws {
        for model in HechoSchema.models {
            try context.delete(model: model)
        }
        try commit()
    }
}

// MARK: - Users

extension LocalStore: UserRepository {
    private func userEntity(_ id: UUID) throws -> UserEntity? {
        try fetch(#Predicate<UserEntity> { $0.id == id }).first
    }

    func user(id: UUID) async throws -> User? { try userEntity(id)?.domain }

    func users(ids: [UUID]) async throws -> [User] {
        let found = try fetch(#Predicate<UserEntity> { ids.contains($0.id) }).map(\.domain)
        // Preserve requested order.
        let byID = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
        return ids.compactMap { byID[$0] }
    }

    func allUsers() async throws -> [User] {
        try fetch(sort: [SortDescriptor(\UserEntity.displayName)]).map(\.domain)
    }

    func save(_ user: User) async throws {
        if let existing = try userEntity(user.id) { existing.apply(user) }
        else { context.insert(UserEntity(user)) }
        try commit()
    }

    func follow(_ targetID: UUID, by userID: UUID) async throws {
        guard targetID != userID, let me = try userEntity(userID), let them = try userEntity(targetID) else { return }
        if !me.following.contains(targetID) { me.following.append(targetID) }
        if !them.followers.contains(userID) { them.followers.append(userID) }
        try commit()
    }

    func unfollow(_ targetID: UUID, by userID: UUID) async throws {
        guard let me = try userEntity(userID), let them = try userEntity(targetID) else { return }
        me.following.removeAll { $0 == targetID }
        them.followers.removeAll { $0 == userID }
        try commit()
    }

    func block(_ targetID: UUID, by userID: UUID) async throws {
        guard let me = try userEntity(userID) else { return }
        if !me.blocked.contains(targetID) { me.blocked.append(targetID) }
        // Blocking also removes follow relationships in both directions.
        me.following.removeAll { $0 == targetID }
        me.followers.removeAll { $0 == targetID }
        if let them = try userEntity(targetID) {
            them.following.removeAll { $0 == userID }
            them.followers.removeAll { $0 == userID }
        }
        try commit()
    }

    func unblock(_ targetID: UUID, by userID: UUID) async throws {
        guard let me = try userEntity(userID) else { return }
        me.blocked.removeAll { $0 == targetID }
        try commit()
    }

    func blockedUserIDs(for userID: UUID) async throws -> Set<UUID> {
        Set(try userEntity(userID)?.blocked ?? [])
    }
}

// MARK: - Bucket lists

extension LocalStore: BucketListRepository {
    private func listEntity(_ id: UUID) throws -> BucketListEntity? {
        try fetch(#Predicate<BucketListEntity> { $0.id == id }).first
    }

    func lists(forMember userID: UUID) async throws -> [BucketList] {
        let memberships = try fetch(#Predicate<ListMemberEntity> { $0.userID == userID })
        let ids = memberships.map(\.bucketListID)
        return try fetch(#Predicate<BucketListEntity> { ids.contains($0.id) || $0.ownerID == userID },
                         sort: [SortDescriptor(\.sortIndex), SortDescriptor(\.createdAt, order: .reverse)])
            .map(\.domain)
    }

    func publicLists() async throws -> [BucketList] {
        let publicRaw = Visibility.public.rawValue
        return try fetch(#Predicate<BucketListEntity> { $0.visibilityRaw == publicRaw },
                         sort: [SortDescriptor(\.updatedAt, order: .reverse)]).map(\.domain)
    }

    func list(id: UUID) async throws -> BucketList? { try listEntity(id)?.domain }

    func save(_ list: BucketList) async throws {
        var list = list
        list.updatedAt = .now
        if let existing = try listEntity(list.id) {
            existing.apply(list)
        } else {
            context.insert(BucketListEntity(list))
            // Every list has an explicit owner membership row.
            let ownerID = list.ownerID, listID = list.id
            let hasOwner = try !fetch(#Predicate<ListMemberEntity> { $0.bucketListID == listID && $0.userID == ownerID }).isEmpty
            if !hasOwner {
                context.insert(ListMemberEntity(ListMember(bucketListID: list.id, userID: list.ownerID, role: .owner)))
            }
        }
        try commit()
    }

    func delete(listID: UUID) async throws {
        let experiences = try fetch(#Predicate<ExperienceEntity> { $0.bucketListID == listID })
        for e in experiences { try deleteExperienceCascade(e) }
        for m in try fetch(#Predicate<ListMemberEntity> { $0.bucketListID == listID }) { context.delete(m) }
        try deleteSocial(parentIDs: [listID])
        if let list = try listEntity(listID) { context.delete(list) }
        try commit()
    }

    func reorder(_ orderedIDs: [UUID]) async throws {
        let entities = try fetch(#Predicate<BucketListEntity> { orderedIDs.contains($0.id) })
        for entity in entities {
            entity.sortIndex = orderedIDs.firstIndex(of: entity.id) ?? 0
        }
        try commit()
    }

    func members(of listID: UUID) async throws -> [ListMember] {
        try fetch(#Predicate<ListMemberEntity> { $0.bucketListID == listID },
                  sort: [SortDescriptor(\.joinedAt)]).map(\.domain)
    }

    func saveMember(_ member: ListMember) async throws {
        let id = member.id
        if let existing = try fetch(#Predicate<ListMemberEntity> { $0.id == id }).first {
            existing.apply(member)
        } else {
            context.insert(ListMemberEntity(member))
        }
        try commit()
    }

    func removeMember(id: UUID) async throws {
        guard let m = try fetch(#Predicate<ListMemberEntity> { $0.id == id }).first else { return }
        if m.roleRaw == ListRole.owner.rawValue {
            throw RepositoryError.forbidden("The owner can't be removed from their own list.")
        }
        context.delete(m)
        try commit()
    }
}

// MARK: - Experiences

extension LocalStore: ExperienceRepository {
    private func experienceEntity(_ id: UUID) throws -> ExperienceEntity? {
        try fetch(#Predicate<ExperienceEntity> { $0.id == id }).first
    }

    func experiences(in listID: UUID) async throws -> [Experience] {
        try fetch(#Predicate<ExperienceEntity> { $0.bucketListID == listID },
                  sort: [SortDescriptor(\.createdAt)]).map(\.domain)
    }

    func experiences(inLists listIDs: [UUID]) async throws -> [Experience] {
        try fetch(#Predicate<ExperienceEntity> { listIDs.contains($0.bucketListID) },
                  sort: [SortDescriptor(\.createdAt)]).map(\.domain)
    }

    func experience(id: UUID) async throws -> Experience? { try experienceEntity(id)?.domain }

    func save(_ experience: Experience) async throws {
        if let existing = try experienceEntity(experience.id) { existing.apply(experience) }
        else { context.insert(ExperienceEntity(experience)) }
        // Touch the parent list so "recently updated" ordering works.
        if let list = try listEntity(experience.bucketListID) { list.updatedAt = .now }
        try commit()
    }

    func delete(experienceID: UUID) async throws {
        guard let e = try experienceEntity(experienceID) else { return }
        try deleteExperienceCascade(e)
        try commit()
    }

    fileprivate func deleteExperienceCascade(_ e: ExperienceEntity) throws {
        let id = e.id
        for m in try fetch(#Predicate<MemoryEntity> { $0.experienceID == id }) { try deleteMemoryCascade(m) }
        for ev in try fetch(#Predicate<EventEntity> { $0.experienceID == id }) { context.delete(ev) }
        try deleteSocial(parentIDs: [id])
        context.delete(e)
    }

    fileprivate func deleteSocial(parentIDs: [UUID]) throws {
        for c in try fetch(#Predicate<CommentEntity> { parentIDs.contains($0.parentID) }) { context.delete(c) }
        for r in try fetch(#Predicate<ReactionEntity> { parentIDs.contains($0.parentID) }) { context.delete(r) }
    }
}

// MARK: - Memories & media

extension LocalStore: MemoryRepository {
    private func memoryEntity(_ id: UUID) throws -> MemoryEntity? {
        try fetch(#Predicate<MemoryEntity> { $0.id == id }).first
    }

    func memories(by authorID: UUID) async throws -> [Memory] {
        try fetch(#Predicate<MemoryEntity> { $0.authorID == authorID },
                  sort: [SortDescriptor(\.completionDate, order: .reverse)]).map(\.domain)
    }

    func memories(forExperiences experienceIDs: [UUID]) async throws -> [Memory] {
        try fetch(#Predicate<MemoryEntity> { experienceIDs.contains($0.experienceID) },
                  sort: [SortDescriptor(\.completionDate, order: .reverse)]).map(\.domain)
    }

    func memory(id: UUID) async throws -> Memory? { try memoryEntity(id)?.domain }

    func save(_ memory: Memory) async throws {
        if let existing = try memoryEntity(memory.id) { existing.apply(memory) }
        else { context.insert(MemoryEntity(memory)) }
        try commit()
    }

    func delete(memoryID: UUID) async throws {
        guard let m = try memoryEntity(memoryID) else { return }
        try deleteMemoryCascade(m)
        try commit()
    }

    fileprivate func deleteMemoryCascade(_ m: MemoryEntity) throws {
        let id = m.id
        for media in try fetch(#Predicate<MediaEntity> { $0.memoryID == id }) {
            if let url = media.mediaURL { LocalMediaStore.deleteFileIfLocal(url) }
            context.delete(media)
        }
        try deleteSocial(parentIDs: [id])
        context.delete(m)
    }

    func media(for memoryID: UUID) async throws -> [Media] {
        try fetch(#Predicate<MediaEntity> { $0.memoryID == memoryID },
                  sort: [SortDescriptor(\.sortOrder)]).map(\.domain)
    }

    func media(forMemories memoryIDs: [UUID]) async throws -> [UUID: [Media]] {
        let all = try fetch(#Predicate<MediaEntity> { memoryIDs.contains($0.memoryID) },
                            sort: [SortDescriptor(\.sortOrder)]).map(\.domain)
        return Dictionary(grouping: all, by: \.memoryID)
    }

    func saveMedia(_ media: [Media]) async throws {
        for item in media {
            let id = item.id
            if let existing = try fetch(#Predicate<MediaEntity> { $0.id == id }).first { existing.apply(item) }
            else { context.insert(MediaEntity(item)) }
        }
        try commit()
    }

    func deleteMedia(id: UUID) async throws {
        guard let m = try fetch(#Predicate<MediaEntity> { $0.id == id }).first else { return }
        if let url = m.mediaURL { LocalMediaStore.deleteFileIfLocal(url) }
        context.delete(m)
        try commit()
    }
}

// MARK: - Social

extension LocalStore: SocialRepository {
    func comments(on parentType: ParentType, id: UUID) async throws -> [Comment] {
        let raw = parentType.rawValue
        return try fetch(#Predicate<CommentEntity> { $0.parentID == id && $0.parentTypeRaw == raw },
                         sort: [SortDescriptor(\.createdAt)]).map(\.domain)
    }

    func commentCounts(for parentIDs: [UUID]) async throws -> [UUID: Int] {
        let all = try fetch(#Predicate<CommentEntity> { parentIDs.contains($0.parentID) })
        return Dictionary(grouping: all, by: \.parentID).mapValues(\.count)
    }

    func addComment(_ comment: Comment) async throws {
        context.insert(CommentEntity(comment))
        try commit()
    }

    func deleteComment(id: UUID) async throws {
        guard let c = try fetch(#Predicate<CommentEntity> { $0.id == id }).first else { return }
        context.delete(c)
        try commit()
    }

    func reactions(on parentType: ParentType, id: UUID) async throws -> [Reaction] {
        let raw = parentType.rawValue
        return try fetch(#Predicate<ReactionEntity> { $0.parentID == id && $0.parentTypeRaw == raw }).map(\.domain)
    }

    func toggleReaction(_ type: ReactionType, on parentType: ParentType, id: UUID, by userID: UUID) async throws {
        let raw = parentType.rawValue, typeRaw = type.rawValue
        let existing = try fetch(#Predicate<ReactionEntity> {
            $0.parentID == id && $0.parentTypeRaw == raw && $0.userID == userID && $0.reactionTypeRaw == typeRaw
        })
        if existing.isEmpty {
            context.insert(ReactionEntity(Reaction(userID: userID, parentType: parentType, parentID: id, reactionType: type)))
        } else {
            existing.forEach(context.delete)
        }
        try commit()
    }

    func activity(for actorIDs: [UUID], limit: Int) async throws -> [ActivityItem] {
        var descriptor = FetchDescriptor<ActivityEntity>(
            predicate: #Predicate { actorIDs.contains($0.actorID) },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor).map(\.domain)
    }

    func record(_ item: ActivityItem) async throws {
        context.insert(ActivityEntity(item))
        try commit()
    }

    func report(_ report: ContentReport) async throws {
        // Stored locally; a remote implementation would POST to a moderation endpoint.
        context.insert(ReportEntity(report))
        try commit()
    }
}

// MARK: - Events

extension LocalStore: EventRepository {
    func allEvents() async throws -> [ScheduledEvent] {
        try fetch(sort: [SortDescriptor(\EventEntity.startDate)]).map(\.domain)
    }

    func events(forExperience experienceID: UUID) async throws -> [ScheduledEvent] {
        try fetch(#Predicate<EventEntity> { $0.experienceID == experienceID },
                  sort: [SortDescriptor(\.startDate)]).map(\.domain)
    }

    func save(_ event: ScheduledEvent) async throws {
        let id = event.id
        if let existing = try fetch(#Predicate<EventEntity> { $0.id == id }).first { existing.apply(event) }
        else { context.insert(EventEntity(event)) }
        try commit()
    }

    func delete(eventID: UUID) async throws {
        guard let e = try fetch(#Predicate<EventEntity> { $0.id == eventID }).first else { return }
        context.delete(e)
        try commit()
    }
}
