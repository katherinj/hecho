import Foundation

/// Offline stand-in for the AI backend. Deterministic, template-based, with realistic latency.
struct MockAIService: AIService {
    var latency: Duration = .milliseconds(900)

    func journalDraft(_ r: JournalDraftRequest) async throws -> String {
        try await Task.sleep(for: latency)
        let date = r.date.formatted(.dateTime.month(.wide).day().year())
        let place = r.locationName.isEmpty ? "" : " in \(r.locationName)"
        let company: String = switch r.companions.count {
        case 0: "I went on my own, and somehow that made it feel even more mine."
        case 1: "\(r.companions[0]) was there with me, which made all the difference."
        default: "I shared it with \(ListFormatter.localizedString(byJoining: r.companions)), and I can't imagine it any other way."
        }
        let notes = r.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let middle = notes.isEmpty
            ? "There were small moments I want to hold onto — the light, the sounds, the feeling of finally being there."
            : "What I want to remember most: \(notes.prefix(1).lowercased() + notes.dropFirst())\(notes.hasSuffix(".") ? "" : ".")"
        let photos = r.photoData.isEmpty ? "" : " I took \(r.photoData.count) photo\(r.photoData.count == 1 ? "" : "s"), but none of them quite capture it."
        return """
        \(date)\(place).

        Today I finally got to \(r.experienceTitle.prefix(1).lowercased() + r.experienceTitle.dropFirst()). \(company)

        \(middle)\(photos)

        It's been on my list for a long time. Crossing it off felt less like finishing something and more like starting a story I'll keep telling.
        """
    }

    func recommendations(interests: [ExperienceCategory], excludingTitles: Set<String>, limit: Int) async throws -> [ExperienceSuggestion] {
        try await Task.sleep(for: .milliseconds(350))
        let wanted = interests.isEmpty ? ExperienceCategory.allCases : interests
        let pool = SuggestionCatalog.all.filter { wanted.contains($0.category) && !excludingTitles.contains($0.title) }
        // Round-robin across interests so the mix feels personal, not dominated by one category.
        var buckets = Dictionary(grouping: pool, by: \.category)
        var out: [ExperienceSuggestion] = []
        while out.count < limit, !buckets.isEmpty {
            for cat in wanted {
                guard out.count < limit, var items = buckets[cat], !items.isEmpty else { buckets[cat] = nil; continue }
                out.append(items.removeFirst())
                buckets[cat] = items.isEmpty ? nil : items
            }
        }
        return out
    }

    func annualRecap(year: Int, memories: [Memory]) async throws -> String {
        try await Task.sleep(for: latency)
        guard !memories.isEmpty else { return "\(year) is still waiting for its first memory." }
        let places = Set(memories.map(\.locationName).filter { !$0.isEmpty })
        let top = Dictionary(grouping: memories, by: \.category).max { $0.value.count < $1.value.count }?.key
        return "In \(year) you collected \(memories.count) moments across \(places.count) places. Your year leaned toward \(top?.title.lowercased() ?? "adventure") — and your favourite chapter might have been “\(memories[0].title)”."
    }

    func groupSummary(title: String, memories: [Memory], participants: [String]) async throws -> String {
        try await Task.sleep(for: latency)
        let who = participants.isEmpty ? "you" : ListFormatter.localizedString(byJoining: participants)
        return "Together, \(who) have checked off \(memories.count) experiences from “\(title)”. Here's to the next one."
    }

    func interpretSearch(_ query: String) async throws -> SearchIntent {
        let lower = query.lowercased()
        let cats = ExperienceCategory.allCases.filter { lower.contains($0.rawValue) || lower.contains($0.title.lowercased()) }
        let inRange = lower.range(of: " in ")
        let location = inRange.map { String(lower[$0.upperBound...]).trimmingCharacters(in: .whitespaces) }
        let words = lower.split(separator: " ").map(String.init).filter { $0.count > 2 && !["the", "and", "with", "for"].contains($0) }
        return SearchIntent(keywords: words, categories: cats, locationHint: location?.isEmpty == true ? nil : location)
    }
}
