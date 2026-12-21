import XCTest

@testable import cal_macro_tracker

/// One test per failure mode in ActiveDayTests.md (items 1 to 18). Every dependency is injected: no network, no clock.
@MainActor
final class ActiveDayTests: XCTestCase {
    private let installMonday = "2026-12-21T09:00:00Z"

    // MARK: Cohort (1, 2, 3)

    /// 1
    func testAnUpgradedUserNeverGetsACohort() async {
        let harness = Harness(now: installMonday, onboardingDone: true)
        harness.reporter.recordFirstRunIfNeeded()
        XCTAssertNil(harness.store.cohort)
        harness.recorder.onboardingDone = false
        harness.reporter.recordFirstRunIfNeeded()
        XCTAssertNil(harness.store.cohort, "a later launch must not create one")
        harness.recorder.onboardingDone = true
        for day in [0, 1, 7, 30] {
            harness.clock.now = date(installMonday).addingTimeInterval(Double(day) * 86_400)
            harness.reporter.recordLog()
            await harness.reporter.flushPending()
        }
        XCTAssertTrue(harness.recorder.sent.isEmpty)
    }

    /// 2
    func testAFreshInstallKeepsItsCohortAcrossLaterLaunches() {
        let harness = Harness(now: installMonday, onboardingDone: false)
        harness.reporter.recordFirstRunIfNeeded()
        let first = harness.store.cohort
        XCTAssertEqual(first, ActiveDayCohort(installDay: "2026-12-21", cohortWeek: "2026-12-21"))
        harness.clock.now = date("2027-01-05T09:00:00Z")
        harness.reporter.recordFirstRunIfNeeded()
        XCTAssertEqual(harness.store.cohort, first)
    }

    /// 3
    func testCohortWeekIsTheUTCMondayOfTheInstallWeek() {
        let cases: [(String, String)] = [
            ("2026-12-20T23:59:00Z", "2026-12-14"),
            ("2026-12-21T00:00:00Z", "2026-12-21"),
            ("2026-12-27T23:59:59Z", "2026-12-21"),
            ("2026-12-28T00:00:00Z", "2026-12-28")
        ]
        for (installed, week) in cases {
            let harness = Harness(now: installed, onboardingDone: false)
            harness.reporter.recordFirstRunIfNeeded()
            XCTAssertEqual(harness.store.cohort?.cohortWeek, week, installed)
        }
        // Sunday evening in Los Angeles is already Monday in UTC. The local install day stays Sunday.
        let la = Harness(now: "2026-12-21T02:00:00Z", onboardingDone: false, timeZone: "America/Los_Angeles")
        la.reporter.recordFirstRunIfNeeded()
        XCTAssertEqual(la.store.cohort, ActiveDayCohort(installDay: "2026-12-20", cohortWeek: "2026-12-21"))
    }

    // MARK: Day number (4, 5, 6, 12)

    /// 4
    func testDaysAreLocalCalendarDaysNotTwentyFourHourBlocks() async {
        let midnight = Harness(now: "2026-12-21T07:50:00Z", onboardingDone: false, timeZone: "America/Los_Angeles")
        midnight.reporter.recordFirstRunIfNeeded()
        midnight.recorder.onboardingDone = true
        midnight.clock.now = date("2026-12-21T08:10:00Z")
        midnight.reporter.recordLog()
        await midnight.reporter.flushPending()
        XCTAssertEqual(midnight.recorder.sent.map(\.day), [1], "20 minutes later but past local midnight")

        let sameDay = Harness(now: "2026-12-21T07:50:00Z", onboardingDone: false, timeZone: "America/Los_Angeles")
        sameDay.reporter.recordFirstRunIfNeeded()
        sameDay.recorder.onboardingDone = true
        sameDay.clock.now = date("2026-12-21T07:55:00Z")
        sameDay.reporter.recordLog()
        await sameDay.reporter.flushPending()
        XCTAssertEqual(sameDay.recorder.sent.map(\.day), [0])
    }

    /// 4, across the 2026 US spring-forward (March 8)
    func testADaylightSavingChangeDoesNotMoveADay() async {
        let harness = Harness(now: "2026-03-08T01:00:00Z", onboardingDone: false, timeZone: "America/New_York")
        harness.reporter.recordFirstRunIfNeeded()
        XCTAssertEqual(harness.store.cohort?.installDay, "2026-03-07")
        harness.recorder.onboardingDone = true
        harness.clock.now = date("2026-03-08T16:00:00Z")
        harness.reporter.recordLog()
        harness.clock.now = date("2026-03-14T04:30:00Z")
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.sent.map(\.day).sorted(), [1, 7])
    }

    /// 5
    func testOnlyDaysZeroOneSevenAndThirtySend() async {
        let harness = Harness(now: installMonday, onboardingDone: false)
        harness.reporter.recordFirstRunIfNeeded()
        harness.recorder.onboardingDone = true
        for offset in 0...35 {
            harness.clock.now = date(installMonday).addingTimeInterval(Double(offset) * 86_400 + 3_600)
            harness.reporter.recordLog()
            await harness.reporter.flushPending()
        }
        XCTAssertEqual(harness.recorder.sent.map(\.day), [0, 1, 7, 30])
        XCTAssertEqual(Set(harness.recorder.sent.map(\.cohortWeek)), ["2026-12-21"])
    }

    /// 6
    func testAMissedDayIsNeverSentLater() async {
        let harness = Harness(now: installMonday, onboardingDone: false)
        harness.reporter.recordFirstRunIfNeeded()
        harness.recorder.onboardingDone = true
        for offset in [2, 3, 6] {
            harness.clock.now = date(installMonday).addingTimeInterval(Double(offset) * 86_400)
            harness.reporter.recordLog()
            await harness.reporter.flushPending()
        }
        XCTAssertTrue(harness.recorder.sent.isEmpty)
        XCTAssertTrue(harness.store.pendingDays.isEmpty)
    }

    /// 12
    func testAClockBeforeTheInstallDaySendsNothing() async {
        let harness = Harness(now: installMonday, onboardingDone: false)
        harness.reporter.recordFirstRunIfNeeded()
        harness.recorder.onboardingDone = true
        harness.clock.now = date("2026-12-19T09:00:00Z")
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        XCTAssertTrue(harness.recorder.sent.isEmpty)
        XCTAssertTrue(harness.store.pendingDays.isEmpty)
    }

    // MARK: Dedupe and retry (7, 8, 9, 10, 18)

    /// 7
    func testSameDayLogsAndLaterLaunchesSendADayOnce() async {
        let harness = freshInstall()
        for _ in 0..<3 {
            harness.reporter.recordLog()
            await harness.reporter.flushPending()
        }
        harness.reporter.recordFirstRunIfNeeded()
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.sent.map(\.day), [0])
        XCTAssertEqual(harness.store.reportedDays, [0])
        XCTAssertTrue(harness.store.pendingDays.isEmpty)
    }

    /// 8
    func testAnOfflineSendStaysPendingThenSendsOnceAfterTheNetworkReturns() async {
        let harness = freshInstall(offsetDays: 1)
        harness.recorder.result = .retryLater
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.store.pendingDays, [1])
        XCTAssertTrue(harness.store.reportedDays.isEmpty)
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.attempts, 2, "one attempt per trigger while offline")
        harness.recorder.result = .accepted
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.attempts, 3)
        await harness.reporter.flushPending()
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.attempts, 3, "nothing after the accepted send")
        XCTAssertEqual(harness.store.reportedDays, [1])
    }

    func testOneOfflineRunMakesOneAttemptEvenWithTwoPendingDays() async {
        let harness = freshInstall()
        harness.recorder.result = .retryLater
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        harness.clock.now = date(installMonday).addingTimeInterval(86_400 + 3_600)
        harness.reporter.recordLog()
        let before = harness.recorder.attempts
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.attempts, before + 1)
        XCTAssertEqual(harness.store.pendingDays, [0, 1])
        harness.recorder.result = .accepted
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.sent.map(\.day).suffix(2), [0, 1])
        XCTAssertTrue(harness.store.pendingDays.isEmpty)
    }

    /// 9
    func testARejectedDayIsFinalAndARetryableOneIsNot() async {
        let rejected = freshInstall()
        rejected.recorder.result = .rejected
        rejected.reporter.recordLog()
        await rejected.reporter.flushPending()
        await rejected.reporter.flushPending()
        XCTAssertEqual(rejected.recorder.attempts, 1)
        XCTAssertEqual(rejected.store.reportedDays, [0])
        XCTAssertTrue(rejected.store.pendingDays.isEmpty)

        let retry = freshInstall()
        retry.recorder.result = .retryLater
        retry.reporter.recordLog()
        await retry.reporter.flushPending()
        XCTAssertEqual(retry.store.pendingDays, [0])
        XCTAssertTrue(retry.store.reportedDays.isEmpty)
    }

    /// 10
    func testAPendingDayIsRetriedUntilThirtySevenDaysAfterTheCohortWeekThenDropped() async {
        let last = freshInstall()
        last.recorder.result = .retryLater
        last.reporter.recordLog()
        await last.reporter.flushPending()
        last.recorder.result = .accepted
        last.clock.now = date("2027-01-27T23:00:00Z")
        await last.reporter.flushPending()
        XCTAssertEqual(last.store.reportedDays, [0], "day 37 after the Monday still sends")

        let late = freshInstall()
        late.recorder.result = .retryLater
        late.reporter.recordLog()
        await late.reporter.flushPending()
        late.recorder.result = .accepted
        late.clock.now = date("2027-01-28T00:00:00Z")
        let before = late.recorder.attempts
        await late.reporter.flushPending()
        XCTAssertEqual(late.recorder.attempts, before)
        XCTAssertTrue(late.store.pendingDays.isEmpty)
    }

    /// 18
    func testADayStaysPendingWhileTheSendIsRunning() async {
        let entered = expectation(description: "send entered")
        let harness = freshInstall()
        harness.recorder.hold = {
            entered.fulfill()
            try? await Task.sleep(for: .milliseconds(200))
        }
        harness.reporter.recordLog()
        let task = harness.reporter.runInBackground()
        await fulfillment(of: [entered], timeout: 5)
        XCTAssertEqual(harness.store.pendingDays, [0], "written before the send")
        XCTAssertTrue(harness.store.reportedDays.isEmpty)
        await task.value
        XCTAssertEqual(harness.store.reportedDays, [0])
        XCTAssertTrue(harness.store.pendingDays.isEmpty)
    }

    // MARK: Onboarding (11)

    /// 11
    func testNothingIsRecordedOrSentBeforeOnboardingFinishes() async {
        let harness = Harness(now: installMonday, onboardingDone: false)
        harness.reporter.recordFirstRunIfNeeded()
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        XCTAssertTrue(harness.store.pendingDays.isEmpty)
        XCTAssertTrue(harness.recorder.sent.isEmpty)
        harness.recorder.onboardingDone = true
        harness.reporter.recordLog()
        await harness.reporter.flushPending()
        XCTAssertEqual(harness.recorder.sent.map(\.day), [0])
    }

    // MARK: Contract (13, 14)

    /// 13
    func testTheBodyIsExactlyTheContract() throws {
        let event = ActiveDayEvent(day: 7, cohortWeek: "2026-12-14")
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as? NSDictionary)
        XCTAssertEqual(object, ["v": 1, "event": "active_day", "day": 7, "cohortWeek": "2026-12-14"] as NSDictionary)
    }

    /// 14
    func testTheGeneralizedClientKeepsThePurchaseBytesRouteTimeoutAndHeaders() throws {
        setenv("PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE", "https://worker.test", 1)
        defer { unsetenv("PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE") }
        let purchase = AttributionEvent(
            milestone: .trialStarted, product: "macros.pro.yearly",
            attribution: AdAttribution(ads: .appleAds, campaignID: 1, adGroupID: 2, keywordID: 3, claim: .click, conversion: .download),
            heard: .tiktok)
        let active = ActiveDayEvent(day: 1, cohortWeek: "2026-12-21")
        for (request, expected) in [
            (try AttributionEventClient.makeRequest(for: purchase), try JSONEncoder().encode(purchase)),
            (try AttributionEventClient.makeRequest(for: active), try JSONEncoder().encode(active))
        ] {
            XCTAssertEqual(request.url?.absoluteString, "https://worker.test/v1/attribution/events")
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.timeoutInterval, 10)
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
            XCTAssertEqual(request.allHTTPHeaderFields?.keys.sorted(), ["Accept", "Content-Type", "User-Agent"])
            let body = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? NSDictionary
            XCTAssertEqual(body, try JSONSerialization.jsonObject(with: expected) as? NSDictionary)
        }
    }

    // MARK: Never blocks (15, 16)

    /// 15
    func testAHangingSendNeverBlocksTheCaller() async {
        let entered = expectation(description: "send entered")
        let harness = freshInstall()
        harness.recorder.hold = {
            entered.fulfill()
            try? await Task.sleep(for: .seconds(3600))
        }
        harness.reporter.logInBackground()
        await fulfillment(of: [entered], timeout: 5)
        XCTAssertEqual(harness.store.pendingDays, [0])
        harness.reporter.runInBackground().cancel()
    }

    /// 16
    func testTriggersDuringARunSendTheDayOnce() async {
        let harness = freshInstall()
        harness.recorder.hold = { try? await Task.sleep(for: .milliseconds(50)) }
        harness.reporter.recordLog()
        let first = harness.reporter.runInBackground()
        harness.reporter.logInBackground()
        harness.reporter.runInBackground()
        harness.reporter.logInBackground()
        await first.value
        XCTAssertEqual(harness.recorder.sent.map(\.day), [0])
    }

    // MARK: Helpers

    private func freshInstall(offsetDays: Int = 0) -> Harness {
        let harness = Harness(now: installMonday, onboardingDone: false)
        harness.reporter.recordFirstRunIfNeeded()
        harness.recorder.onboardingDone = true
        harness.clock.now = date(installMonday).addingTimeInterval(Double(offsetDays) * 86_400 + 3_600)
        return harness
    }

    private func date(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso)!
    }
}

@MainActor
private final class Clock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

@MainActor
private final class Recorder {
    var sent: [ActiveDayEvent] = []
    var attempts = 0
    var result: SendResult = .accepted
    var onboardingDone: Bool
    var hold: (@Sendable () async -> Void)?

    init(onboardingDone: Bool) { self.onboardingDone = onboardingDone }
}

@MainActor
private final class Harness {
    let store: ActiveDayStore
    let clock: Clock
    let recorder: Recorder
    let reporter: ActiveDayReporter

    init(now: String, onboardingDone: Bool, timeZone: String = "UTC") {
        let suite = "active-day-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        store = ActiveDayStore(defaults: defaults)
        clock = Clock(ISO8601DateFormatter().date(from: now)!)
        let recorder = Recorder(onboardingDone: onboardingDone)
        self.recorder = recorder
        let clock = clock
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZone)!
        reporter = ActiveDayReporter(
            store: store,
            send: { event in
                recorder.attempts += 1
                if let hold = recorder.hold { await hold() }
                if recorder.result == .accepted || recorder.result == .rejected { recorder.sent.append(event) }
                return recorder.result
            },
            hasCompletedOnboarding: { recorder.onboardingDone },
            now: { clock.now },
            calendar: calendar)
    }
}
