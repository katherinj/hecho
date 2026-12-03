import Foundation

/// A comment on an experience, memory or list (polymorphic parent).
struct Comment: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var authorID: UUID
    var parentType: ParentType
    var parentID: UUID
    var content: String
    var createdAt: Date = .now
}

/// One user's reaction to a parent object. A user has at most one reaction per type per parent.
struct Reaction: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var userID: UUID
    var parentType: ParentType
    var parentID: UUID
    var reactionType: ReactionType
}

/// A scheduled occurrence of an experience, with an optional reminder.
/// (Named `ScheduledEvent` to avoid confusion with EventKit's `EKEvent`; this is the spec's `Event`.)
struct ScheduledEvent: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var experienceID: UUID
    var startDate: Date
    var endDate: Date?
    var reminderDate: Date?
}

/// A feed item describing something a person did.
struct ActivityItem: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case completedExperience, addedExperience, createdMemory, commented, joinedList, reacted
    }
    var id: UUID = UUID()
    var actorID: UUID
    var kind: Kind
    var summary: String
    var bucketListID: UUID?
    var experienceID: UUID?
    var memoryID: UUID?
    var createdAt: Date = .now
}

/// A content report submitted for moderation.
struct ContentReport: Identifiable, Hashable, Codable, Sendable {
    enum Reason: String, Codable, CaseIterable, Sendable { case spam, inappropriate, harassment, other }
    var id: UUID = UUID()
    var reporterID: UUID
    var parentType: ParentType
    var parentID: UUID
    var reason: Reason
    var details: String = ""
    var createdAt: Date = .now
}
