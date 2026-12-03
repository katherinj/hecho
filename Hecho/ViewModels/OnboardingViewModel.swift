import Foundation
import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class OnboardingViewModel {
    enum Step: Int, CaseIterable { case welcome, purpose, interests, profile, invite }

    /// Stable ID for the account being created (keeps preview colours/art steady).
    let draftID = UUID()
    var step: Step = .welcome
    var interests: Set<ExperienceCategory> = []
    var displayName = ""
    var username = ""
    var biography = ""
    var includeSampleContent = true
    var photoItem: PhotosPickerItem? {
        didSet { Task { await loadPhoto() } }
    }
    private(set) var profileImageURL: URL?
    private(set) var isLoadingPhoto = false
    private(set) var isFinishing = false
    var errorMessage: String?

    private let env: AppEnvironment
    init(env: AppEnvironment) { self.env = env }

    // MARK: Validation

    static let usernameRule = /^[a-z0-9._]{3,24}$/

    var normalizedUsername: String {
        username.trimmingCharacters(in: .whitespaces).lowercased().replacingOccurrences(of: "@", with: "")
    }

    var usernameError: String? {
        guard !username.isEmpty else { return nil }
        return normalizedUsername.wholeMatch(of: Self.usernameRule) == nil
            ? "3–24 characters: letters, numbers, dots or underscores." : nil
    }

    var canContinueFromProfile: Bool {
        !displayName.trimmingCharacters(in: .whitespaces).isEmpty
            && !username.isEmpty && usernameError == nil
    }

    var previewUser: User {
        User(id: draftID, username: normalizedUsername.isEmpty ? "you" : normalizedUsername,
             displayName: displayName.isEmpty ? "You" : displayName,
             profileImageURL: profileImageURL)
    }

    // MARK: Navigation

    func next() {
        guard let nextStep = Step(rawValue: step.rawValue + 1) else { return }
        // Pre-fill a username suggestion from the display name.
        if nextStep == .invite, username.isEmpty { suggestUsername() }
        step = nextStep
    }

    func back() {
        guard let prev = Step(rawValue: step.rawValue - 1) else { return }
        step = prev
    }

    func suggestUsername() {
        guard username.isEmpty else { return }
        let base = displayName.lowercased().filter { $0.isLetter || $0.isNumber }
        if base.count >= 3 { username = String(base.prefix(20)) }
    }

    private func loadPhoto() async {
        guard let item = photoItem else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            profileImageURL = try await env.media.storeImage(data)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Finish

    /// Creates the profile; optionally seeds example content.
    func finish(skipping: Bool = false) async {
        isFinishing = true
        defer { isFinishing = false }
        var user = skipping ? SampleData.defaultMe : User(
            id: draftID,
            username: normalizedUsername,
            displayName: displayName.trimmingCharacters(in: .whitespaces),
            biography: biography.trimmingCharacters(in: .whitespacesAndNewlines),
            profileImageURL: profileImageURL,
            interests: ExperienceCategory.allCases.filter(interests.contains))
        if skipping { user.id = UUID() }
        do {
            if skipping || includeSampleContent {
                try SampleData.seed(into: env.localStore, me: user)
                // Seeding stores the user (with sample follows); sign in as them.
                try await env.session.signUp(try await env.users.user(id: user.id) ?? user)
            } else {
                try await env.session.signUp(user)
            }
            env.session.hasCompletedOnboarding = true
        } catch {
            errorMessage = "We couldn't create your scrapbook. \(error.localizedDescription)"
        }
    }

    var inviteMessage: String {
        let name = displayName.isEmpty ? "I" : displayName
        return "\(name) started a scrapbook of things to do together on Hecho — collect moments, not things. Join me?"
    }
}
