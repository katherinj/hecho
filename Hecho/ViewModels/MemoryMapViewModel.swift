import Foundation
import Observation

@MainActor
@Observable
final class MemoryMapViewModel {
    enum Scope: String, CaseIterable, Identifiable {
        case personal = "Mine", shared = "Shared lists"
        var id: String { rawValue }
    }

    private(set) var memories: [MemorySummary] = []
    private(set) var isLoading = true
    var scope: Scope = .personal
    var category: ExperienceCategory?
    var year: Int?
    var selected: MemorySummary?

    private let env: AppEnvironment
    init(env: AppEnvironment) { self.env = env }

    func load() async {
        let me = env.session.userID
        do {
            var result: [Memory]
            switch scope {
            case .personal:
                result = try await env.memories.memories(by: me)
            case .shared:
                // Memories on lists I collaborate on (with at least one other member).
                let lists = try await env.lists.lists(forMember: me)
                var sharedIDs: [UUID] = []
                for l in lists where try await env.lists.members(of: l.id).count > 1 { sharedIDs.append(l.id) }
                let exps = try await env.experiences.experiences(inLists: sharedIDs)
                result = try await env.memories.memories(forExperiences: exps.map(\.id))
                    .filter { $0.authorID == me || $0.visibility != .private }
            }
            // Only pins with coordinates. Other people's pins only if they opt in to sharing locations.
            var allowedAuthors: Set<UUID> = [me]
            for u in try await env.users.users(ids: Array(Set(result.map(\.authorID)))) where u.shareMemoryLocations {
                allowedAuthors.insert(u.id)
            }
            result = result.filter { $0.latitude != nil && $0.longitude != nil && allowedAuthors.contains($0.authorID) }
            memories = try await env.memorySummaries(result)
        } catch {
            memories = []
        }
        isLoading = false
    }

    var years: [Int] {
        Array(Set(memories.map { Calendar.current.component(.year, from: $0.memory.completionDate) })).sorted(by: >)
    }

    var visible: [MemorySummary] {
        memories.filter { s in
            (category == nil || s.memory.category == category)
                && (year == nil || Calendar.current.component(.year, from: s.memory.completionDate) == year)
        }
    }
}
