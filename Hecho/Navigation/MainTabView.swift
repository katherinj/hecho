import SwiftUI

/// Five independent navigation stacks behind a custom tab bar.
/// All stacks stay alive so each tab keeps its scroll position and history.
struct MainTabView: View {
    @State private var router = Router()

    var body: some View {
        ZStack {
            ForEach(AppTab.allCases) { tab in
                let active = router.selectedTab == tab
                NavigationStack(path: router.path(for: tab)) {
                    root(for: tab)
                        .routeDestinations()
                }
                .opacity(active ? 1 : 0)
                .allowsHitTesting(active)
                .accessibilityHidden(!active)
            }
        }
        .overlay(alignment: .bottom) {
            ScrapbookTabBar(router: router)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .sheet(item: $router.sheet) { sheet in
            SheetDestination(sheet: sheet)
                .environment(router)
        }
        .environment(router)
        .tint(Theme.Colors.accent)
    }

    @ViewBuilder
    private func root(for tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView()
        case .lists: MyListsView()
        case .discover: DiscoverView()
        case .map: MemoryMapView()
        case .profile: ProfileView(userID: nil)
        }
    }
}

extension View {
    /// Registers every push destination. Applied to each tab's root.
    func routeDestinations() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .bucketList(let id): BucketListDetailView(listID: id)
            case .experience(let id): ExperienceDetailView(experienceID: id)
            case .memory(let id): MemoryDetailView(memoryID: id)
            case .profile(let id): ProfileView(userID: id)
            case .settings: SettingsView()
            }
        }
    }
}

/// Builds the view for a sheet route.
struct SheetDestination: View {
    let sheet: SheetRoute

    var body: some View {
        switch sheet {
        case .quickAdd: QuickAddSheet()
        case .newList: ListEditorView(listID: nil)
        case .editList(let id): ListEditorView(listID: id)
        case .newExperience(let listID, let suggestion): ExperienceEditorView(experienceID: nil, preselectedListID: listID, suggestion: suggestion)
        case .editExperience(let id): ExperienceEditorView(experienceID: id, preselectedListID: nil, suggestion: nil)
        case .completeExperience(let id): CompleteExperienceView(experienceID: id)
        case .editProfile: EditProfileView()
        }
    }
}
