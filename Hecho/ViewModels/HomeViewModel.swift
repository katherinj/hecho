import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    enum LoadState: Equatable { case loading, loaded, failed(String) }

    private(set) var state: LoadState = .loading
    private(set) var recentMemories: [MemorySummary] = []
    private(set) var upcoming: [Experience] = []
    private(set) var lists: [ListSummary] = []
    private(set) var activity: [ActivityItem] = []
    private(set) var people: [UUID: User] = [:]
    private(set) var suggestions: [ExperienceSuggestion] = []
    private(set) var completedThisYear = 0
    private(set) var totalCompleted = 0
    private(set) var totalExperiences = 0

    private let env: AppEnvironment
    init(env: AppEnvironment) { self.env = env }

    func load() async {
        guard let me = env.session.currentUser else { return }
        if state != .loaded { state = .loading }
        do {
            let myLists = try await env.lists.lists(forMember: me.id)
            let summaries = try await env.summaries(for: myLists)
            let experiences = try await env.experiences.experiences(inLists: myLists.map(\.id))

            let startOfToday = Calendar.current.startOfDay(for: .now)
            upcoming = experiences
                .filter { !$0.isCompleted && ($0.targetDate ?? .distantPast) >= startOfToday }
                .sorted { ($0.targetDate ?? .distantFuture) < ($1.targetDate ?? .distantFuture) }
            totalExperiences = experiences.count
            totalCompleted = experiences.filter(\.isCompleted).count
            let yearStart = Calendar.current.dateInterval(of: .year, for: .now)?.start ?? .now
            completedThisYear = experiences.filter { ($0.completedAt ?? .distantPast) >= yearStart }.count

            // In-progress lists first (has items, not finished), then the rest.
            lists = summaries.sorted { a, b in
                let aActive = a.total > 0 && a.completed < a.total
                let bActive = b.total > 0 && b.completed < b.total
                if aActive != bActive { return aActive }
                return a.list.sortIndex < b.list.sortIndex
            }

            let memories = try await env.memories.memories(by: me.id)
            recentMemories = try await env.memorySummaries(Array(memories.prefix(6)))

            // Activity from people I follow and my collaborators, minus anyone blocked.
            let blocked = try await env.users.blockedUserIDs(for: me.id)
            let collaboratorIDs = summaries.flatMap { $0.members.map(\.id) }
            let circle = Set(me.following + collaboratorIDs).subtracting(blocked).subtracting([me.id])
            activity = try await env.social.activity(for: Array(circle), limit: 6)
            people = try await env.usersByID(activity.map(\.actorID) + collaboratorIDs)

            state = .loaded

            let existing = Set(experiences.map(\.title))
            suggestions = (try? await env.ai.recommendations(interests: me.interests, excludingTitles: existing, limit: 6)) ?? []
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    var overallProgress: Double {
        totalExperiences == 0 ? 0 : Double(totalCompleted) / Double(totalExperiences)
    }
}
