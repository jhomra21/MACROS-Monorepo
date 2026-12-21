import XCTest
@testable import cal_macro_tracker

final class ReviewPromptEligibilityTests: XCTestCase {
    private let now = ReviewPromptEligibilityTests.date(2026, 12, 21)

    // MARK: Slot

    func testAsksOnFirstEverRequestWithEnoughUse() {
        XCTAssertTrue(eligible(Self.threeDays))
    }

    func testPatchReleaseSharesTheMinorSlot() {
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.5", appVersion: "1.5.1"))
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.5.0", appVersion: "1.5.1"))
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.5.1", appVersion: "1.5"))
    }

    func testLegacyFullVersionCountsAsItsMinorSlot() {
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.4.2", appVersion: "1.4.3"))
        XCTAssertTrue(eligible(Self.threeDays, promptedVersion: "1.4.2", appVersion: "1.5.0"))
    }

    func testNextMinorAsksAfterNinetyDays() {
        let ninetyOneDaysAgo = Self.date(2026, 9, 21)
        XCTAssertTrue(eligible(Self.threeDays, promptedVersion: "1.4", appVersion: "1.5", lastRequestedAt: ninetyOneDaysAgo))
    }

    func testNinetyDayGapBoundary() {
        let exactlyNinety = now.addingTimeInterval(-90 * 24 * 60 * 60)
        let justUnder = exactlyNinety.addingTimeInterval(60)
        XCTAssertTrue(eligible(Self.threeDays, promptedVersion: "1.4", appVersion: "1.5", lastRequestedAt: exactlyNinety))
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.4", appVersion: "1.5", lastRequestedAt: justUnder))
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.4", appVersion: "1.5", lastRequestedAt: Self.date(2026, 12, 7)))
    }

    func testRequestDatedInTheFutureBlocks() {
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.4", appVersion: "1.5", lastRequestedAt: Self.date(2027, 1, 5)))
    }

    func testStoredSlotForThisVersionBlocksWithoutADate() {
        XCTAssertFalse(eligible(Self.threeDays, promptedVersion: "1.5", appVersion: "1.5.2", lastRequestedAt: nil))
    }

    func testUnreadableAppVersionDoesNotAsk() {
        XCTAssertFalse(eligible(Self.threeDays, appVersion: ""))
        XCTAssertFalse(eligible(Self.threeDays, appVersion: "beta"))
    }

    // MARK: Floor

    func testFloorNeedsThreeDistinctLoggedDays() {
        XCTAssertFalse(eligible([0]))
        XCTAssertFalse(eligible([0, 1]))
        XCTAssertTrue(eligible([0, 1, 2]))
        XCTAssertTrue(eligible([0, 10, 80]))
    }

    func testManyEntriesOnTwoDaysDoNotPassTheFloor() {
        XCTAssertFalse(eligible([0, 0, 0, 0, 0, 1, 1, 1]))
    }

    func testEntriesOlderThanNinetyDaysDoNotCount() {
        XCTAssertFalse(eligible([0, 1, 90]))
        XCTAssertTrue(eligible([0, 1, 89]))
    }

    func testFutureEntriesDoNotCount() {
        let today = CalendarDay(date: now)
        let days = [0, 1].compactMap { today.advanced(byDays: -$0) } + [today.advanced(byDays: 3)].compactMap { $0 }
        XCTAssertFalse(eligible(days: days, today: today))
    }

    func testOldFiveEntriesOrThreeDayStreakRuleNoLongerSuffices() {
        XCTAssertFalse(eligible([0, 0, 1, 1, 1]))
    }

    // MARK: Session problems

    func testSessionProblemBlocksEveryRequest() {
        XCTAssertFalse(eligible(Self.threeDays, hadSessionProblem: true))
    }

    // MARK: Goal moment

    private let goals = MacroGoalsSnapshot(calorieGoal: 2000, proteinGoalGrams: 150, fatGoalGrams: 60, carbGoalGrams: 200)

    func testLogThatReachesCalorieGoalIsAMoment() {
        XCTAssertTrue(completes(total: snapshot(2010, 40), added: snapshot(600, 10)))
        XCTAssertTrue(completes(total: snapshot(2000, 40), added: snapshot(1, 0)), "Exactly at the goal counts")
    }

    func testLogThatReachesProteinGoalIsAMoment() {
        XCTAssertTrue(completes(total: snapshot(900, 152), added: snapshot(100, 30)))
    }

    func testLogBelowBothGoalsIsNotAMoment() {
        XCTAssertFalse(completes(total: snapshot(1500, 100), added: snapshot(300, 20)))
    }

    func testLaterLogAfterGoalAlreadyMetIsNotAMoment() {
        XCTAssertFalse(completes(total: snapshot(2300, 90), added: snapshot(300, 5)))
        XCTAssertFalse(completes(total: snapshot(2300, 160), added: snapshot(300, 5)))
    }

    func testLogThatCrossesOneGoalWhileAnotherWasAlreadyMetIsAMoment() {
        XCTAssertTrue(completes(total: snapshot(2300, 151), added: snapshot(50, 20)))
    }

    func testEntryForAnotherDayAddsNothingToToday() {
        XCTAssertFalse(completes(total: snapshot(1990, 100), added: .zero))
        XCTAssertFalse(completes(total: snapshot(2500, 100), added: .zero))
    }

    func testUnsetGoalIsNeverAMoment() {
        let unset = MacroGoalsSnapshot(calorieGoal: 0, proteinGoalGrams: 0, fatGoalGrams: 0, carbGoalGrams: 0)
        XCTAssertFalse(
            ReviewPromptEligibility.completesGoal(todayTotals: snapshot(500, 40), added: snapshot(500, 40), goals: unset))
    }

    // MARK: Streak moment

    func testOnlyClosingTheSevenDayCelebrationIsAMoment() {
        XCTAssertTrue(ReviewPromptEligibility.isMoment(afterClosing: .oneWeek))
        for badge in StreakBadge.allCases where badge != .oneWeek {
            XCTAssertFalse(ReviewPromptEligibility.isMoment(afterClosing: badge), "\(badge)")
        }
    }

    // MARK: Waiting for a moment card

    func testRequestWaitsWhileAMomentCardShowsAndThenGoes() {
        func can(moment: Bool, idle: Bool = true, paywall: Bool = false, active: Bool = true, pending: Bool = true) -> Bool {
            ReviewPromptEligibility.canRequestNow(
                isPending: pending, isTodayIdle: idle, isPaywallPresented: paywall, isSceneActive: active, isMomentShowing: moment)
        }
        XCTAssertFalse(can(moment: true))
        XCTAssertTrue(can(moment: false))
        XCTAssertFalse(can(moment: false, idle: false))
        XCTAssertFalse(can(moment: false, paywall: true))
        XCTAssertFalse(can(moment: false, active: false))
        XCTAssertFalse(can(moment: false, pending: false))
    }

    // MARK: Helpers

    private static let threeDays = [0, 1, 2]

    private func completes(total: NutritionSnapshot, added: NutritionSnapshot) -> Bool {
        ReviewPromptEligibility.completesGoal(todayTotals: total, added: added, goals: goals)
    }

    private func snapshot(_ calories: Double, _ protein: Double) -> NutritionSnapshot {
        NutritionSnapshot(calories: calories, protein: protein, fat: 0, carbs: 0)
    }

    private func eligible(
        _ offsets: [Int],
        promptedVersion: String = "",
        appVersion: String = "1.5.0",
        lastRequestedAt: Date? = nil,
        hadSessionProblem: Bool = false
    ) -> Bool {
        let today = CalendarDay(date: now)
        return eligible(
            days: offsets.compactMap { today.advanced(byDays: -$0) },
            today: today,
            promptedVersion: promptedVersion,
            appVersion: appVersion,
            lastRequestedAt: lastRequestedAt,
            hadSessionProblem: hadSessionProblem
        )
    }

    private func eligible(
        days: [CalendarDay],
        today: CalendarDay,
        promptedVersion: String = "",
        appVersion: String = "1.5.0",
        lastRequestedAt: Date? = nil,
        hadSessionProblem: Bool = false
    ) -> Bool {
        ReviewPromptEligibility.isEligible(
            entryDays: days,
            today: today,
            promptedVersion: promptedVersion,
            lastRequestedAt: lastRequestedAt,
            appVersion: appVersion,
            now: now,
            hadSessionProblem: hadSessionProblem
        )
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
}
