import Foundation

/// What Apple says about how this install began. `noAttribution` means Apple answered "not from an Apple Ads ad";
/// `unknown` means we never got a usable answer.
nonisolated enum AdSource: String, Codable, Equatable, Sendable {
    case appleAds = "apple_ads"
    case noAttribution = "none"
    case unknown
}

nonisolated enum AdClaim: String, Codable, Equatable, Sendable {
    case click, impression
}

nonisolated enum AdConversion: String, Codable, Equatable, Sendable {
    case download, redownload, preorder
}

/// The few fields of Apple's AdServices payload that are kept. `orgId`, `adId`, the click and impression dates, the
/// country and the placement are dropped when the payload is parsed, so they can never be stored or sent.
nonisolated struct AdAttribution: Codable, Equatable, Sendable {
    let ads: AdSource
    var campaignID: Int64?
    var adGroupID: Int64?
    var keywordID: Int64?
    var claim: AdClaim?
    var conversion: AdConversion?

    static let unknown = AdAttribution(ads: .unknown)
    static let noAttribution = AdAttribution(ads: .noAttribution)

    /// Apple returns this campaign ID in developer mode.
    static let appleTestCampaignID: Int64 = 1_234_567_890

    private struct Payload: Decodable {
        let attribution: Bool
        let campaignId: Int64?
        let adGroupId: Int64?
        let keywordId: Int64?
        let claimType: String?
        let conversionType: String?
    }

    /// `attribution=false` gives `noAttribution`. Apple's developer-mode test payload gives nil, so it is never kept as a
    /// real campaign. A payload that says it is attributed but names no campaign throws.
    static func parse(_ data: Data) throws -> AdAttribution? {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.attribution else { return .noAttribution }
        guard let campaignID = payload.campaignId else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Attributed payload without a campaignId"))
        }
        if campaignID == appleTestCampaignID { return nil }
        return AdAttribution(
            ads: .appleAds, campaignID: campaignID, adGroupID: payload.adGroupId, keywordID: payload.keywordId,
            claim: payload.claimType.flatMap { AdClaim(rawValue: $0.lowercased()) },
            conversion: payload.conversionType.flatMap { AdConversion(rawValue: $0.lowercased()) })
    }
}

nonisolated enum InstallAttributionState: Codable, Equatable, Sendable {
    case pending(firstSeen: Date, sessionsTried: Int)
    case resolved(AdAttribution, firstSeen: Date)

    var firstSeen: Date {
        switch self {
        case let .pending(firstSeen, _), let .resolved(_, firstSeen): firstSeen
        }
    }
}

/// The optional onboarding answer. It stays on the phone and is only sent inside a trial or purchase event.
nonisolated enum HeardAbout: String, Codable, CaseIterable, Sendable {
    case tiktok, instagram, youtube
    case appStore = "app_store"
    case friend, other
}
