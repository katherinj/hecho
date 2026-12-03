import Foundation
import Observation

/// Features that differ between Free and Premium.
enum PremiumFeature: String, CaseIterable, Identifiable {
    case aiJournal, aiRecap, advancedLayouts, expandedStorage, advancedMap, memoryBookExport
    var id: String { rawValue }
    var title: String {
        switch self {
        case .aiJournal: "AI journal drafts"
        case .aiRecap: "AI annual recaps"
        case .advancedLayouts: "Advanced scrapbook layouts"
        case .expandedStorage: "Expanded photo & video storage"
        case .advancedMap: "Advanced map & timeline"
        case .memoryBookExport: "Exportable memory books"
        }
    }
}

enum SubscriptionTier: String { case free, premium }

/// Answers "may the user use this feature?".
///
/// StoreKit 2 integration point: a `StoreKitEntitlementService` would observe
/// `Transaction.currentEntitlements` / `Transaction.updates`, set `tier`, and the rest of
/// the app keeps calling `isUnlocked(_:)` unchanged. No purchases are implemented yet.
@MainActor
@Observable
final class EntitlementService {
    private let defaults: UserDefaults
    private static let previewKey = "entitlements.previewPremium"

    /// Developer toggle so premium features can be exercised before StoreKit exists.
    var previewPremium: Bool {
        didSet { defaults.set(previewPremium, forKey: Self.previewKey) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.previewPremium = defaults.object(forKey: Self.previewKey) as? Bool ?? true
    }

    var tier: SubscriptionTier { previewPremium ? .premium : .free }

    func isUnlocked(_ feature: PremiumFeature) -> Bool { tier == .premium }
}
