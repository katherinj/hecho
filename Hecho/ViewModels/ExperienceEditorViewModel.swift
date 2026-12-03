import Foundation
import Observation
import PhotosUI
import MapKit
import SwiftUI

@MainActor
@Observable
final class ExperienceEditorViewModel {
    var title = ""
    var description = ""
    var category: ExperienceCategory = .travel
    var place: LocationSearchService.Place?
    var hasTargetDate = false
    var targetDate = Calendar.current.date(byAdding: .month, value: 1, to: .now) ?? .now
    var budgetText = ""
    var notes = ""
    var coverURL: URL?
    var participantIDs: Set<UUID> = []
    var listID: UUID?

    private(set) var editableLists: [BucketList] = []
    private(set) var listMembers: [User] = []
    private(set) var existing: Experience?
    private(set) var isSaving = false
    private(set) var isLoadingPhoto = false
    var errorMessage: String?

    let location = LocationSearchService()
    private let env: AppEnvironment
    private let experienceID: UUID?

    init(env: AppEnvironment, experienceID: UUID?, preselectedListID: UUID?, suggestion: ExperienceSuggestion?) {
        self.env = env
        self.experienceID = experienceID
        self.listID = preselectedListID
        if let s = suggestion {
            title = s.title; description = s.detail; category = s.category
            if let lat = s.latitude, let lon = s.longitude, !s.locationName.isEmpty {
                place = .init(name: s.locationName, latitude: lat, longitude: lon)
            }
        }
    }

    var isNew: Bool { experienceID == nil }
    var canSave: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && listID != nil && !isSaving && !isLoadingPhoto }
    var budget: Decimal? {
        let cleaned = budgetText.filter { $0.isNumber || $0 == "." }
        return cleaned.isEmpty ? nil : Decimal(string: cleaned)
    }

    func load() async {
        do {
            let me = env.session.userID
            let lists = try await env.lists.lists(forMember: me)
            var editable: [BucketList] = []
            for list in lists {
                let role = ListPermissions.role(of: me, in: try await env.lists.members(of: list.id))
                if ListPermissions.canEdit(role) || list.ownerID == me { editable.append(list) }
            }
            editableLists = editable

            if let experienceID, existing == nil, let e = try await env.experiences.experience(id: experienceID) {
                existing = e
                title = e.title; description = e.description; category = e.category; notes = e.notes
                coverURL = e.coverImageURL; listID = e.bucketListID
                participantIDs = Set(e.participantIDs)
                if let lat = e.latitude, let lon = e.longitude { place = .init(name: e.locationName, latitude: lat, longitude: lon) }
                else if !e.locationName.isEmpty { location.query = e.locationName }
                hasTargetDate = e.targetDate != nil
                targetDate = e.targetDate ?? targetDate
                budgetText = e.estimatedBudget.map { "\($0)" } ?? ""
            }
            if listID == nil { listID = editableLists.first?.id }
            await loadMembers()
        } catch { errorMessage = error.localizedDescription }
    }

    func loadMembers() async {
        guard let listID else { listMembers = []; return }
        let me = env.session.userID
        let ids = (try? await env.lists.members(of: listID).map(\.userID)) ?? []
        listMembers = ((try? await env.users.users(ids: ids)) ?? []).filter { $0.id != me }
        participantIDs = participantIDs.intersection(Set(listMembers.map(\.id)))
    }

    func choose(_ completion: MKLocalSearchCompletion) async {
        do {
            place = try await location.resolve(completion)
            location.query = ""
        } catch { errorMessage = "Couldn't find that place. Try another search." }
    }

    func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            coverURL = try await env.media.storeImage(data)
        } catch { errorMessage = error.localizedDescription }
    }

    /// Returns the saved experience on success.
    func save() async -> Experience? {
        guard let listID else { return nil }
        isSaving = true
        defer { isSaving = false }
        let me = env.session.userID
        var e = existing ?? Experience(bucketListID: listID, creatorID: me, title: "", category: category)
        e.bucketListID = listID
        e.title = title.trimmingCharacters(in: .whitespaces)
        e.description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        e.category = category
        e.locationName = place?.name ?? location.query.trimmingCharacters(in: .whitespaces)
        e.latitude = place?.latitude
        e.longitude = place?.longitude
        e.targetDate = hasTargetDate ? targetDate : nil
        e.estimatedBudget = budget
        e.notes = notes
        e.coverImageURL = coverURL
        e.participantIDs = Array(participantIDs)
        do {
            try await env.experiences.save(e)
            if existing == nil {
                try await env.social.record(ActivityItem(actorID: me, kind: .addedExperience,
                                                         summary: "added “\(e.title)”", bucketListID: listID, experienceID: e.id))
            }
            return e
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
