import Foundation

/// A person using Hecho.
///
/// `followers` / `following` hold user IDs. In the remote backend these become a
/// `follows(follower_id, followee_id)` join table; the arrays here are a local denormalisation.
struct User: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var username: String
    var displayName: String
    var biography: String = ""
    var profileImageURL: URL?
    var interests: [ExperienceCategory] = []
    var followers: [UUID] = []
    var following: [UUID] = []
    var location: String = ""
    var isPrivateProfile: Bool = false
    var shareMemoryLocations: Bool = false
    /// True for bundled demo people. They are not real accounts and nothing is sent to them.
    var isSampleProfile: Bool = false
    var createdAt: Date = .now

    var firstName: String {
        displayName.split(separator: " ").first.map(String.init) ?? displayName
    }

    var initials: String {
        let parts = displayName.split(separator: " ").prefix(2)
        return parts.compactMap { $0.first }.map(String.init).joined().uppercased()
    }
}
