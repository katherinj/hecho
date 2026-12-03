import Foundation
import Observation

@MainActor
@Observable
final class MyListsViewModel {
    enum LoadState: Equatable { case loading, loaded, failed(String) }
    private(set) var state: LoadState = .loading
    private(set) var summaries: [ListSummary] = []
    var searchText = ""
    var categoryFilter: ExperienceCategory?
    var errorMessage: String?

    private let env: AppEnvironment
    init(env: AppEnvironment) { self.env = env }

    var filtered: [ListSummary] {
        summaries.filter { s in
            (categoryFilter == nil || s.list.category == categoryFilter)
                && (searchText.isEmpty
                    || s.list.title.localizedCaseInsensitiveContains(searchText)
                    || s.list.description.localizedCaseInsensitiveContains(searchText))
        }
    }

    var usedCategories: [ExperienceCategory] {
        ExperienceCategory.allCases.filter { c in summaries.contains { $0.list.category == c } }
    }

    func load() async {
        do {
            let lists = try await env.lists.lists(forMember: env.session.userID)
            summaries = try await env.summaries(for: lists)
            state = .loaded
        } catch { state = .failed(error.localizedDescription) }
    }

    func canDelete(_ s: ListSummary) -> Bool { s.list.ownerID == env.session.userID }

    func delete(_ s: ListSummary) async {
        guard canDelete(s) else { errorMessage = "Only the list's owner can delete it."; return }
        do { try await env.lists.delete(listID: s.id) } catch { errorMessage = error.localizedDescription }
    }

    /// Copies the list and its experiences (uncompleted) into a new list owned by the current user.
    func duplicate(_ s: ListSummary) async {
        do {
            let me = env.session.userID
            let copy = BucketList(title: s.list.title + " (copy)", description: s.list.description,
                                  coverImageURL: s.list.coverImageURL, category: s.list.category,
                                  ownerID: me, visibility: .private, sortIndex: -1)
            try await env.lists.save(copy)
            for e in try await env.experiences.experiences(in: s.id) {
                try await env.experiences.save(Experience(
                    bucketListID: copy.id, creatorID: me, title: e.title, description: e.description,
                    category: e.category, locationName: e.locationName, latitude: e.latitude,
                    longitude: e.longitude, estimatedBudget: e.estimatedBudget, notes: e.notes,
                    coverImageURL: e.coverImageURL))
            }
            try await env.lists.reorder([copy.id] + summaries.map(\.id))
        } catch { errorMessage = error.localizedDescription }
    }

    func move(from source: IndexSet, to destination: Int) async {
        var ids = summaries.map(\.id)
        ids.move(fromOffsets: source, toOffset: destination)
        summaries.move(fromOffsets: source, toOffset: destination)
        do { try await env.lists.reorder(ids) } catch { errorMessage = error.localizedDescription }
    }
}
