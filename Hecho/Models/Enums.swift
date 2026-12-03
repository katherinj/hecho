import SwiftUI

/// Experience / list category. Raw values are stable and match the future API.
enum ExperienceCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case travel, adventure, food, fitness, relationships, growth, creativity, nature, culture, wellness

    var id: String { rawValue }

    var title: String {
        switch self {
        case .travel: "Travel"
        case .adventure: "Adventure"
        case .food: "Food & Drink"
        case .fitness: "Fitness"
        case .relationships: "Relationships"
        case .growth: "Personal Growth"
        case .creativity: "Creativity"
        case .nature: "Nature"
        case .culture: "Culture"
        case .wellness: "Wellness"
        }
    }

    var symbol: String {
        switch self {
        case .travel: "airplane"
        case .adventure: "figure.climbing"
        case .food: "fork.knife"
        case .fitness: "figure.run"
        case .relationships: "heart"
        case .growth: "leaf"
        case .creativity: "paintbrush.pointed"
        case .nature: "mountain.2"
        case .culture: "building.columns"
        case .wellness: "sparkles"
        }
    }

    /// Accent tone used for artwork and chips.
    var tint: Color {
        switch self {
        case .travel: Theme.Palette.terracotta
        case .adventure: Theme.Palette.mustard
        case .food: Theme.Palette.dustyRose
        case .fitness: Theme.Palette.sage
        case .relationships: Theme.Palette.dustyRose
        case .growth: Theme.Palette.sage
        case .creativity: Theme.Palette.dustyBlue
        case .nature: Theme.Palette.sage
        case .culture: Theme.Palette.kraft
        case .wellness: Theme.Palette.dustyBlue
        }
    }
}

/// Who can see a list or memory.
enum Visibility: String, Codable, CaseIterable, Identifiable, Sendable {
    case `private`, friends, `public`
    var id: String { rawValue }
    var title: String {
        switch self {
        case .private: "Only me"
        case .friends: "Friends"
        case .public: "Everyone"
        }
    }
    var symbol: String {
        switch self {
        case .private: "lock"
        case .friends: "person.2"
        case .public: "globe.americas"
        }
    }
}

/// A collaborator's permission level on a bucket list.
///
/// Rules (enforced by `ListPermissions`):
/// - **owner**: exactly one per list; full control, manages members and roles, may delete the list.
/// - **editor**: may add, edit and complete experiences; may not manage members or delete the list.
/// - **viewer**: read-only; may comment and react.
enum ListRole: String, Codable, CaseIterable, Identifiable, Sendable {
    case owner, editor, viewer
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum MediaType: String, Codable, Sendable { case photo, video }

/// The kind of object a comment or reaction is attached to (polymorphic parent).
enum ParentType: String, Codable, Sendable { case experience, memory, bucketList, user }

enum ReactionType: String, Codable, CaseIterable, Identifiable, Sendable {
    case love, wow, inspired, celebrate
    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .love: "❤️"
        case .wow: "😮"
        case .inspired: "✨"
        case .celebrate: "🎉"
        }
    }
    var label: String {
        switch self {
        case .love: "Love"
        case .wow: "Wow"
        case .inspired: "Inspired"
        case .celebrate: "Celebrate"
        }
    }
}
