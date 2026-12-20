import AdServices
import Foundation
import os
import StoreKit

/// Learns once per install whether it followed an Apple Ads ad, and reports at most one trial and one paid event.
/// Nothing here may delay launch or a purchase: callers start it with `runInBackground()` and never await it.
@MainActor
final class AttributionReporter {
    private static let sessionsBeforeGivingUp = 3
    private static let hoursBeforeGivingUp = 48.0
    private static let reportingDays = 30.0
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MACROS", category: "Attribution")

    private let store: AttributionStore
    private let tokenSource: () throws -> String
    private let appleLookup: (String) async -> AppleLookupResult
    private let milestoneFacts: () async -> [PurchaseMilestoneFact]
    private let send: (AttributionEvent) async -> SendResult
    private let hasCompletedOnboarding: () -> Bool
    private let now: () -> Date
    private var runTask: Task<Void, Never>?
    private var needsAnotherRun = false

    init(
        store: AttributionStore = AttributionStore(),
        tokenSource: @escaping () throws -> String = { try AAAttribution.attributionToken() },
        appleLookup: @escaping (String) async -> AppleLookupResult = { await AdAttributionClient.live.lookup(token: $0) },
        milestoneFacts: @escaping () async -> [PurchaseMilestoneFact] = AttributionReporter.readCurrentEntitlements,
        send: @escaping (AttributionEvent) async -> SendResult = AttributionEventClient.send,
        hasCompletedOnboarding: @escaping () -> Bool,
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.tokenSource = tokenSource
        self.appleLookup = appleLookup
        self.milestoneFacts = milestoneFacts
        self.send = send
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.now = now
    }

    /// Starts both steps without waiting. A call that arrives while a run is going asks it to go round once more.
    @discardableResult
    func runInBackground() -> Task<Void, Never> {
        if let runTask {
            needsAnotherRun = true
            return runTask
        }
        let task = Task {
            repeat {
                needsAnotherRun = false
                await resolveInstallAttributionIfNeeded()
                await reportMilestonesIfNeeded()
            } while needsAnotherRun && !Task.isCancelled
            runTask = nil
        }
        runTask = task
        return task
    }

    func resolveInstallAttributionIfNeeded() async {
        let firstSeen: Date
        var sessionsTried = 0
        switch store.state {
        case .resolved: return
        case let .pending(seen, tried):
            firstSeen = seen
            sessionsTried = tried
        case nil:
            firstSeen = now()
            store.state = .pending(firstSeen: firstSeen, sessionsTried: 0)
        }

        if let attribution = await lookUpAttribution() {
            resolve(attribution, firstSeen: firstSeen)
            return
        }
        sessionsTried += 1
        let waited = now().timeIntervalSince(firstSeen)
        if sessionsTried >= Self.sessionsBeforeGivingUp || waited >= Self.hoursBeforeGivingUp * 3600 {
            resolve(.unknown, firstSeen: firstSeen)
        } else {
            store.state = .pending(firstSeen: firstSeen, sessionsTried: sessionsTried)
        }
    }

    /// Nil means "try again on a later launch".
    private func lookUpAttribution() async -> AdAttribution? {
        guard let token = try? tokenSource() else { return nil }
        switch await appleLookup(token) {
        case .retryLater: return nil
        case .invalid: return .unknown
        case let .payload(data):
            // A payload we cannot read, or Apple's developer-mode test payload, is never kept as a real campaign.
            return (try? AdAttribution.parse(data)) ?? .unknown
        }
    }

    private func resolve(_ attribution: AdAttribution, firstSeen: Date) {
        store.state = .resolved(attribution, firstSeen: firstSeen)
        // Only the bucket is logged, never a campaign or keyword.
        Self.logger.info("ads=\(attribution.ads.rawValue, privacy: .public)")
    }

    func reportMilestonesIfNeeded() async {
        guard case let .resolved(attribution, firstSeen)? = store.state, hasCompletedOnboarding(),
            now().timeIntervalSince(firstSeen) < Self.reportingDays * 86_400
        else { return }
        let reported = Set(store.reportedMilestones)
        var pending: [PurchaseMilestone: String] = [:]
        for fact in await milestoneFacts() {
            guard let milestone = PurchaseMilestone.classify(fact, firstSeen: firstSeen), !reported.contains(milestone) else { continue }
            pending[milestone] = pending[milestone] ?? fact.productID
        }
        for milestone in [PurchaseMilestone.trialStarted, .paid] {
            guard let product = pending[milestone] else { continue }
            let event = AttributionEvent(milestone: milestone, product: product, attribution: attribution, heard: store.heardAbout)
            switch await send(event) {
            case .accepted, .rejected: store.markReported(milestone)
            case .retryLater: break
            }
        }
    }

    /// Reads StoreKit directly so nothing in the purchase code has to know about attribution.
    static func readCurrentEntitlements() async -> [PurchaseMilestoneFact] {
        var facts: [PurchaseMilestoneFact] = []
        for await result in Transaction.currentEntitlements {
            guard case let .verified(transaction) = result else { continue }
            facts.append(
                PurchaseMilestoneFact(
                    productID: transaction.productID, originalPurchaseDate: transaction.originalPurchaseDate,
                    isFreeTrial: transaction.offer?.paymentMode == .freeTrial,
                    isRevoked: transaction.revocationDate != nil,
                    isFamilyShared: transaction.ownershipType == .familyShared,
                    isProduction: transaction.environment == .production))
        }
        return facts
    }
}
