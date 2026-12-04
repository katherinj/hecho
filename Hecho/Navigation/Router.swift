import SwiftUI
import Observation

enum AppTab: String, CaseIterable, Identifiable {
    case home, lists, discover, map, profile
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: "Home"
        case .lists: "My Lists"
        case .discover: "Discover"
        case .map: "Map"
        case .profile: "Profile"
        }
    }
    var symbol: String {
        switch self {
        case .home: "house"
        case .lists: "list.star"
        case .discover: "safari"
        case .map: "map"
        case .profile: "person.crop.circle"
        }
    }
}

/// Push destinations shared by every tab's stack.
enum Route: Hashable {
    case bucketList(UUID)
    case experience(UUID)
    case memory(UUID)
    case profile(UUID)
    case settings
}

/// Modal sheets presented from anywhere.
enum SheetRoute: Identifiable, Hashable {
    case quickAdd
    case newList
    case editList(UUID)
    case newExperience(listID: UUID?, suggestion: ExperienceSuggestion?)
    case editExperience(UUID)
    case completeExperience(UUID)
    case editProfile

    var id: String {
        switch self {
        case .quickAdd: "quickAdd"
        case .newList: "newList"
        case .editList(let id): "editList-\(id)"
        case .newExperience(let id, let s): "newExperience-\(id?.uuidString ?? "")-\(s?.id.uuidString ?? "")"
        case .editExperience(let id): "editExperience-\(id)"
        case .completeExperience(let id): "completeExperience-\(id)"
        case .editProfile: "editProfile"
        }
    }
}

/// Owns tab selection, one navigation path per tab, and the active sheet.
@MainActor
@Observable
final class Router {
    var selectedTab: AppTab = .home
    var paths: [AppTab: [Route]] = [:]
    var sheet: SheetRoute?

    func path(for tab: AppTab) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }

    /// Pushes onto the currently selected tab's stack.
    func push(_ route: Route) {
        paths[selectedTab, default: []].append(route)
    }

    func select(_ tab: AppTab) {
        if tab == selectedTab {
            // Re-tapping the active tab pops to its root, like the system tab bar.
            paths[tab] = []
        } else {
            selectedTab = tab
        }
    }

    func present(_ sheet: SheetRoute) { self.sheet = sheet }
}
