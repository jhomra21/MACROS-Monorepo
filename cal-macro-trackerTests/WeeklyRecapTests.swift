import XCTest

@testable import cal_macro_tracker

/// Failure modes are in WeeklyRecapTests.md, written before the code.
@MainActor
final class WeeklyRecapTests: XCTestCase {
    private let goals = MacroGoalsSnapshot(calorieGoal: 2_000, proteinGoalGrams: 100, fatGoalGrams: 60, carbGoalGrams: 200)

    private func calendar(_ zone: String = "UTC") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0, zone: String = "UTC") -> Date {
        calendar(zone).date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func day(_ month: Int, _ day: Int, zone: String = "UTC") -> CalendarDay {
        CalendarDay(date: date(2026, month, day, zone: zone), calendar: calendar(zone))
    }

    private func total(_ calories: Double, _ protein: Double) -> NutritionSnapshot {
        NutritionSnapshot(calories: calories, protein: protein, fat: 0, carbs: 0)
    }

    private func recap(_ days: [NutritionSnapshot], goals: MacroGoalsSnapshot? = nil, streak: Int = 0) throws -> WeeklyRecap {
        try XCTUnwrap(WeeklyRecap.make(weekStart: day(12, 7), dayTotals: days, goals: goals ?? self.goals, streakDays: streak))
    }

    // MARK: Card numbers

    func testCalorieDaysUseTheSameBandAsDayComplete() throws {
        let week = try recap([total(2_000, 120), total(1_800, 50), total(2_200, 100), total(1_790, 100), total(2_210, 100), total(3_200, 100)])
        XCTAssertEqual(week.calorieGoalDays, 3, "90% and 110% count, 89.5% and 110.5% and 160% do not")
        XCTAssertEqual(week.proteinGoalDays, 5)
        XCTAssertEqual(week.daysLogged, 6)
    }

    func testStreakAndGoalDaysAppearAsLines() throws {
        let week = try recap([total(2_000, 120), total(2_000, 90), total(1_000, 120)], streak: 12)
        XCTAssertEqual(
            week.recapLines,
            [
                "You logged 3 of 7 days.",
                "Average 1667 kcal a day, goal 2000.",
                "Calories on target 2 days.",
                "Protein goal on 2 days.",
                "Streak: 12 days.",
                "Judged against your current goals."
            ])
    }

    func testSingularLinesAndNoStreakLineBelowTwoDays() throws {
        let week = try recap([total(2_000, 120)], streak: 1)
        XCTAssertTrue(week.recapLines.contains("Calories on target 1 day."))
        XCTAssertTrue(week.recapLines.contains("Protein goal on 1 day."))
        XCTAssertFalse(week.recapLines.contains { $0.hasPrefix("Streak") }, "A 1-day streak reads flat")
    }

    func testGoalsOfZeroAreNeverMetAndLeaveTheGoalLinesOut() throws {
        let week = try recap([total(2_000, 120), total(2_000, 90)], goals: .empty, streak: 5)
        XCTAssertEqual(week.calorieGoalDays, 0)
        XCTAssertEqual(week.proteinGoalDays, 0)
        XCTAssertEqual(week.recapLines, ["You logged 2 of 7 days.", "Average 2000 kcal a day.", "Streak: 5 days."])
    }

    func testOnlyOneGoalSetKeepsItsLineAndTheNote() throws {
        let proteinOnly = MacroGoalsSnapshot(calorieGoal: 0, proteinGoalGrams: 100, fatGoalGrams: 0, carbGoalGrams: 0)
        let week = try recap([total(900, 120)], goals: proteinOnly)
        XCTAssertEqual(week.recapLines, [
            "You logged 1 of 7 days.", "Average 900 kcal a day.", "Protein goal on 1 day.", "Judged against your current goals."
        ])
    }

    func testAWeekWithNoLogsHasNoRecap() {
        XCTAssertNil(WeeklyRecap.make(weekStart: day(12, 7), dayTotals: [], goals: goals, streakDays: 9))
    }

    func testNotificationOpenedRecapAndMondayCardShareOneSeenKey() throws {
        let week = try recap([total(2_000, 120)])
        let context = TodayMomentContext(
            today: day(12, 14), totals: .zero, goals: goals,
            streak: .init(current: 0, best: 0, totalLoggedDays: 0, loggedToday: false), recap: week,
            seen: TodayMomentSeen(stored: "recap:2026-12-07"))
        XCTAssertNil(TodayMomentPlanner.next(context), "Opening from the notification already used the week's key")
    }

    func testDaysAcrossTheSpringForwardAndMidnightBoundariesStayInTheirOwnDay() {
        let zone = "America/Los_Angeles"
        let la = calendar(zone)
        // US clocks spring forward on Sunday 2026-03-08. 23:59 Sunday and 00:01 Monday are different days and different weeks.
        let entries = [
            entry(date(2026, 3, 8, 23, 59, zone: zone), calories: 400),
            entry(date(2026, 3, 9, 0, 1, zone: zone), calories: 700),
            entry(date(2026, 3, 9, 18, 0, zone: zone), calories: 100)
        ]
        let totals = WeeklyRecap.dayTotals(of: entries, calendar: la).map(\.calories).sorted()
        XCTAssertEqual(totals, [400, 800])
        let monday = CalendarDay(date: date(2026, 3, 9, zone: zone), calendar: la)
        XCTAssertEqual(WeeklyRecap.lastWeekStart(before: monday)?.sharingDayKey, "2026-03-02")
        let sunday = CalendarDay(date: date(2026, 3, 8, 23, 59, zone: zone), calendar: la)
        XCTAssertEqual(WeeklyRecap.lastWeekStart(before: sunday)?.sharingDayKey, "2026-02-23")
    }

    // MARK: Notification schedule

    private func upcoming(now: Date, logged: [Date], zone: String = "UTC", hour: Int = 9) -> [WeeklyRecapReminder.Occurrence] {
        WeeklyRecapReminder.upcoming(now: now, hour: hour, minute: 0, loggedDates: logged, calendar: calendar(zone))
    }

    func testNothingIsScheduledForAWeekWithNoLogs() {
        XCTAssertTrue(upcoming(now: date(2026, 12, 16), logged: []).isEmpty)
        XCTAssertTrue(upcoming(now: date(2026, 12, 16), logged: [date(2026, 12, 3)]).isEmpty, "A log two weeks back is not this week")
    }

    func testAWeekWithALogSchedulesNextMondayAtNine() throws {
        let result = upcoming(now: date(2026, 12, 16), logged: [date(2026, 12, 15)])
        let only = try XCTUnwrap(result.first)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(only.identifier, "recap.weekly.2026-12-14")
        XCTAssertEqual(only.fireDate, date(2026, 12, 21, 9, 0))
    }

    func testLogsDatedInTheFutureDoNotScheduleAnything() {
        XCTAssertTrue(upcoming(now: date(2026, 12, 16), logged: [date(2026, 12, 18)]).isEmpty)
    }

    func testAMondayWhoseNineOClockPassedIsSkippedAndNextWeekCounts() throws {
        let now = date(2026, 12, 21, 10, 0)
        let result = upcoming(now: now, logged: [date(2026, 12, 15), date(2026, 12, 21, 8, 0)])
        XCTAssertEqual(result.map(\.identifier), ["recap.weekly.2026-12-21"])
        let early = upcoming(now: date(2026, 12, 21, 7, 0), logged: [date(2026, 12, 15), date(2026, 12, 21, 6, 0)])
        XCTAssertEqual(early.map(\.identifier), ["recap.weekly.2026-12-14", "recap.weekly.2026-12-21"])
    }

    func testFireTimeStaysNineLocalAcrossTheSpringForward() throws {
        let zone = "America/Los_Angeles"
        let result = upcoming(now: date(2026, 3, 6, zone: zone), logged: [date(2026, 3, 5, zone: zone)], zone: zone)
        // Monday 2026-03-09 is the first Monday on daylight time, one hour earlier in UTC than the week before.
        XCTAssertEqual(result.map(\.identifier), ["recap.weekly.2026-03-02"])
        let fire = try XCTUnwrap(result.first?.fireDate)
        XCTAssertEqual(calendar(zone).component(.hour, from: fire), 9)
        XCTAssertEqual(CalendarDay(date: fire, calendar: calendar(zone)).sharingDayKey, "2026-03-09")
    }

    func testIdsAndCopyAreStaticAndKeepClearOfTheReminderLoops() throws {
        let result = upcoming(now: date(2026, 12, 16), logged: [date(2026, 12, 15)])
        let id = try XCTUnwrap(result.first?.identifier)
        XCTAssertFalse(id.hasPrefix("reminder.daily.") || id.hasPrefix("reminder.pro."))
        XCTAssertEqual(WeeklyRecapReminder.title, "Your week")
        XCTAssertEqual(WeeklyRecapReminder.body, "Your week in MACROS is ready.")
        XCTAssertFalse(WeeklyRecapReminder.body.contains(where: \.isNumber))
    }

    // MARK: Tap routing

    func testNotificationValueMapsToItsOwnRequest() {
        XCTAssertEqual(AppOpenRequest(notificationValue: "weekly-recap"), .weeklyRecap)
        XCTAssertEqual(AppOpenRequest(notificationValue: "add-food"), .addFood(.addFood))
        XCTAssertNil(AppOpenRequest(notificationValue: "something-else"))
        XCTAssertNil(AppOpenRequest(notificationValue: nil))
        XCTAssertNotEqual(AppOpenRequest(notificationValue: "weekly-recap"), .addFood(.addFood))
    }

    func testWeeklyRecapRequestSurvivesAURLRoundTrip() {
        XCTAssertEqual(AppOpenRequest(url: AppOpenRequest.weeklyRecap.url), .weeklyRecap)
    }

    private func entry(_ date: Date, calories: Double) -> LogEntry {
        LogEntry(
            dateLogged: date, foodName: "Food", source: .custom, servingDescription: "1 serving",
            caloriesPerServing: calories, proteinPerServing: 0, fatPerServing: 0, carbsPerServing: 0,
            quantityMode: .servings, servingsConsumed: 1, caloriesConsumed: calories, proteinConsumed: 0,
            fatConsumed: 0, carbsConsumed: 0
        )
    }
}
