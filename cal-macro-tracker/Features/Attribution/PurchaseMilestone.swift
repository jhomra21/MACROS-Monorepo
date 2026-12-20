import Foundation

nonisolated enum PurchaseMilestone: String, Codable, Equatable, Sendable {
    case trialStarted = "trial_started"
    case paid
}

nonisolated struct PurchaseMilestoneFact: Equatable, Sendable {
    let productID: String
    let originalPurchaseDate: Date
    let isFreeTrial: Bool
    let isRevoked: Bool
    let isFamilyShared: Bool
    let isProduction: Bool
}

extension PurchaseMilestone {
    /// Purchases older than this before the first launch are restores or reinstalls, not new customers.
    static let restoreWindow: TimeInterval = 24 * 3600

    /// Nil for the legacy full unlock, revoked, family-shared and non-production purchases, and for purchases made more
    /// than 24 hours before this install's first launch.
    static func classify(_ fact: PurchaseMilestoneFact, firstSeen: Date) -> PurchaseMilestone? {
        guard ProPlan.allCases.contains(where: { $0.productID == fact.productID }),
            !fact.isRevoked, !fact.isFamilyShared, fact.isProduction,
            fact.originalPurchaseDate >= firstSeen.addingTimeInterval(-restoreWindow)
        else { return nil }
        return fact.isFreeTrial ? .trialStarted : .paid
    }
}
