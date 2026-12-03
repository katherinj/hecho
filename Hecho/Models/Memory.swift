import Foundation

/// A scrapbook page recording a completed experience.
/// Belongs to one `Experience` and one author; owns its `Media`.
struct Memory: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var experienceID: UUID
    var authorID: UUID
    var title: String
    var journalEntry: String = ""
    var completionDate: Date
    var locationName: String = ""
    var latitude: Double?
    var longitude: Double?
    var taggedUserIDs: [UUID] = []
    var category: ExperienceCategory
    var visibility: Visibility = .private
    var createdAt: Date = .now
}

/// A photo or video attached to a memory. `sortOrder` controls collage order.
struct Media: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var memoryID: UUID
    var mediaURL: URL?
    var mediaType: MediaType = .photo
    var caption: String = ""
    var sortOrder: Int = 0
}
