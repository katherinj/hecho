import Foundation

/// A collection of experiences someone wants to have.
///
/// Ownership: `ownerID` is the single owner. Collaborators are represented by `ListMember`
/// rows (the owner also has an `.owner` member row). Deleting a list deletes its members,
/// experiences, and — through experiences — their memories, media, events, comments and reactions.
struct BucketList: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var title: String
    var description: String = ""
    var coverImageURL: URL?
    var category: ExperienceCategory
    var ownerID: UUID
    var visibility: Visibility = .private
    /// User-defined ordering on the "My Lists" screen (local to the viewer).
    var sortIndex: Int = 0
    var createdAt: Date = .now
    var updatedAt: Date = .now
}

/// Membership of a user in a bucket list, with a role.
struct ListMember: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var bucketListID: UUID
    var userID: UUID
    var role: ListRole
    var joinedAt: Date = .now
}

/// Centralised permission checks for collaborative lists.
enum ListPermissions {
    static func role(of userID: UUID, in members: [ListMember]) -> ListRole? {
        members.first { $0.userID == userID }?.role
    }
    static func canEdit(_ role: ListRole?) -> Bool { role == .owner || role == .editor }
    static func canManageMembers(_ role: ListRole?) -> Bool { role == .owner }
    static func canDelete(_ role: ListRole?) -> Bool { role == .owner }
}
