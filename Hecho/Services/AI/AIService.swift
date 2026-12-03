import Foundation

/// A suggested experience (from AI or the curated catalog).
struct ExperienceSuggestion: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var title: String
    var detail: String
    var category: ExperienceCategory
    var locationName: String = ""
    var latitude: Double? = nil
    var longitude: Double? = nil
}

/// Input for a journal draft. Photos are passed as JPEG data when the provider supports vision.
struct JournalDraftRequest: Sendable {
    var experienceTitle: String
    var notes: String
    var locationName: String
    var date: Date
    var companions: [String]
    var photoData: [Data] = []
}

/// Structured interpretation of a natural-language search ("food adventures in Japan last spring").
struct SearchIntent: Sendable, Equatable {
    var keywords: [String]
    var categories: [ExperienceCategory]
    var locationHint: String?
}

/// All AI capabilities, behind one protocol.
///
/// Security: the app never holds a model-provider API key. `BackendAIService` calls *your*
/// backend with the user's session token; the backend holds the provider key, applies
/// rate limits/entitlements, and calls the model. Output is always a **draft** —
/// UI must require explicit user approval before saving or publishing it.
protocol AIService: Sendable {
    func journalDraft(_ request: JournalDraftRequest) async throws -> String
    func recommendations(interests: [ExperienceCategory], excludingTitles: Set<String>, limit: Int) async throws -> [ExperienceSuggestion]
    func annualRecap(year: Int, memories: [Memory]) async throws -> String
    func groupSummary(title: String, memories: [Memory], participants: [String]) async throws -> String
    func interpretSearch(_ query: String) async throws -> SearchIntent
}

enum AIServiceError: LocalizedError {
    case notConfigured, server(Int), emptyResponse
    var errorDescription: String? {
        switch self {
        case .notConfigured: "AI features aren't connected yet."
        case .server(let code): "The story helper had a problem (\(code)). Please try again."
        case .emptyResponse: "The story helper came back empty. Try adding a few more notes."
        }
    }
}
