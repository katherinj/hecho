import Foundation

/// Something on a bucket list. Belongs to exactly one `BucketList` (`bucketListID`).
struct Experience: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var bucketListID: UUID
    var creatorID: UUID
    var title: String
    var description: String = ""
    var category: ExperienceCategory
    var locationName: String = ""
    var latitude: Double?
    var longitude: Double?
    var targetDate: Date?
    var estimatedBudget: Decimal?
    var notes: String = ""
    var coverImageURL: URL?
    /// Users planning to take part (tagged collaborators).
    var participantIDs: [UUID] = []
    var isCompleted: Bool = false
    var createdAt: Date = .now
    var completedAt: Date?

    var hasCoordinate: Bool { latitude != nil && longitude != nil }
}
