import Foundation
import Observation

/// Drives the "Hecho!" moment: marking an experience complete and, optionally,
/// starting a memory for it in the same step.
///
/// Opened in two situations:
/// - the experience isn't done yet → completing it (with or without a memory);
/// - it's already done → adding a memory to it (`isAddingMemoryOnly`).
@MainActor
@Observable
final class CompleteExperienceViewModel {
    enum LoadState: Equatable { case loading, ready, missing, notAllowed, failed(String) }
    enum Outcome: Equatable { case completed, memory(UUID) }

    private(set) var state: LoadState = .loading
    private(set) var experience: Experience?
    private(set) var list: BucketList?
    /// People who could have been there: the experience's participants and the list's members (not me).
    private(set) var companions: [User] = []
    private(set) var isSaving = false
    var errorMessage: String?

    // Form
    var completionDate: Date = .now
    var locationName: String = ""
    /// Saves the experience's coordinate with the memory so it appears on the user's own map.
    /// Whether *other people* see it is governed separately by `User.shareMemoryLocations`.
    var pinOnMap = true
    var taggedIDs: Set<UUID> = []
    var note: String = ""
    var visibility: Visibility = .private

    let experienceID: UUID
    private let env: AppEnvironment
    init(experienceID: UUID, env: AppEnvironment) { self.experienceID = experienceID; self.env = env }

    var isAddingMemoryOnly: Bool { experience?.isCompleted ?? false }
    var hasCoordinate: Bool { experience?.hasCoordinate ?? false }
    var latestAllowedDate: Date { .now }

    func load() async {
        do {
            guard let e = try await env.experiences.experience(id: experienceID) else { state = .missing; return }
            let members = try await env.lists.members(of: e.bucketListID)
            guard ListPermissions.canEdit(ListPermissions.role(of: env.session.userID, in: members)) else {
                state = .notAllowed; return
            }
            experience = e
            list = try await env.lists.list(id: e.bucketListID)
            let me = env.session.userID
            var ids = e.participantIDs
            for m in members where !ids.contains(m.userID) { ids.append(m.userID) }
            ids.removeAll { $0 == me }
            let byID = try await env.usersByID(ids)
            companions = ids.compactMap { byID[$0] }

            completionDate = e.completedAt ?? .now
            locationName = e.locationName
            taggedIDs = Set(e.participantIDs.filter { $0 != me })
            visibility = Self.defaultVisibility(for: list?.visibility)
            state = .ready
        } catch { state = .failed(error.localizedDescription) }
    }

    /// Memories default to the more private of "friends" and the list's own visibility.
    static func defaultVisibility(for listVisibility: Visibility?) -> Visibility {
        listVisibility == .private || listVisibility == nil ? .private : .friends
    }

    /// Marks the experience complete (if it isn't already) and, when `saveMemory` is true,
    /// creates a memory from the form. Returns nil on failure (see `errorMessage`).
    func finish(saveMemory: Bool) async -> Outcome? {
        guard var e = experience, !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        let me = env.session.userID
        let date = min(completionDate, .now)
        do {
            if !e.isCompleted {
                e.isCompleted = true
                e.completedAt = date
                try await env.experiences.save(e)
                experience = e
                try await env.social.record(ActivityItem(actorID: me, kind: .completedExperience,
                                                         summary: "checked off “\(e.title)”",
                                                         bucketListID: e.bucketListID, experienceID: e.id))
            }
            guard saveMemory else { return .completed }

            let place = locationName.trimmingCharacters(in: .whitespacesAndNewlines)
            let keepsCoordinate = pinOnMap && place == e.locationName
            let memory = Memory(experienceID: e.id, authorID: me, title: e.title,
                                journalEntry: note.trimmingCharacters(in: .whitespacesAndNewlines),
                                completionDate: date, locationName: place,
                                latitude: keepsCoordinate ? e.latitude : nil,
                                longitude: keepsCoordinate ? e.longitude : nil,
                                taggedUserIDs: companions.map(\.id).filter(taggedIDs.contains),
                                category: e.category, visibility: visibility)
            try await env.memories.save(memory)
            try await env.social.record(ActivityItem(actorID: me, kind: .createdMemory,
                                                     summary: "saved a memory of “\(e.title)”",
                                                     bucketListID: e.bucketListID, experienceID: e.id,
                                                     memoryID: memory.id))
            return .memory(memory.id)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}

extension AppEnvironment {
    /// Reverts an experience to "not done". Memories already written are kept.
    @MainActor
    func markNotDone(_ experience: Experience) async throws {
        var e = experience
        e.isCompleted = false
        e.completedAt = nil
        try await experiences.save(e)
    }
}
