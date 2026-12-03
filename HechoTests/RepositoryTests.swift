import Testing
import Foundation
@testable import Hecho

@MainActor
struct RepositoryTests {
    let env = AppEnvironment.preview(onboarded: false)
    var store: LocalStore { env.localStore }

    private func makeUser(_ name: String) async throws -> User {
        let u = User(username: name.lowercased(), displayName: name)
        try await env.users.save(u)
        return u
    }

    @Test func savingAListCreatesOwnerMembership() async throws {
        let me = try await makeUser("Ana")
        let list = BucketList(title: "Trips", category: .travel, ownerID: me.id)
        try await env.lists.save(list)

        let members = try await env.lists.members(of: list.id)
        #expect(members.count == 1)
        #expect(members.first?.role == .owner)
        #expect(try await env.lists.lists(forMember: me.id).map(\.id) == [list.id])
    }

    @Test func deletingAListCascadesToEverythingItOwns() async throws {
        let me = try await makeUser("Ana")
        let list = BucketList(title: "Trips", category: .travel, ownerID: me.id)
        try await env.lists.save(list)
        let exp = Experience(bucketListID: list.id, creatorID: me.id, title: "Kyoto", category: .travel, isCompleted: true)
        try await env.experiences.save(exp)
        let memory = Memory(experienceID: exp.id, authorID: me.id, title: "Kyoto", completionDate: .now, category: .travel)
        try await env.memories.save(memory)
        try await env.memories.saveMedia([Media(memoryID: memory.id, caption: "Blossoms")])
        try await env.social.addComment(Comment(authorID: me.id, parentType: .memory, parentID: memory.id, content: "Wow"))
        try await env.events.save(ScheduledEvent(experienceID: exp.id, startDate: .now))

        try await env.lists.delete(listID: list.id)

        #expect(try await env.lists.list(id: list.id) == nil)
        #expect(try await env.experiences.experience(id: exp.id) == nil)
        #expect(try await env.memories.memory(id: memory.id) == nil)
        #expect(try await env.memories.media(for: memory.id).isEmpty)
        #expect(try await env.social.comments(on: .memory, id: memory.id).isEmpty)
        #expect(try await env.events.allEvents().isEmpty)
    }

    @Test func ownerCannotBeRemovedFromTheirList() async throws {
        let me = try await makeUser("Ana")
        let list = BucketList(title: "Trips", category: .travel, ownerID: me.id)
        try await env.lists.save(list)
        let owner = try #require(try await env.lists.members(of: list.id).first)
        await #expect(throws: RepositoryError.self) { try await env.lists.removeMember(id: owner.id) }
    }

    @Test func followAndBlockKeepBothSidesInSync() async throws {
        let a = try await makeUser("Ana"), b = try await makeUser("Ben")
        try await env.users.follow(b.id, by: a.id)
        #expect(try await env.users.user(id: a.id)?.following == [b.id])
        #expect(try await env.users.user(id: b.id)?.followers == [a.id])

        try await env.users.block(b.id, by: a.id)
        #expect(try await env.users.user(id: a.id)?.following.isEmpty == true)
        #expect(try await env.users.user(id: b.id)?.followers.isEmpty == true)
        #expect(try await env.users.blockedUserIDs(for: a.id) == [b.id])
    }

    @Test func toggleReactionAddsThenRemoves() async throws {
        let me = try await makeUser("Ana")
        let id = UUID()
        try await env.social.toggleReaction(.love, on: .memory, id: id, by: me.id)
        #expect(try await env.social.reactions(on: .memory, id: id).count == 1)
        try await env.social.toggleReaction(.love, on: .memory, id: id, by: me.id)
        #expect(try await env.social.reactions(on: .memory, id: id).isEmpty)
    }

    @Test func sampleDataSeedsAndMarksSampleProfiles() throws {
        let me = User(username: "me", displayName: "Me")
        try SampleData.seed(into: store, me: me)
        let users = try store.fetch(nil as Predicate<UserEntity>?).map(\.domain)
        #expect(users.filter { !$0.isSampleProfile }.map(\.id) == [me.id])
        #expect(users.count == SampleData.friends.count + 1)
    }
}

struct PermissionTests {
    @Test func rolesMapToCapabilities() {
        #expect(ListPermissions.canEdit(.owner))
        #expect(ListPermissions.canEdit(.editor))
        #expect(!ListPermissions.canEdit(.viewer))
        #expect(!ListPermissions.canEdit(nil))
        #expect(ListPermissions.canManageMembers(.owner))
        #expect(!ListPermissions.canManageMembers(.editor))
    }
}

struct MockAITests {
    let ai = MockAIService(latency: .zero)

    @Test func journalDraftUsesNotesAndCompanions() async throws {
        let draft = try await ai.journalDraft(JournalDraftRequest(
            experienceTitle: "See the northern lights", notes: "It was silent and green",
            locationName: "Tromsø", date: .now, companions: ["Maya"]))
        #expect(draft.contains("Tromsø"))
        #expect(draft.contains("Maya"))
        #expect(draft.contains("silent and green"))
    }

    @Test func recommendationsRespectInterestsAndExclusions() async throws {
        let excluded = "Go skydiving"
        let recs = try await ai.recommendations(interests: [.adventure, .food], excludingTitles: [excluded], limit: 4)
        #expect(recs.count == 4)
        #expect(recs.allSatisfy { [.adventure, .food].contains($0.category) })
        #expect(!recs.contains { $0.title == excluded })
    }
}
