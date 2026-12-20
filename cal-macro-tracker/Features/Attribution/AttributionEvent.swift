import Foundation

/// The one body the app ever sends. Nil fields are left out of the JSON. There is deliberately no date, country, device,
/// app version, install ID or transaction ID; the worker stamps the day itself.
nonisolated struct AttributionEvent: Encodable, Equatable, Sendable {
    let v = 1
    let event: PurchaseMilestone
    let product: String
    let ads: AdSource
    let campaignId: Int64?
    let adGroupId: Int64?
    let keywordId: Int64?
    let claim: AdClaim?
    let conversion: AdConversion?
    let heard: HeardAbout?

    /// Ad fields are carried only when Apple said the install came from an Apple Ads ad.
    init(milestone: PurchaseMilestone, product: String, attribution: AdAttribution, heard: HeardAbout?) {
        let fromAds = attribution.ads == .appleAds
        event = milestone
        self.product = product
        ads = attribution.ads
        campaignId = fromAds ? attribution.campaignID : nil
        adGroupId = fromAds ? attribution.adGroupID : nil
        keywordId = fromAds ? attribution.keywordID : nil
        claim = fromAds ? attribution.claim : nil
        conversion = fromAds ? attribution.conversion : nil
        self.heard = heard
    }
}

nonisolated enum SendResult: Equatable, Sendable {
    case accepted, rejected, retryLater
}
