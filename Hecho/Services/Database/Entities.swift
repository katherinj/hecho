import Foundation
import SwiftData

// SwiftData persistence entities. These mirror the domain types one-to-one and are
// deliberately flat (foreign keys as UUIDs, no @Relationship), matching the relational
// schema planned for PostgreSQL. Cascade rules live in `LocalStore`.
//
// Enums are stored as raw strings to keep predicates simple and migrations safe.

@Model final class UserEntity {
    @Attribute(.unique) var id: UUID
    var username: String
    var displayName: String
    var biography: String
    var profileImageURL: URL?
    var interestsRaw: [String]
    var followers: [UUID]
    var following: [UUID]
    var blocked: [UUID] = []
    var location: String
    var isPrivateProfile: Bool
    var shareMemoryLocations: Bool
    var isSampleProfile: Bool
    var createdAt: Date

    init(_ u: User) {
        id = u.id; username = u.username; displayName = u.displayName; biography = u.biography
        profileImageURL = u.profileImageURL; interestsRaw = u.interests.map(\.rawValue)
        followers = u.followers; following = u.following; location = u.location
        isPrivateProfile = u.isPrivateProfile; shareMemoryLocations = u.shareMemoryLocations
        isSampleProfile = u.isSampleProfile; createdAt = u.createdAt
    }

    func apply(_ u: User) {
        username = u.username; displayName = u.displayName; biography = u.biography
        profileImageURL = u.profileImageURL; interestsRaw = u.interests.map(\.rawValue)
        followers = u.followers; following = u.following; location = u.location
        isPrivateProfile = u.isPrivateProfile; shareMemoryLocations = u.shareMemoryLocations
    }

    var domain: User {
        User(id: id, username: username, displayName: displayName, biography: biography,
             profileImageURL: profileImageURL,
             interests: interestsRaw.compactMap(ExperienceCategory.init(rawValue:)),
             followers: followers, following: following, location: location,
             isPrivateProfile: isPrivateProfile, shareMemoryLocations: shareMemoryLocations,
             isSampleProfile: isSampleProfile, createdAt: createdAt)
    }
}

@Model final class BucketListEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var listDescription: String
    var coverImageURL: URL?
    var categoryRaw: String
    var ownerID: UUID
    var visibilityRaw: String
    var sortIndex: Int
    var createdAt: Date
    var updatedAt: Date

    init(_ l: BucketList) {
        id = l.id; title = l.title; listDescription = l.description; coverImageURL = l.coverImageURL
        categoryRaw = l.category.rawValue; ownerID = l.ownerID; visibilityRaw = l.visibility.rawValue
        sortIndex = l.sortIndex; createdAt = l.createdAt; updatedAt = l.updatedAt
    }

    func apply(_ l: BucketList) {
        title = l.title; listDescription = l.description; coverImageURL = l.coverImageURL
        categoryRaw = l.category.rawValue; visibilityRaw = l.visibility.rawValue
        sortIndex = l.sortIndex; updatedAt = l.updatedAt
    }

    var domain: BucketList {
        BucketList(id: id, title: title, description: listDescription, coverImageURL: coverImageURL,
                   category: ExperienceCategory(rawValue: categoryRaw) ?? .travel, ownerID: ownerID,
                   visibility: Visibility(rawValue: visibilityRaw) ?? .private, sortIndex: sortIndex,
                   createdAt: createdAt, updatedAt: updatedAt)
    }
}

@Model final class ListMemberEntity {
    @Attribute(.unique) var id: UUID
    var bucketListID: UUID
    var userID: UUID
    var roleRaw: String
    var joinedAt: Date

    init(_ m: ListMember) {
        id = m.id; bucketListID = m.bucketListID; userID = m.userID; roleRaw = m.role.rawValue; joinedAt = m.joinedAt
    }
    func apply(_ m: ListMember) { roleRaw = m.role.rawValue }
    var domain: ListMember {
        ListMember(id: id, bucketListID: bucketListID, userID: userID,
                   role: ListRole(rawValue: roleRaw) ?? .viewer, joinedAt: joinedAt)
    }
}

@Model final class ExperienceEntity {
    @Attribute(.unique) var id: UUID
    var bucketListID: UUID
    var creatorID: UUID
    var title: String
    var experienceDescription: String
    var categoryRaw: String
    var locationName: String
    var latitude: Double?
    var longitude: Double?
    var targetDate: Date?
    var estimatedBudget: Double?
    var notes: String
    var coverImageURL: URL?
    var participantIDs: [UUID]
    var isCompleted: Bool
    var createdAt: Date
    var completedAt: Date?

    init(_ e: Experience) {
        id = e.id; bucketListID = e.bucketListID; creatorID = e.creatorID; title = e.title
        experienceDescription = e.description; categoryRaw = e.category.rawValue
        locationName = e.locationName; latitude = e.latitude; longitude = e.longitude
        targetDate = e.targetDate; estimatedBudget = e.estimatedBudget.map { NSDecimalNumber(decimal: $0).doubleValue }
        notes = e.notes; coverImageURL = e.coverImageURL; participantIDs = e.participantIDs
        isCompleted = e.isCompleted; createdAt = e.createdAt; completedAt = e.completedAt
    }

    func apply(_ e: Experience) {
        bucketListID = e.bucketListID; title = e.title; experienceDescription = e.description
        categoryRaw = e.category.rawValue; locationName = e.locationName; latitude = e.latitude
        longitude = e.longitude; targetDate = e.targetDate
        estimatedBudget = e.estimatedBudget.map { NSDecimalNumber(decimal: $0).doubleValue }
        notes = e.notes; coverImageURL = e.coverImageURL; participantIDs = e.participantIDs
        isCompleted = e.isCompleted; completedAt = e.completedAt
    }

    var domain: Experience {
        Experience(id: id, bucketListID: bucketListID, creatorID: creatorID, title: title,
                   description: experienceDescription,
                   category: ExperienceCategory(rawValue: categoryRaw) ?? .travel,
                   locationName: locationName, latitude: latitude, longitude: longitude,
                   targetDate: targetDate, estimatedBudget: estimatedBudget.map { Decimal($0) },
                   notes: notes, coverImageURL: coverImageURL, participantIDs: participantIDs,
                   isCompleted: isCompleted, createdAt: createdAt, completedAt: completedAt)
    }
}

@Model final class MemoryEntity {
    @Attribute(.unique) var id: UUID
    var experienceID: UUID
    var authorID: UUID
    var title: String
    var journalEntry: String
    var completionDate: Date
    var locationName: String
    var latitude: Double?
    var longitude: Double?
    var taggedUserIDs: [UUID]
    var categoryRaw: String
    var visibilityRaw: String
    var createdAt: Date

    init(_ m: Memory) {
        id = m.id; experienceID = m.experienceID; authorID = m.authorID; title = m.title
        journalEntry = m.journalEntry; completionDate = m.completionDate; locationName = m.locationName
        latitude = m.latitude; longitude = m.longitude; taggedUserIDs = m.taggedUserIDs
        categoryRaw = m.category.rawValue; visibilityRaw = m.visibility.rawValue; createdAt = m.createdAt
    }

    func apply(_ m: Memory) {
        title = m.title; journalEntry = m.journalEntry; completionDate = m.completionDate
        locationName = m.locationName; latitude = m.latitude; longitude = m.longitude
        taggedUserIDs = m.taggedUserIDs; categoryRaw = m.category.rawValue; visibilityRaw = m.visibility.rawValue
    }

    var domain: Memory {
        Memory(id: id, experienceID: experienceID, authorID: authorID, title: title,
               journalEntry: journalEntry, completionDate: completionDate, locationName: locationName,
               latitude: latitude, longitude: longitude, taggedUserIDs: taggedUserIDs,
               category: ExperienceCategory(rawValue: categoryRaw) ?? .travel,
               visibility: Visibility(rawValue: visibilityRaw) ?? .private, createdAt: createdAt)
    }
}

@Model final class MediaEntity {
    @Attribute(.unique) var id: UUID
    var memoryID: UUID
    var mediaURL: URL?
    var mediaTypeRaw: String
    var caption: String
    var sortOrder: Int

    init(_ m: Media) {
        id = m.id; memoryID = m.memoryID; mediaURL = m.mediaURL; mediaTypeRaw = m.mediaType.rawValue
        caption = m.caption; sortOrder = m.sortOrder
    }
    func apply(_ m: Media) { mediaURL = m.mediaURL; caption = m.caption; sortOrder = m.sortOrder }
    var domain: Media {
        Media(id: id, memoryID: memoryID, mediaURL: mediaURL,
              mediaType: MediaType(rawValue: mediaTypeRaw) ?? .photo, caption: caption, sortOrder: sortOrder)
    }
}

@Model final class CommentEntity {
    @Attribute(.unique) var id: UUID
    var authorID: UUID
    var parentTypeRaw: String
    var parentID: UUID
    var content: String
    var createdAt: Date

    init(_ c: Comment) {
        id = c.id; authorID = c.authorID; parentTypeRaw = c.parentType.rawValue; parentID = c.parentID
        content = c.content; createdAt = c.createdAt
    }
    var domain: Comment {
        Comment(id: id, authorID: authorID, parentType: ParentType(rawValue: parentTypeRaw) ?? .memory,
                parentID: parentID, content: content, createdAt: createdAt)
    }
}

@Model final class ReactionEntity {
    @Attribute(.unique) var id: UUID
    var userID: UUID
    var parentTypeRaw: String
    var parentID: UUID
    var reactionTypeRaw: String

    init(_ r: Reaction) {
        id = r.id; userID = r.userID; parentTypeRaw = r.parentType.rawValue; parentID = r.parentID
        reactionTypeRaw = r.reactionType.rawValue
    }
    var domain: Reaction {
        Reaction(id: id, userID: userID, parentType: ParentType(rawValue: parentTypeRaw) ?? .memory,
                 parentID: parentID, reactionType: ReactionType(rawValue: reactionTypeRaw) ?? .love)
    }
}

@Model final class EventEntity {
    @Attribute(.unique) var id: UUID
    var experienceID: UUID
    var startDate: Date
    var endDate: Date?
    var reminderDate: Date?

    init(_ e: ScheduledEvent) {
        id = e.id; experienceID = e.experienceID; startDate = e.startDate; endDate = e.endDate; reminderDate = e.reminderDate
    }
    func apply(_ e: ScheduledEvent) { startDate = e.startDate; endDate = e.endDate; reminderDate = e.reminderDate }
    var domain: ScheduledEvent {
        ScheduledEvent(id: id, experienceID: experienceID, startDate: startDate, endDate: endDate, reminderDate: reminderDate)
    }
}

@Model final class ActivityEntity {
    @Attribute(.unique) var id: UUID
    var actorID: UUID
    var kindRaw: String
    var summary: String
    var bucketListID: UUID?
    var experienceID: UUID?
    var memoryID: UUID?
    var createdAt: Date

    init(_ a: ActivityItem) {
        id = a.id; actorID = a.actorID; kindRaw = a.kind.rawValue; summary = a.summary
        bucketListID = a.bucketListID; experienceID = a.experienceID; memoryID = a.memoryID; createdAt = a.createdAt
    }
    var domain: ActivityItem {
        ActivityItem(id: id, actorID: actorID, kind: ActivityItem.Kind(rawValue: kindRaw) ?? .addedExperience,
                     summary: summary, bucketListID: bucketListID, experienceID: experienceID,
                     memoryID: memoryID, createdAt: createdAt)
    }
}

@Model final class ReportEntity {
    @Attribute(.unique) var id: UUID
    var reporterID: UUID
    var parentTypeRaw: String
    var parentID: UUID
    var reasonRaw: String
    var details: String
    var createdAt: Date

    init(_ r: ContentReport) {
        id = r.id; reporterID = r.reporterID; parentTypeRaw = r.parentType.rawValue; parentID = r.parentID
        reasonRaw = r.reason.rawValue; details = r.details; createdAt = r.createdAt
    }
}

enum HechoSchema {
    static let models: [any PersistentModel.Type] = [
        UserEntity.self, BucketListEntity.self, ListMemberEntity.self, ExperienceEntity.self,
        MemoryEntity.self, MediaEntity.self, CommentEntity.self, ReactionEntity.self,
        EventEntity.self, ActivityEntity.self, ReportEntity.self,
    ]

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(models)
        let config = ModelConfiguration("Hecho", schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [config])
    }
}
