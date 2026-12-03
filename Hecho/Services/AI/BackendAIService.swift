import Foundation

/// Calls Hecho's own backend for AI features. Not active until a backend exists.
///
/// To activate:
/// 1. Deploy endpoints (Spring Boot) — `POST /v1/ai/journal-drafts`, `POST /v1/ai/recommendations`,
///    `POST /v1/ai/recaps`, `POST /v1/ai/group-summaries`, `POST /v1/ai/search-intents`.
/// 2. Store the provider key **server-side only** (e.g. a secrets manager); the server authenticates
///    the user's session token, checks Premium entitlement, and calls the model.
/// 3. Set `HECHO_API_BASE_URL` in the app's build configuration and switch
///    `AppEnvironment.live` to `BackendAIService`.
struct BackendAIService: AIService {
    let baseURL: URL
    /// Returns the current user's session token (from the Keychain). Never a provider API key.
    let sessionToken: @Sendable () async -> String?

    private func post<Body: Encodable, Response: Decodable>(_ path: String, _ body: Body) async throws -> Response {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = await sessionToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder.api.encode(body)
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw AIServiceError.server(code) }
        return try JSONDecoder.api.decode(Response.self, from: data)
    }

    private struct TextResponse: Decodable { let text: String }

    func journalDraft(_ r: JournalDraftRequest) async throws -> String {
        struct Body: Encodable {
            let experienceTitle, notes, locationName: String; let date: Date; let companions: [String]; let photos: [Data]
        }
        let res: TextResponse = try await post("v1/ai/journal-drafts", Body(
            experienceTitle: r.experienceTitle, notes: r.notes, locationName: r.locationName,
            date: r.date, companions: r.companions, photos: r.photoData))
        guard !res.text.isEmpty else { throw AIServiceError.emptyResponse }
        return res.text
    }

    func recommendations(interests: [ExperienceCategory], excludingTitles: Set<String>, limit: Int) async throws -> [ExperienceSuggestion] {
        struct Body: Encodable { let interests: [ExperienceCategory]; let exclude: [String]; let limit: Int }
        return try await post("v1/ai/recommendations", Body(interests: interests, exclude: Array(excludingTitles), limit: limit))
    }

    func annualRecap(year: Int, memories: [Memory]) async throws -> String {
        struct Body: Encodable { let year: Int; let memoryIDs: [UUID] }
        let res: TextResponse = try await post("v1/ai/recaps", Body(year: year, memoryIDs: memories.map(\.id)))
        return res.text
    }

    func groupSummary(title: String, memories: [Memory], participants: [String]) async throws -> String {
        struct Body: Encodable { let title: String; let memoryIDs: [UUID]; let participants: [String] }
        let res: TextResponse = try await post("v1/ai/group-summaries", Body(title: title, memoryIDs: memories.map(\.id), participants: participants))
        return res.text
    }

    func interpretSearch(_ query: String) async throws -> SearchIntent {
        struct Body: Encodable { let query: String }
        struct Res: Decodable { let keywords: [String]; let categories: [ExperienceCategory]; let locationHint: String? }
        let r: Res = try await post("v1/ai/search-intents", Body(query: query))
        return SearchIntent(keywords: r.keywords, categories: r.categories, locationHint: r.locationHint)
    }
}

extension JSONEncoder {
    static let api: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }()
}
extension JSONDecoder {
    static let api: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()
}
