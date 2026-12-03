import Testing
import Foundation
@testable import Hecho

/// The "Hecho!" completion flow: checking an experience off, saving a memory, and reverting.
@MainActor
struct CompletionTests {
    let env = AppEnvironment.preview(onboarded: false)

    /// Signs in a fresh user who owns a list with one experience (with a coordinate) and one friend as editor.
    private func setUp(listVisibility: Visibility = .friends) async throws -> (me: User, friend: User, exp: Experience) {
        let me = User(username: "ana", displayName: "Ana")
        try await env.session.signUp(me)
        let friend = User(username: "ben", displayName: "Ben")
        try await env.users.save(friend)
        let list = BucketList(title: "Trips", category: .travel, ownerID: me.id, visibility: listVisibility)
        try await env.lists.save(list)
        try await env.lists.saveMember(ListMember(bucketListID: list.id, userID: friend.id, role: .editor))
        let exp = Experience(bucketListID: list.id, creatorID: me.id, title: "See the cherry blossoms",
                             category: .travel, locationName: "Kyoto", latitude: 35.0, longitude: 135.7,
                             participantIDs: [friend.id])
        try await env.experiences.save(exp)
        return (me, friend, exp)
    }

    private func loadedModel(_ id: UUID) async -> CompleteExperienceViewModel {
        let m = CompleteExperienceViewModel(experienceID: id, env: env)
        await m.load()
        return m
    }

    @Test func formPrefillsFromTheExperience() async throws {
        let (_, friend, exp) = try await setUp()
        let m = await loadedModel(exp.id)
        #expect(m.state == .ready)
        #expect(m.locationName == "Kyoto")
        #expect(m.taggedIDs == [friend.id])
        #expect(m.companions.map(\.id) == [friend.id])
        #expect(m.visibility == .friends)
        #expect(!m.isAddingMemoryOnly)
    }

    @Test func memoriesFromPrivateListsDefaultToPrivate() async throws {
        let (_, _, exp) = try await setUp(listVisibility: .private)
        #expect(await loadedModel(exp.id).visibility == .private)
        #expect(CompleteExperienceViewModel.defaultVisibility(for: .public) == .friends)
    }

    @Test func checkingOffWithoutAMemoryCompletesOnly() async throws {
        let (_, _, exp) = try await setUp()
        let m = await loadedModel(exp.id)
        let past = Calendar.current.date(byAdding: .day, value: -3, to: .now)!
        m.completionDate = past

        #expect(await m.finish(saveMemory: false) == .completed)
        let saved = try #require(try await env.experiences.experience(id: exp.id))
        #expect(saved.isCompleted)
        #expect(saved.completedAt == past)
        #expect(try await env.memories.memories(forExperiences: [exp.id]).isEmpty)
    }

    @Test func savingAMemoryRecordsTheFormAndActivity() async throws {
        let (me, friend, exp) = try await setUp()
        let m = await loadedModel(exp.id)
        m.note = "  Petals everywhere.  "
        m.visibility = .public

        let outcome = try #require(await m.finish(saveMemory: true))
        guard case .memory(let memoryID) = outcome else { Issue.record("expected a memory"); return }
        let memory = try #require(try await env.memories.memory(id: memoryID))
        #expect(memory.authorID == me.id)
        #expect(memory.title == exp.title)
        #expect(memory.journalEntry == "Petals everywhere.")
        #expect(memory.taggedUserIDs == [friend.id])
        #expect(memory.visibility == .public)
        #expect(memory.latitude == 35.0)

        let kinds = try await env.social.activity(for: [me.id], limit: 10).map(\.kind)
        #expect(kinds.contains(.completedExperience))
        #expect(kinds.contains(.createdMemory))
    }

    @Test func unpinnedOrRenamedPlacesDropTheCoordinate() async throws {
        let (_, _, exp) = try await setUp()
        let unpinned = await loadedModel(exp.id)
        unpinned.pinOnMap = false
        guard case .memory(let a) = try #require(await unpinned.finish(saveMemory: true)) else { return }
        #expect(try await env.memories.memory(id: a)?.latitude == nil)

        let renamed = await loadedModel(exp.id)
        #expect(renamed.isAddingMemoryOnly)
        renamed.locationName = "Somewhere else"
        guard case .memory(let b) = try #require(await renamed.finish(saveMemory: true)) else { return }
        let memory = try #require(try await env.memories.memory(id: b))
        #expect(memory.locationName == "Somewhere else")
        #expect(memory.latitude == nil)
    }

    @Test func addingAMemoryLaterKeepsTheOriginalCompletionDate() async throws {
        let (_, _, exp) = try await setUp()
        let first = await loadedModel(exp.id)
        let past = Calendar.current.date(byAdding: .month, value: -2, to: .now)!
        first.completionDate = past
        _ = await first.finish(saveMemory: false)

        let later = await loadedModel(exp.id)
        #expect(later.completionDate == past)
        _ = await later.finish(saveMemory: true)
        #expect(try await env.experiences.experience(id: exp.id)?.completedAt == past)
    }

    @Test func viewersCannotCompleteExperiences() async throws {
        let (me, _, exp) = try await setUp()
        let viewer = User(username: "cy", displayName: "Cy")
        try await env.session.signUp(viewer)
        try await env.lists.saveMember(ListMember(bucketListID: exp.bucketListID, userID: viewer.id, role: .viewer))
        #expect(await loadedModel(exp.id).state == .notAllowed)
        _ = me
    }

    @Test func markingNotDoneKeepsMemories() async throws {
        let (_, _, exp) = try await setUp()
        _ = await loadedModel(exp.id).finish(saveMemory: true)
        let done = try #require(try await env.experiences.experience(id: exp.id))

        try await env.markNotDone(done)

        let reverted = try #require(try await env.experiences.experience(id: exp.id))
        #expect(!reverted.isCompleted)
        #expect(reverted.completedAt == nil)
        #expect(try await env.memories.memories(forExperiences: [exp.id]).count == 1)
    }
}
