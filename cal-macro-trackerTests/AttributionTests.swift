import XCTest

@testable import cal_macro_tracker

/// One test per failure mode in AttributionTests.md. Every dependency is injected: no Apple call, no network, no real StoreKit.
@MainActor
final class AttributionTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: Apple payload (failure modes 1, 2, 3, 16)

    /// 1
    func testAppleDeveloperModeTestPayloadIsNeverACampaign() throws {
        XCTAssertNil(try AdAttribution.parse(fixture("apple-test-payload")))
    }

    /// 2
    func testNotAttributedIsNoneAndAFailedParseIsNotNone() throws {
        XCTAssertEqual(try AdAttribution.parse(fixture("apple-not-attributed")), AdAttribution.noAttribution)
        XCTAssertNotEqual(AdAttribution.noAttribution, AdAttribution.unknown)
        XCTAssertThrowsError(try AdAttribution.parse(Data("{".utf8)))
        XCTAssertThrowsError(try AdAttribution.parse(Data("{\"campaignId\":5}".utf8)))
    }

    /// 3
    func testSearchMatchPayloadWithoutKeywordParses() throws {
        let parsed = try XCTUnwrap(try AdAttribution.parse(fixture("apple-search-match")))
        XCTAssertEqual(parsed.ads, .appleAds)
        XCTAssertEqual(parsed.campaignID, 542_370_539)
        XCTAssertEqual(parsed.adGroupID, 542_317_095)
        XCTAssertNil(parsed.keywordID)
        XCTAssertEqual(parsed.claim, .impression)
        XCTAssertEqual(parsed.conversion, .redownload)
    }

    func testClickPayloadParsesEveryKeptField() throws {
        let parsed = try XCTUnwrap(try AdAttribution.parse(fixture("apple-click")))
        XCTAssertEqual(
            parsed,
            AdAttribution(
                ads: .appleAds, campaignID: 542_370_539, adGroupID: 542_317_095, keywordID: 87_675_432,
                claim: .click, conversion: .download))
    }

    /// 16
    func testStoredAttributionDropsOrganizationAdDatesAndCountry() throws {
        let parsed = try XCTUnwrap(try AdAttribution.parse(fixture("apple-click")))
        let stored = try JSONEncoder().encode(InstallAttributionState.resolved(parsed, firstSeen: start))
        let text = String(decoding: stored, as: UTF8.self)
        for dropped in ["orgId", "adId", "clickDate", "impressionDate", "countryOrRegion", "supplyPlacement", "40669820", "542317136", "US"] {
            XCTAssertFalse(text.contains(dropped), "\(dropped) was stored")
        }
    }

    // MARK: Apple lookup client (4)

    /// 4
    func testNotFoundIsRetriedTwiceWithFiveSecondWaitsThenGivesUp() async {
        let probe = TransportProbe(statuses: [404, 404, 404, 404])
        let result = await probe.client.lookup(token: "token")
        XCTAssertEqual(result, .retryLater)
        XCTAssertEqual(probe.calls, 3)
        XCTAssertEqual(probe.sleeps, [.seconds(5), .seconds(5)])
    }

    func testNotFoundThenPayloadSucceeds() async {
        let probe = TransportProbe(statuses: [404, 404, 200], body: Data("{\"attribution\":false}".utf8))
        let result = await probe.client.lookup(token: "token")
        XCTAssertEqual(result, .payload(Data("{\"attribution\":false}".utf8)))
        XCTAssertEqual(probe.calls, 3)
    }

    func testBadRequestIsInvalidAtOnceAndServerErrorsAreNotRetried() async {
        let invalid = TransportProbe(statuses: [400])
        let invalidResult = await invalid.client.lookup(token: "token")
        XCTAssertEqual(invalidResult, .invalid)
        XCTAssertEqual(invalid.calls, 1)
        for status in [500, 503, 429] {
            let probe = TransportProbe(statuses: [status])
            let result = await probe.client.lookup(token: "token")
            XCTAssertEqual(result, .retryLater, "status \(status)")
            XCTAssertEqual(probe.calls, 1, "status \(status)")
        }
        let failing = TransportProbe(statuses: [], throwing: true)
        let failingResult = await failing.client.lookup(token: "token")
        XCTAssertEqual(failingResult, .retryLater)
        XCTAssertEqual(failing.calls, 1)
    }

    func testLookupRequestIsAPlainTextPostWithTheTokenAndATenSecondTimeout() throws {
        let request = AdAttributionClient.makeRequest(token: "abc")
        XCTAssertEqual(request.url?.absoluteString, "https://api-adservices.apple.com/api/v1/")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "text/plain")
        XCTAssertEqual(request.httpBody, Data("abc".utf8))
        XCTAssertEqual(request.timeoutInterval, 10)
    }

    // MARK: Install resolution (1, 5, 6, 14)

    func testTestPayloadAndBadPayloadAndInvalidResolveToUnknown() async throws {
        for lookup: AppleLookupResult in [.payload(try fixture("apple-test-payload")), .payload(Data("{".utf8)), .invalid] {
            let harness = Harness(start: start, lookup: { _ in lookup })
            await harness.reporter.resolveInstallAttributionIfNeeded()
            XCTAssertEqual(harness.store.state, .resolved(.unknown, firstSeen: start))
        }
    }

    func testRealPayloadAndNotAttributedAreStored() async throws {
        let click = Harness(start: start, lookup: { _ in .payload(try! self.fixture("apple-click")) })
        await click.reporter.resolveInstallAttributionIfNeeded()
        guard case let .resolved(stored, _)? = click.store.state else { return XCTFail("not resolved") }
        XCTAssertEqual(stored.ads, .appleAds)
        XCTAssertEqual(stored.keywordID, 87_675_432)

        let organic = Harness(start: start, lookup: { _ in .payload(try! self.fixture("apple-not-attributed")) })
        await organic.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(organic.store.state, .resolved(.noAttribution, firstSeen: start))
    }

    /// 5
    func testAResolvedInstallNeverAsksAppleAgain() async throws {
        let harness = Harness(start: start, lookup: { _ in .payload(try! self.fixture("apple-not-attributed")) })
        await harness.reporter.resolveInstallAttributionIfNeeded()
        await harness.reporter.resolveInstallAttributionIfNeeded()
        await harness.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(harness.recorder.tokenReads, 1)
        XCTAssertEqual(harness.recorder.lookups, 1)
    }

    /// 6
    func testAFailingLookupGivesUpAfterThreeSessions() async {
        let harness = Harness(start: start, lookup: { _ in .retryLater })
        await harness.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(harness.store.state, .pending(firstSeen: start, sessionsTried: 1))
        await harness.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(harness.store.state, .pending(firstSeen: start, sessionsTried: 2))
        await harness.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(harness.store.state, .resolved(.unknown, firstSeen: start))
    }

    func testATokenErrorCountsAsAFailedSessionAndGivesUpAfter48Hours() async {
        let harness = Harness(start: start, token: .failure(TokenError.unsupported))
        await harness.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(harness.store.state, .pending(firstSeen: start, sessionsTried: 1))
        XCTAssertEqual(harness.recorder.lookups, 0)
        harness.clock.now = start.addingTimeInterval(48 * 3600 - 1)
        await harness.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(harness.store.state, .pending(firstSeen: start, sessionsTried: 2))

        let late = Harness(start: start, token: .failure(TokenError.unsupported))
        await late.reporter.resolveInstallAttributionIfNeeded()
        late.clock.now = start.addingTimeInterval(48 * 3600)
        await late.reporter.resolveInstallAttributionIfNeeded()
        XCTAssertEqual(late.store.state, .resolved(.unknown, firstSeen: start), "48 hours is enough with only two sessions")
    }

    /// 14
    func testAHangingLookupNeverBlocksTheCaller() async throws {
        let entered = expectation(description: "lookup entered")
        let harness = Harness(start: start, lookup: { _ in
            entered.fulfill()
            try? await Task.sleep(for: .seconds(3600))
            return .retryLater
        })
        let task = harness.reporter.runInBackground()
        // The caller got here, with the lookup still running.
        await fulfillment(of: [entered], timeout: 5)
        XCTAssertEqual(harness.store.state, .pending(firstSeen: start, sessionsTried: 0))
        task.cancel()
        await task.value
    }

    func testTriggersDuringARunAreCoalescedAndRunAgainOnce() async {
        let harness = Harness(start: start, lookup: { _ in
            try? await Task.sleep(for: .milliseconds(50))
            return .payload(Data("{\"attribution\":false}".utf8))
        })
        let first = harness.reporter.runInBackground()
        _ = harness.reporter.runInBackground()
        _ = harness.reporter.runInBackground()
        await first.value
        XCTAssertEqual(harness.recorder.lookups, 1)
    }

    // MARK: Milestone rules (7, 8)

    /// 7
    func testRestoredFamilySharedRevokedLegacyAndNonProductionPurchasesAreNotCounted() {
        let first = start
        XCTAssertNil(PurchaseMilestone.classify(fact(product: "fullunlock001"), firstSeen: first))
        XCTAssertNil(PurchaseMilestone.classify(fact(revoked: true), firstSeen: first))
        XCTAssertNil(PurchaseMilestone.classify(fact(familyShared: true), firstSeen: first))
        XCTAssertNil(PurchaseMilestone.classify(fact(production: false), firstSeen: first))
        XCTAssertNil(PurchaseMilestone.classify(fact(product: "macros.pro.weekly"), firstSeen: first))
        XCTAssertNil(PurchaseMilestone.classify(fact(purchasedAt: first.addingTimeInterval(-24 * 3600 - 1)), firstSeen: first))
        XCTAssertEqual(PurchaseMilestone.classify(fact(purchasedAt: first.addingTimeInterval(-24 * 3600)), firstSeen: first), .paid)
    }

    /// 8
    func testAFreeTrialIsATrialAndEverythingElseIsPaid() {
        XCTAssertEqual(PurchaseMilestone.classify(fact(trial: true), firstSeen: start), .trialStarted)
        XCTAssertEqual(PurchaseMilestone.classify(fact(trial: false), firstSeen: start), .paid)
        XCTAssertEqual(PurchaseMilestone.classify(fact(product: "macros.pro.lifetime"), firstSeen: start), .paid)
        XCTAssertEqual(PurchaseMilestone.classify(fact(product: "macros.pro.monthly"), firstSeen: start), .paid)
    }

    func testTheRenewalAfterATrialIsReportedAsPaidOnALaterCall() async {
        let harness = Harness(start: start, facts: [fact(trial: true)])
        await harness.reporter.resolveInstallAttributionIfNeeded()
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(harness.recorder.sent.map(\.event), [.trialStarted])
        harness.recorder.facts = [fact(trial: false)]
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(harness.recorder.sent.map(\.event), [.trialStarted, .paid])
    }

    // MARK: Sending (9, 10, 11, 15)

    /// 9
    func testAnAcceptedMilestoneIsSentOnceAndARetryableOneIsKept() async {
        let accepted = Harness(start: start, facts: [fact(trial: true)])
        await accepted.reporter.resolveInstallAttributionIfNeeded()
        await accepted.reporter.reportMilestonesIfNeeded()
        await accepted.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(accepted.recorder.sent.count, 1)
        XCTAssertEqual(accepted.store.reportedMilestones, [.trialStarted])

        let limited = Harness(start: start, facts: [fact(trial: true)], sendResult: .retryLater)
        await limited.reporter.resolveInstallAttributionIfNeeded()
        await limited.reporter.reportMilestonesIfNeeded()
        XCTAssertTrue(limited.store.reportedMilestones.isEmpty)
        limited.recorder.sendResult = .accepted
        await limited.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(limited.recorder.sent.count, 2)
        XCTAssertEqual(limited.store.reportedMilestones, [.trialStarted])
    }

    /// 10
    func testARejectedEventIsMarkedAndNeverRetried() async {
        let harness = Harness(start: start, facts: [fact(trial: true)], sendResult: .rejected)
        await harness.reporter.resolveInstallAttributionIfNeeded()
        await harness.reporter.reportMilestonesIfNeeded()
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(harness.recorder.sent.count, 1)
        XCTAssertEqual(harness.store.reportedMilestones, [.trialStarted])
    }

    func testStatusMapping() {
        XCTAssertEqual(AttributionEventClient.result(forStatus: 204), .accepted)
        XCTAssertEqual(AttributionEventClient.result(forStatus: 200), .accepted)
        XCTAssertEqual(AttributionEventClient.result(forStatus: 400), .rejected)
        for status in [404, 429, 500, 502, 503] {
            XCTAssertEqual(AttributionEventClient.result(forStatus: status), .retryLater, "status \(status)")
        }
    }

    /// 11
    func testNothingIsSentUntilOnboardingFinishesAndTheAnswerIsIncluded() async {
        let harness = Harness(start: start, facts: [fact(trial: true)], onboardingDone: false)
        harness.defaults.set(HeardAbout.tiktok.rawValue, forKey: AppStorageKeys.heardAbout)
        await harness.reporter.resolveInstallAttributionIfNeeded()
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertTrue(harness.recorder.sent.isEmpty)
        harness.recorder.onboardingDone = true
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(harness.recorder.sent.first?.heard, .tiktok)
    }

    func testNothingIsSentWhileAttributionIsStillPending() async {
        let harness = Harness(start: start, facts: [fact(trial: true)], lookup: { _ in .retryLater })
        await harness.reporter.resolveInstallAttributionIfNeeded()
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertTrue(harness.recorder.sent.isEmpty)
    }

    /// 15
    func testReportingStopsThirtyDaysAfterFirstLaunch() async {
        let harness = Harness(start: start, facts: [fact(trial: true)])
        await harness.reporter.resolveInstallAttributionIfNeeded()
        harness.clock.now = start.addingTimeInterval(30 * 86_400)
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertTrue(harness.recorder.sent.isEmpty)
        harness.clock.now = start.addingTimeInterval(30 * 86_400 - 1)
        await harness.reporter.reportMilestonesIfNeeded()
        XCTAssertEqual(harness.recorder.sent.count, 1)
    }

    // MARK: Event contract (12, 13)

    /// 12
    func testEventsEncodeToExactlyTheSharedFixtureBodies() throws {
        let fixtures = try eventFixtures()
        XCTAssertFalse(fixtures.valid.isEmpty)
        for entry in fixtures.valid {
            let event = try entry.event()
            let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as? NSDictionary
            let expected = try JSONSerialization.jsonObject(with: JSONEncoder().encode(entry.body)) as? NSDictionary
            XCTAssertEqual(encoded, expected, entry.name)
        }
    }

    func testEventKeysAreOnlyTheContractKeys() throws {
        let contract: Set<String> = ["v", "event", "product", "ads", "campaignId", "adGroupId", "keywordId", "claim", "conversion", "heard"]
        let event = AttributionEvent(
            milestone: .trialStarted, product: "macros.pro.yearly",
            attribution: AdAttribution(ads: .appleAds, campaignID: 1, adGroupID: 2, keywordID: 3, claim: .click, conversion: .download),
            heard: .other)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as? [String: Any])
        XCTAssertEqual(Set(object.keys), contract)
        XCTAssertEqual(object["v"] as? Int, 1)
    }

    /// 13
    func testAdFieldsAreDroppedUnlessTheInstallCameFromAppleAds() {
        let stray = AdAttribution(ads: .noAttribution, campaignID: 1, adGroupID: 2, keywordID: 3, claim: .click, conversion: .download)
        let event = AttributionEvent(milestone: .paid, product: "macros.pro.lifetime", attribution: stray, heard: nil)
        XCTAssertEqual(event.ads, .noAttribution)
        XCTAssertNil(event.campaignId)
        XCTAssertNil(event.adGroupId)
        XCTAssertNil(event.keywordId)
        XCTAssertNil(event.claim)
        XCTAssertNil(event.conversion)
    }

    func testRequestIsAJSONPostWithNoIdentifyingHeaders() throws {
        setenv("PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE", "https://worker.test", 1)
        defer { unsetenv("PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE") }
        let event = AttributionEvent(milestone: .paid, product: "macros.pro.lifetime", attribution: .unknown, heard: nil)
        let request = try AttributionEventClient.makeRequest(for: event)
        XCTAssertEqual(request.url?.absoluteString, "https://worker.test/v1/attribution/events")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertNil(request.value(forHTTPHeaderField: "X-MACROS-Install-ID"))
        XCTAssertEqual(request.timeoutInterval, 10)
    }

    func testEveryHeardAboutAnswerMatchesTheWorkerList() {
        XCTAssertEqual(
            HeardAbout.allCases.map(\.rawValue).sorted(),
            ["app_store", "friend", "instagram", "other", "tiktok", "youtube"])
    }

    // MARK: Helpers

    private enum TokenError: Error { case unsupported }

    private func fixture(_ name: String) throws -> Data {
        try Data(contentsOf: fixtureURL(name))
    }

    private func fixtureURL(_ name: String) throws -> URL {
        let bundle = Bundle(for: Self.self)
        return try XCTUnwrap(
            bundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures/attribution")
                ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "attribution")
                ?? bundle.url(forResource: name, withExtension: "json"), "missing fixture \(name)")
    }

    private func fact(
        product: String = "macros.pro.yearly", purchasedAt: Date? = nil, trial: Bool = false, revoked: Bool = false,
        familyShared: Bool = false, production: Bool = true
    ) -> PurchaseMilestoneFact {
        PurchaseMilestoneFact(
            productID: product, originalPurchaseDate: purchasedAt ?? start.addingTimeInterval(60), isFreeTrial: trial,
            isRevoked: revoked, isFamilyShared: familyShared, isProduction: production)
    }

    private struct EventFixtures: Decodable {
        struct Body: Codable {
            let v: Int
            let event: String
            let product: String
            let ads: String
            let campaignId: Int64?
            let adGroupId: Int64?
            let keywordId: Int64?
            let claim: String?
            let conversion: String?
            let heard: String?
        }

        struct Entry: Decodable {
            let name: String
            let body: Body

            func event() throws -> AttributionEvent {
                let attribution = AdAttribution(
                    ads: try XCTUnwrap(AdSource(rawValue: body.ads)), campaignID: body.campaignId, adGroupID: body.adGroupId,
                    keywordID: body.keywordId, claim: body.claim.flatMap(AdClaim.init(rawValue:)),
                    conversion: body.conversion.flatMap(AdConversion.init(rawValue:)))
                return AttributionEvent(
                    milestone: try XCTUnwrap(PurchaseMilestone(rawValue: body.event)), product: body.product,
                    attribution: attribution, heard: body.heard.flatMap(HeardAbout.init(rawValue:)))
            }
        }

        let valid: [Entry]
    }

    private func eventFixtures() throws -> EventFixtures {
        try JSONDecoder().decode(EventFixtures.self, from: fixture("events"))
    }
}

@MainActor
private final class Clock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

@MainActor
private final class Recorder {
    var tokenReads = 0
    var lookups = 0
    var sent: [AttributionEvent] = []
    var facts: [PurchaseMilestoneFact]
    var sendResult: SendResult
    var onboardingDone: Bool

    init(facts: [PurchaseMilestoneFact], sendResult: SendResult, onboardingDone: Bool) {
        self.facts = facts
        self.sendResult = sendResult
        self.onboardingDone = onboardingDone
    }
}

@MainActor
private final class Harness {
    let defaults: UserDefaults
    let store: AttributionStore
    let clock: Clock
    let recorder: Recorder
    let reporter: AttributionReporter

    init(
        start: Date, token: Result<String, Error> = .success("token"), facts: [PurchaseMilestoneFact] = [],
        sendResult: SendResult = .accepted, onboardingDone: Bool = true,
        lookup: @escaping (String) async -> AppleLookupResult = { _ in .payload(Data("{\"attribution\":false}".utf8)) }
    ) {
        let suite = "attribution-tests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        store = AttributionStore(defaults: defaults)
        clock = Clock(start)
        let recorder = Recorder(facts: facts, sendResult: sendResult, onboardingDone: onboardingDone)
        self.recorder = recorder
        let clock = clock
        reporter = AttributionReporter(
            store: store,
            tokenSource: {
                recorder.tokenReads += 1
                return try token.get()
            },
            appleLookup: { token in
                recorder.lookups += 1
                return await lookup(token)
            },
            milestoneFacts: { recorder.facts },
            send: { event in
                recorder.sent.append(event)
                return recorder.sendResult
            },
            hasCompletedOnboarding: { recorder.onboardingDone },
            now: { clock.now })
    }
}

@MainActor
private final class TransportProbe {
    private(set) var calls = 0
    private(set) var sleeps: [Duration] = []
    private var statuses: [Int]
    private let body: Data
    private let throwing: Bool

    init(statuses: [Int], body: Data = Data(), throwing: Bool = false) {
        self.statuses = statuses
        self.body = body
        self.throwing = throwing
    }

    var client: AdAttributionClient {
        AdAttributionClient(
            transport: { _ in
                self.calls += 1
                if self.throwing { throw URLError(.notConnectedToInternet) }
                return (self.body, self.statuses.isEmpty ? 500 : self.statuses.removeFirst())
            },
            sleep: { duration in self.sleeps.append(duration) })
    }
}
