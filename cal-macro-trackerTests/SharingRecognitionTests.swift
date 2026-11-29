import XCTest
@testable import cal_macro_tracker

/// Failure list: docs/plans/active/sharing-implementation-tracker.md, "Badges and streaks".
final class SharingRecognitionTests: XCTestCase {
    private let today = "2026-11-28"

    private func decode<Value: Decodable>(_ type: Value.Type, _ json: String) throws -> Value {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    private func personJSON(extra: String = "") -> String {
        """
        {"relationshipId":"r","profileId":"p","displayName":"Alex","incomingActive":true,"outgoingActive":true,
         "scope":{"macros":true},"snapshot":null,"foodsShared":false,"outgoingScope":"macros",
         "connectionPaused":false\(extra)}
        """
    }

    // MARK: Decoding (old backend, new backend, garbage)

    func testDashboardWithoutRecognitionDecodes() throws {
        let dashboard = try decode(SharingDashboard.self, "{\"people\":[\(personJSON())]}")
        XCTAssertNil(dashboard.people[0].recognition)
    }

    func testDashboardDecodesRecognition() throws {
        let extra = ",\"recognition\":{\"day\":\"2026-11-28\",\"badgeDays\":30,\"streakDays\":34}"
        let person = try decode(SharingPerson.self, personJSON(extra: extra))
        XCTAssertEqual(person.recognition, SharedRecognition(day: today, badgeDays: 30, streakDays: 34))
    }

    func testDecoderDropsInvalidValuesInsteadOfFailingTheDashboard() throws {
        let unknownBadge = try decode(
            SharingPerson.self, personJSON(extra: ",\"recognition\":{\"day\":\"\(today)\",\"badgeDays\":8,\"streakDays\":5}")
        )
        XCTAssertNil(unknownBadge.recognition?.badge)
        XCTAssertEqual(unknownBadge.recognition?.streakDays, 5)
        let hugeStreak = try decode(
            SharingPerson.self, personJSON(extra: ",\"recognition\":{\"day\":\"\(today)\",\"badgeDays\":7,\"streakDays\":99999}")
        )
        XCTAssertEqual(hugeStreak.recognition?.badgeDays, 7)
        XCTAssertNil(hugeStreak.recognition?.streakDays)
        for garbage in ["\"nope\"", "{\"day\":5}", "{\"badgeDays\":7}", "{\"day\":\"\(today)\"}", "[]", "null"] {
            let person = try decode(SharingPerson.self, personJSON(extra: ",\"recognition\":\(garbage)"))
            XCTAssertNil(person.recognition, garbage)
            XCTAssertEqual(person.displayName, "Alex")
        }
    }

    func testPersonDayDecodesWithAndWithoutRecognition() throws {
        let old = try decode(SharingPersonDay.self, "{\"visibility\":\"shared\",\"snapshot\":null,\"foods\":[]}")
        XCTAssertNil(old.recognition)
        let new = try decode(
            SharingPersonDay.self,
            "{\"visibility\":\"shared\",\"snapshot\":null,\"foods\":[],\"recognition\":{\"day\":\"\(today)\",\"streakDays\":3}}"
        )
        XCTAssertEqual(new.recognition?.streakDays, 3)
    }

    func testWidgetDayDecodesWithAndWithoutRecognition() throws {
        let old = try decode(SharedWidgetPersonDay.self, "{\"visibility\":\"shared\",\"snapshot\":null}")
        XCTAssertNil(old.recognition)
        let new = try decode(
            SharedWidgetPersonDay.self,
            "{\"visibility\":\"shared\",\"snapshot\":null,\"recognition\":{\"day\":\"\(today)\",\"badgeDays\":90}}"
        )
        XCTAssertEqual(new.recognition?.badge, .threeMonths)
        let garbage = try decode(SharedWidgetPersonDay.self, "{\"visibility\":\"shared\",\"recognition\":{\"day\":1}}")
        XCTAssertNil(garbage.recognition)
        XCTAssertEqual(garbage.visibility, .shared)
    }

    func testWidgetCacheWithoutRecognitionStillDecodes() throws {
        let snapshot = SharedWidgetSnapshot(
            day: today, calories: 1, protein: 1, carbs: 1, fat: 1, entryCount: 1, updatedAt: 1,
            calorieGoal: nil, proteinGoal: nil, carbsGoal: nil, fatGoal: nil
        )
        let withRecognition = SharedPersonWidgetCache(
            snapshot: snapshot, fetchedAt: Date(timeIntervalSince1970: 5),
            recognition: SharedRecognition(day: today, badgeDays: 7, streakDays: 9)
        )
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(withRecognition)) as? [String: Any]
        )
        object["recognition"] = nil
        let legacy = try JSONDecoder().decode(
            SharedPersonWidgetCache.self, from: JSONSerialization.data(withJSONObject: object)
        )
        XCTAssertNil(legacy.recognition)
        let roundTrip = try JSONDecoder().decode(SharedPersonWidgetCache.self, from: JSONEncoder().encode(withRecognition))
        XCTAssertEqual(roundTrip.recognition?.streakDays, 9)
    }

    // MARK: Display text

    func testFreshAndStaleStreakText() {
        let fresh = SharedRecognition(day: today, badgeDays: 30, streakDays: 34)
        XCTAssertEqual(fresh.streakText(today: today), "34-day streak")
        XCTAssertEqual(fresh.accessibilityLabel(today: today), "30-day badge, 34-day streak")
        let stale = SharedRecognition(day: "2026-11-26", badgeDays: 30, streakDays: 34)
        XCTAssertTrue(stale.isStale(today: today))
        let text = stale.streakText(today: today) ?? ""
        XCTAssertTrue(text.hasPrefix("34-day streak as of "), text)
        XCTAssertTrue(text.contains("26"), text)
        XCTAssertEqual(stale.accessibilityLabel(today: today), "30-day badge, \(text)")
    }

    func testBadgeOnlyAndStreakOnlyLabels() {
        XCTAssertEqual(SharedRecognition(day: today, badgeDays: 7, streakDays: nil).accessibilityLabel(today: today), "7-day badge")
        XCTAssertEqual(SharedRecognition(day: today, badgeDays: nil, streakDays: 12).accessibilityLabel(today: today), "12-day streak")
        XCTAssertTrue(SharedRecognition(day: today, badgeDays: nil, streakDays: nil).isEmpty)
        XCTAssertFalse(SharedRecognition(day: today, badgeDays: nil, streakDays: 0).isEmpty)
    }

    // MARK: Choosing what to send

    private func summary(streak: Int, best: Int? = nil) -> LoggingStreakSummary {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let end = CalendarDay(date: Date(timeIntervalSince1970: 1_795_900_000), calendar: calendar)
        let entries = (0..<streak).compactMap { offset -> LoggingStreakEntry? in
            guard let day = end.advanced(byDays: -offset) else { return nil }
            let date = day.startDate.addingTimeInterval(12 * 3600)
            return LoggingStreakEntry(dateLogged: date, createdAt: date)
        }
        return LoggingStreakSummary.make(entries: entries, today: end, flexDays: [])
    }

    private func payload(
        _ summary: LoggingStreakSummary, highest: Int = 0, choice: SharingBadgeChoice = .highest, hides: Bool = false
    ) -> SharingRecognitionPayload {
        .make(day: today, summary: summary, highestEarnedDays: highest, choice: choice, hidesStreak: hides)
    }

    func testDefaultSharesHighestEarnedBadgeAndStreak() {
        let result = payload(summary(streak: 40))
        XCTAssertEqual([result.badgeDays, result.streakDays], [30, 40])
    }

    func testNoBadgesEarnedSendsNoBadgeButStillTheStreak() {
        let result = payload(summary(streak: 3))
        XCTAssertNil(result.badgeDays)
        XCTAssertEqual(result.streakDays, 3)
    }

    func testBrokenStreakKeepsTheEarnedBadge() {
        let result = payload(summary(streak: 0), highest: 90)
        XCTAssertEqual(result.badgeDays, 90)
        XCTAssertNil(result.streakDays)
        XCTAssertFalse(result.isEmpty)
    }

    func testHidingTheStreakKeepsTheBadgeAndNothingElseLeaks() {
        let result = payload(summary(streak: 40), hides: true)
        XCTAssertEqual(result.badgeDays, 30)
        XCTAssertNil(result.streakDays)
        XCTAssertNil(result.convexArguments["streakDays"] ?? nil)
    }

    func testChoiceNoneSendsNoBadge() {
        XCTAssertNil(payload(summary(streak: 40), choice: .none).badgeDays)
        XCTAssertEqual(payload(summary(streak: 40), choice: .none).streakDays, 40)
    }

    func testChoiceNotEarnedFallsBackToHighest() {
        XCTAssertEqual(payload(summary(streak: 40), choice: .badge(.oneYear)).badgeDays, 30)
        XCTAssertEqual(payload(summary(streak: 40), choice: .badge(.oneWeek)).badgeDays, 7)
        XCTAssertNil(payload(summary(streak: 3), choice: .badge(.oneWeek)).badgeDays)
    }

    func testOneDayStreakIsNotShared() {
        XCTAssertTrue(payload(summary(streak: 1)).isEmpty)
        XCTAssertEqual(payload(summary(streak: 2)).streakDays, 2)
    }

    func testChoiceStoredValueRoundTripsAndUnknownValuesMeanHighest() {
        for choice in [SharingBadgeChoice.highest, .none] + StreakBadge.allCases.map(SharingBadgeChoice.badge) {
            XCTAssertEqual(SharingBadgeChoice(storedValue: choice.storedValue), choice)
        }
        XCTAssertEqual(SharingBadgeChoice(storedValue: nil), .highest)
        XCTAssertEqual(SharingBadgeChoice(storedValue: "9999"), .highest)
        XCTAssertEqual(SharingBadgeChoice(storedValue: "garbage"), .highest)
    }

    func testWireArgumentsOmitMissingValuesAndTotalsArgumentsAreUnchanged() {
        let both = SharingRecognitionPayload(day: today, badgeDays: 30, streakDays: 34)
        XCTAssertEqual(Set(both.convexArguments.keys), ["day", "badgeDays", "streakDays"])
        XCTAssertEqual(Set(SharingRecognitionPayload(day: today, badgeDays: nil, streakDays: 2).convexArguments.keys), ["day", "streakDays"])
        // Old backends reject unknown fields, so recognition must never ride on the totals mutation.
        let totals = SharingDailySnapshotPayload(
            day: today, timeZoneId: "UTC", calories: 1, protein: 1, fat: 1, carbs: 1, entryCount: 1
        )
        XCTAssertEqual(Set(totals.convexArguments.keys), ["snapshot"])
        XCTAssertEqual(
            Set((totals.convexArguments["snapshot"] as? [String: Any] ?? [:]).keys),
            ["day", "timeZoneId", "calories", "protein", "fat", "carbs", "entryCount"]
        )
    }

    func testSendDecisionSkipsRepeatsAndNeverClearsWhatWasNeverSent() {
        let some = SharingRecognitionPayload(day: today, badgeDays: 7, streakDays: 9)
        let empty = SharingRecognitionPayload(day: today, badgeDays: nil, streakDays: nil)
        XCTAssertNotNil(some.ifNeedsSending(sent: nil, attempted: nil, mayBeOnServer: false))
        XCTAssertNil(some.ifNeedsSending(sent: some, attempted: nil, mayBeOnServer: true))
        XCTAssertNil(some.ifNeedsSending(sent: nil, attempted: some, mayBeOnServer: false))
        XCTAssertNil(empty.ifNeedsSending(sent: nil, attempted: nil, mayBeOnServer: false))
        XCTAssertNotNil(empty.ifNeedsSending(sent: nil, attempted: nil, mayBeOnServer: true))
        XCTAssertNotNil(empty.ifNeedsSending(sent: some, attempted: nil, mayBeOnServer: true))
        let nextDay = SharingRecognitionPayload(day: "2026-11-29", badgeDays: 7, streakDays: 9)
        XCTAssertNotNil(nextDay.ifNeedsSending(sent: some, attempted: some, mayBeOnServer: true))
    }
}
