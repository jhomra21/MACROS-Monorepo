import XCTest

@testable import cal_macro_tracker

/// Failure list, written before the rules: a goal of zero counts as in range; 90% and 110% exactly fall outside the band;
/// calories alone trigger a goal moment; a goal already met at launch is celebrated again; a balanced day also repeats the
/// protein note; streak notes show before today is logged; a recap lands on a day that is not Monday; the first-food card
/// returns on day 2.
@MainActor
final class TodayMomentsTests: XCTestCase {
    private let goals = MacroGoalsSnapshot(calorieGoal: 2_000, proteinGoalGrams: 100, fatGoalGrams: 60, carbGoalGrams: 200)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(date: date(month, day), calendar: calendar)
    }

    private func date(_ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    private func totals(calories: Double = 1_500, protein: Double, carbs: Double, fat: Double) -> NutritionSnapshot {
        NutritionSnapshot(calories: calories, protein: protein, fat: fat, carbs: carbs)
    }

    private func context(
        totals: NutritionSnapshot = .zero,
        streak: TodayMomentContext.Streak = .init(current: 0, best: 0, totalLoggedDays: 0, loggedToday: false),
        recap: WeeklyRecap? = nil,
        seen: [String] = []
    ) -> TodayMomentContext {
        TodayMomentContext(
            today: day(12, 11), totals: totals, goals: goals, streak: streak, recap: recap,
            seen: TodayMomentSeen(stored: "").inserting(seen)
        )
    }

    // MARK: Range

    func testRangeIncludesBothEdgesAndNothingBeyond() {
        XCTAssertTrue(MacroGoalRange.contains(consumed: 90, goal: 100))
        XCTAssertTrue(MacroGoalRange.contains(consumed: 110, goal: 100))
        XCTAssertFalse(MacroGoalRange.contains(consumed: 89.9, goal: 100))
        XCTAssertFalse(MacroGoalRange.contains(consumed: 110.1, goal: 100))
        XCTAssertFalse(MacroGoalRange.contains(consumed: 0, goal: 0))
    }

    func testAllMacrosInRangeNeedsEveryMacroAndIgnoresCalories() {
        XCTAssertTrue(MacroGoalRange.allMacrosInRange(totals: totals(calories: 9_999, protein: 95, carbs: 210, fat: 58), goals: goals))
        XCTAssertFalse(MacroGoalRange.allMacrosInRange(totals: totals(protein: 95, carbs: 210, fat: 30), goals: goals))
        XCTAssertFalse(MacroGoalRange.allMacrosInRange(totals: totals(protein: 95, carbs: 210, fat: 58), goals: .empty))
    }

    func testProteinGoalIsReachedAtExactlyTheGoal() {
        XCTAssertTrue(MacroGoalRange.proteinGoalReached(totals: totals(protein: 100, carbs: 0, fat: 0), goals: goals))
        XCTAssertFalse(MacroGoalRange.proteinGoalReached(totals: totals(protein: 99.4, carbs: 0, fat: 0), goals: goals))
    }

    // MARK: Planner

    func testCaloriesAloneNeverMakeAMoment() {
        let heavyDay = context(totals: totals(calories: 3_000, protein: 10, carbs: 10, fat: 10))
        XCTAssertNil(TodayMomentPlanner.next(heavyDay))
    }

    func testBalancedDayOutranksProteinAndCoversIt() {
        let balanced = context(totals: totals(protein: 104, carbs: 200, fat: 60))
        XCTAssertEqual(TodayMomentPlanner.next(balanced), .balancedDay)
        XCTAssertEqual(TodayMomentPlanner.keysToMarkSeen(.balancedDay, in: balanced), ["balanced:2026-12-11", "protein:2026-12-11"])
        XCTAssertTrue(TodayMomentPlanner.reachesProteinGoal(.balancedDay, in: balanced))
    }

    func testBalancedDayBelowTheProteinGoalDoesNotShineProtein() {
        let balanced = context(totals: totals(protein: 93, carbs: 200, fat: 60))
        XCTAssertEqual(TodayMomentPlanner.next(balanced), .balancedDay)
        XCTAssertFalse(TodayMomentPlanner.reachesProteinGoal(.balancedDay, in: balanced))
    }

    func testProteinOnlyDayShowsTheProteinNote() {
        XCTAssertEqual(TodayMomentPlanner.next(context(totals: totals(protein: 130, carbs: 20, fat: 5))), .proteinGoal)
    }

    func testSeenMomentsAreSkippedAndTheNextOneShows() {
        let streak = TodayMomentContext.Streak(current: 3, best: 3, totalLoggedDays: 3, loggedToday: true)
        let both = context(totals: totals(protein: 130, carbs: 20, fat: 5), streak: streak)
        XCTAssertEqual(TodayMomentPlanner.next(both), .proteinGoal)
        let afterProtein = context(totals: totals(protein: 130, carbs: 20, fat: 5), streak: streak, seen: ["protein:2026-12-11"])
        XCTAssertEqual(TodayMomentPlanner.next(afterProtein), .streakNote(days: 3))
    }

    func testGoalsAlreadyMetAtLaunchAreOnlyRemembered() {
        let met = context(totals: totals(protein: 104, carbs: 200, fat: 60))
        XCTAssertEqual(Set(TodayMomentPlanner.goalKeysAlreadyReached(met)), ["balanced:2026-12-11", "protein:2026-12-11"])
        XCTAssertEqual(TodayMomentPlanner.goalKeysAlreadyReached(context()), [])
    }

    func testFirstFoodCardOnlyOnTheFirstLoggedDay() {
        let first = TodayMomentContext.Streak(current: 1, best: 1, totalLoggedDays: 1, loggedToday: true)
        XCTAssertEqual(TodayMomentPlanner.next(context(streak: first)), .firstLog)
        let notLoggedYet = TodayMomentContext.Streak(current: 0, best: 0, totalLoggedDays: 0, loggedToday: false)
        XCTAssertNil(TodayMomentPlanner.next(context(streak: notLoggedYet)))
        let secondDay = TodayMomentContext.Streak(current: 2, best: 2, totalLoggedDays: 2, loggedToday: true)
        XCTAssertNil(TodayMomentPlanner.next(context(streak: secondDay)))
    }

    func testStreakNotesComeOnDaysThreeAndFiveOnceTodayIsLogged() {
        for days in [3, 5] {
            let streak = TodayMomentContext.Streak(current: days, best: days, totalLoggedDays: days, loggedToday: true)
            XCTAssertEqual(TodayMomentPlanner.next(context(streak: streak)), .streakNote(days: days))
        }
        let four = TodayMomentContext.Streak(current: 4, best: 4, totalLoggedDays: 4, loggedToday: true)
        XCTAssertNil(TodayMomentPlanner.next(context(streak: four)))
        let throughYesterday = TodayMomentContext.Streak(current: 3, best: 3, totalLoggedDays: 3, loggedToday: false)
        XCTAssertNil(TodayMomentPlanner.next(context(streak: throughYesterday)))
    }

    func testWelcomeBackNeedsABrokenStreakAndNamesTheBest() {
        let back = TodayMomentContext.Streak(current: 1, best: 12, totalLoggedDays: 20, loggedToday: true)
        XCTAssertEqual(TodayMomentPlanner.next(context(streak: back)), .welcomeBack(best: 12))
        XCTAssertEqual(TodayMoment.welcomeBack(best: 12).detail, "Your best is 12 days. Today is day 1.")
    }

    func testRecapShowsLastAndOncePerWeek() throws {
        let recap = try XCTUnwrap(
            WeeklyRecap.make(weekStart: day(12, 7), dayTotals: [totals(protein: 120, carbs: 0, fat: 0)], goals: goals))
        XCTAssertEqual(TodayMomentPlanner.next(context(recap: recap)), .weeklyRecap(recap))
        XCTAssertEqual(TodayMomentPlanner.seenKey(for: .weeklyRecap(recap), in: context(recap: recap)), "recap:2026-12-07")
        XCTAssertNil(TodayMomentPlanner.next(context(recap: recap, seen: ["recap:2026-12-07"])))
    }

    func testStreakNoteCopyCountsDownToBronze() {
        XCTAssertEqual(TodayMoment.streakNote(days: 3).detail, "Nice rhythm. 4 days to Bronze.")
        XCTAssertEqual(TodayMoment.streakNote(days: 5).detail, "Nice rhythm. 2 days to Bronze.")
    }

    func testSeenMemoryKeepsTheNewestKeys() {
        let many = (0..<100).map { "k\($0)" }
        let seen = TodayMomentSeen(stored: "").inserting(many)
        XCTAssertEqual(seen.keys.count, 80)
        XCTAssertTrue(seen.contains("k99"))
        XCTAssertFalse(seen.contains("k0"))
        XCTAssertEqual(TodayMomentSeen(stored: seen.stored), seen)
    }

    // MARK: Weekly recap

    func testLastWeekStartIsTheMondayBeforeThisWeeksMonday() {
        XCTAssertEqual(WeeklyRecap.lastWeekStart(before: day(12, 14))?.sharingDayKey, "2026-12-07")
        XCTAssertEqual(WeeklyRecap.lastWeekStart(before: day(12, 11))?.sharingDayKey, "2026-11-30")
        XCTAssertEqual(WeeklyRecap.lastWeekStart(before: day(12, 20))?.sharingDayKey, "2026-12-07")
        XCTAssertTrue(WeeklyRecap.isMonday(day(12, 14)))
        XCTAssertFalse(WeeklyRecap.isMonday(day(12, 11)))
    }

    func testRecapAveragesOnlyLoggedDaysAndCountsProteinDays() throws {
        let days = [
            totals(calories: 2_000, protein: 100, carbs: 0, fat: 0),
            totals(calories: 1_000, protein: 60, carbs: 0, fat: 0)
        ]
        let recap = try XCTUnwrap(WeeklyRecap.make(weekStart: day(12, 7), dayTotals: days, goals: goals))
        XCTAssertEqual(recap.daysLogged, 2)
        XCTAssertEqual(recap.averageCalories, 1_500)
        XCTAssertEqual(recap.proteinGoalDays, 1)
        XCTAssertEqual(recap.recapLines[0], "You logged 2 of 7 days.")
        XCTAssertNil(WeeklyRecap.make(weekStart: day(12, 7), dayTotals: [], goals: goals))
    }

    // MARK: Day complete (see DayCompleteTests.md)

    private func complete(_ calories: Double, _ protein: Double, goals: MacroGoalsSnapshot? = nil) -> Bool {
        MacroGoalRange.dayComplete(totals: totals(calories: calories, protein: protein, carbs: 0, fat: 0), goals: goals ?? self.goals)
    }

    func testDayCompleteNeedsCaloriesInBandAndProteinAtGoal() {
        XCTAssertTrue(complete(2_000, 100))
        XCTAssertTrue(complete(1_800, 100), "90% is inside the band")
        XCTAssertTrue(complete(2_200, 130), "110% is inside the band")
        XCTAssertFalse(complete(1_780, 130), "89% is outside")
        XCTAssertFalse(complete(2_220, 130), "111% is outside")
        XCTAssertFalse(complete(2_000, 99), "protein below goal")
        XCTAssertFalse(complete(3_200, 150), "160% calories is never done")
        XCTAssertFalse(complete(900, 150), "protein alone is not a finished day")
    }

    func testDayCompleteWithUnsetGoals() {
        let noProtein = MacroGoalsSnapshot(calorieGoal: 2_000, proteinGoalGrams: 0, fatGoalGrams: 60, carbGoalGrams: 200)
        XCTAssertTrue(complete(2_000, 0, goals: noProtein), "A protein goal of 0 leaves calories alone")
        XCTAssertFalse(complete(1_000, 80, goals: noProtein))
        let noCalories = MacroGoalsSnapshot(calorieGoal: 0, proteinGoalGrams: 100, fatGoalGrams: 60, carbGoalGrams: 200)
        XCTAssertFalse(complete(0, 100, goals: noCalories), "A calorie goal of 0 is never complete")
        XCTAssertFalse(complete(2_000, 100, goals: .empty))
    }

    func testDayCompleteIsTheFirstCardAndCoversTheGoalCards() {
        let done = context(totals: totals(calories: 2_000, protein: 104, carbs: 200, fat: 60))
        XCTAssertEqual(TodayMomentPlanner.next(done), .dayComplete)
        XCTAssertEqual(
            Set(TodayMomentPlanner.keysToMarkSeen(.dayComplete, in: done)),
            ["complete:2026-12-11", "balanced:2026-12-11", "protein:2026-12-11"])
        XCTAssertTrue(TodayMomentPlanner.reachesProteinGoal(.dayComplete, in: done))
    }

    func testOneLogGivesOneCardNotThree() {
        let seen = ["complete:2026-12-11", "balanced:2026-12-11", "protein:2026-12-11"]
        let done = context(totals: totals(calories: 2_000, protein: 104, carbs: 200, fat: 60), seen: seen)
        XCTAssertNil(TodayMomentPlanner.next(done))
    }

    func testDayCompleteDoesNotFireAgainAfterAnEditDownAndUp() {
        let first = context(totals: totals(calories: 2_000, protein: 104, carbs: 0, fat: 0))
        let keys = TodayMomentPlanner.keysToMarkSeen(.dayComplete, in: first)
        let again = context(totals: totals(calories: 2_050, protein: 110, carbs: 0, fat: 0), seen: keys)
        XCTAssertNil(TodayMomentPlanner.next(again))
    }

    func testProteinFirstThenCaloriesStillGivesProteinCardAndLaterDayComplete() {
        XCTAssertEqual(
            TodayMomentPlanner.next(context(totals: totals(calories: 1_500, protein: 120, carbs: 0, fat: 0))), .proteinGoal)
        let laterSeen = ["protein:2026-12-11"]
        XCTAssertEqual(
            TodayMomentPlanner.next(context(totals: totals(calories: 2_000, protein: 120, carbs: 0, fat: 0), seen: laterSeen)),
            .dayComplete)
    }

    func testBalancedDayStillShowsWhenCaloriesAreOutOfBand() {
        let balanced = context(totals: totals(calories: 1_500, protein: 104, carbs: 200, fat: 60))
        XCTAssertEqual(TodayMomentPlanner.next(balanced), .balancedDay)
    }

    func testGoalsAlreadyCompleteAtLaunchAreRememberedWithoutACard() {
        let done = context(totals: totals(calories: 2_000, protein: 104, carbs: 0, fat: 0))
        XCTAssertTrue(TodayMomentPlanner.goalKeysAlreadyReached(done).contains("complete:2026-12-11"))
        XCTAssertFalse(TodayMomentPlanner.goalKeysAlreadyReached(context(totals: totals(calories: 1_500, protein: 120, carbs: 0, fat: 0))).contains("complete:2026-12-11"))
    }

    func testDayCompleteWinsOverTheRecapAndLeavesItUnburned() throws {
        let recap = try XCTUnwrap(
            WeeklyRecap.make(weekStart: day(12, 7), dayTotals: [totals(protein: 120, carbs: 0, fat: 0)], goals: goals))
        let done = context(totals: totals(calories: 2_000, protein: 104, carbs: 0, fat: 0), recap: recap)
        XCTAssertEqual(TodayMomentPlanner.next(done), .dayComplete)
        XCTAssertFalse(TodayMomentPlanner.keysToMarkSeen(.dayComplete, in: done).contains("recap:2026-12-07"))
        let after = context(
            totals: totals(calories: 2_000, protein: 104, carbs: 0, fat: 0), recap: recap,
            seen: TodayMomentPlanner.keysToMarkSeen(.dayComplete, in: done))
        XCTAssertEqual(TodayMomentPlanner.next(after), .weeklyRecap(recap))
    }

    func testDayCompleteCopyIsPlainAndNeverMentionsTheStreak() {
        XCTAssertEqual(TodayMoment.dayComplete.title, "Day complete.")
        XCTAssertEqual(TodayMoment.dayComplete.detail, "Calories and protein are both on target. That is a wrap for today.")
        XCTAssertFalse(TodayMoment.dayComplete.detail.lowercased().contains("streak"))
        XCTAssertEqual(DayCompleteLine.text, "Goals met today")
    }

    // MARK: Suggestions from the first logged day

    func testSuggestionsAppearAfterASingleEarlierDay() {
        let yesterday = date(12, 10)
        let entries = [makeEntry("Greek yogurt", at: yesterday), makeEntry("Oatmeal", at: yesterday)]
        let result = FoodSuggestionEngine.suggestions(from: entries, now: date(12, 11), calendar: calendar)
        XCTAssertEqual(Set(result.map(\.foodName)), ["Greek yogurt", "Oatmeal"])
    }

    func testNoSuggestionsWithoutHistoryAndNotForFoodsAlreadyLoggedToday() {
        XCTAssertTrue(FoodSuggestionEngine.suggestions(from: [], now: date(12, 11), calendar: calendar).isEmpty)
        let todayOnly = [makeEntry("Oatmeal", at: date(12, 11, hour: 8))]
        XCTAssertTrue(FoodSuggestionEngine.suggestions(from: todayOnly, now: date(12, 11), calendar: calendar).isEmpty)
    }

    func testMostRecentFoodRanksFirstWithOneDayOfHistory() {
        let entries = [makeEntry("Older", at: date(12, 5)), makeEntry("Newer", at: date(12, 10))]
        let result = FoodSuggestionEngine.suggestions(from: entries, now: date(12, 11), calendar: calendar)
        XCTAssertEqual(result.first?.foodName, "Newer")
    }

    func testOneTapRepeatUsesTheLatestAmountNotTheBestMatchingEntry() {
        let bestMatch = makeEntry("Chicken", at: date(12, 4, hour: 12), servings: 1)
        let latest = makeEntry("Chicken", at: date(12, 10, hour: 20), servings: 3)
        let result = FoodSuggestionEngine.suggestions(from: [bestMatch, latest], now: date(12, 11, hour: 12), calendar: calendar)
        XCTAssertEqual(result.first?.sourceEntry.servingsConsumed, 1, "Log Food still opens the best match")
        XCTAssertEqual(result.first?.repeatEntry?.servingsConsumed, 3)
    }

    func testOneTapRepeatSkipsLatestEntriesWithoutARepeatableAmount() {
        let earlier = makeEntry("Chicken", at: date(12, 8, hour: 12), servings: 2)
        let latest = makeEntry("Chicken", at: date(12, 10, hour: 12), servings: 0)
        let result = FoodSuggestionEngine.suggestions(from: [earlier, latest], now: date(12, 11, hour: 12), calendar: calendar)
        XCTAssertEqual(result.first?.repeatEntry?.servingsConsumed, 2)
        XCTAssertNil(FoodSuggestionEngine.suggestions(from: [latest], now: date(12, 11, hour: 12), calendar: calendar).first?.repeatEntry)
    }

    private func makeEntry(_ name: String, at date: Date, servings: Double = 1) -> LogEntry {
        LogEntry(
            dateLogged: date, foodName: name, source: .custom, servingDescription: "1 serving",
            caloriesPerServing: 0, proteinPerServing: 0, fatPerServing: 0, carbsPerServing: 0,
            quantityMode: .servings, servingsConsumed: servings, caloriesConsumed: 0, proteinConsumed: 0,
            fatConsumed: 0, carbsConsumed: 0
        )
    }
}
