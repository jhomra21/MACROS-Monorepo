import XCTest
@testable import cal_macro_tracker

final class ReminderSchedulerTests: XCTestCase {
    func testSelectsUpcomingDaysChronologicallyAndSkipsLoggedDays() {
        let start = date(2026, 10, 25, 12)
        let logged = [date(2026, 10, 26, 8), date(2026, 10, 28, 20)]

        let days = ReminderScheduler.upcomingDays(
            from: start,
            count: 7,
            loggedDates: logged,
            calendar: calendar
        )

        XCTAssertEqual(days, [
            date(2026, 10, 25, 12),
            date(2026, 10, 27, 12),
            date(2026, 10, 29, 12),
            date(2026, 10, 30, 12),
            date(2026, 10, 31, 12)
        ].map { calendar.startOfDay(for: $0) })
    }

    func testZeroHorizonReturnsNoDays() {
        XCTAssertEqual(
            ReminderScheduler.upcomingDays(from: date(2026, 10, 25, 12), count: 0, loggedDates: [], calendar: calendar),
            []
        )
    }

    func testUsesCalendarDaysAcrossDSTTransition() throws {
        var daylightSavingCalendar = Calendar(identifier: .gregorian)
        daylightSavingCalendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles"))
        let start = date(2026, 10, 31, 12, calendar: daylightSavingCalendar)

        let days = ReminderScheduler.upcomingDays(
            from: start,
            count: 3,
            loggedDates: [],
            calendar: daylightSavingCalendar
        )

        XCTAssertEqual(days.count, 3)
        XCTAssertEqual(daylightSavingCalendar.component(.hour, from: days[1]), 0)
        XCTAssertEqual(days[1], daylightSavingCalendar.startOfDay(for: date(2026, 11, 1, 12, calendar: daylightSavingCalendar)))
    }

    private func definition(_ title: String, _ hour: Int, onlyIfNothingLogged: Bool = false) -> ReminderDefinition {
        ReminderDefinition(title: title, hour: hour, minute: 0, onlyIfNothingLogged: onlyIfNothingLogged)
    }

    func testEveningCheckInReplacesDailyWhenBothAreScheduled() {
        let daily = definition("Log today’s meals", 19, onlyIfNothingLogged: true)
        let evening = definition("Evening check-in", 20, onlyIfNothingLogged: true)
        let dinner = definition("Dinner", 18)
        XCTAssertEqual(ReminderScheduler.resolveReminders(free: daily, pro: [dinner, evening], hasPro: true), [dinner, evening])
    }

    func testDailyStaysWhenTimeDedupDropsTheEveningCheckIn() {
        let daily = definition("Log today’s meals", 19, onlyIfNothingLogged: true)
        let dinner = definition("Dinner", 20)
        let evening = definition("Evening check-in", 20, onlyIfNothingLogged: true)
        XCTAssertEqual(ReminderScheduler.resolveReminders(free: daily, pro: [dinner, evening], hasPro: true), [dinner, daily])
    }

    func testCapKeepsThreeReminders() {
        let daily = definition("Log today’s meals", 19, onlyIfNothingLogged: true)
        let pro = [definition("Breakfast", 8), definition("Lunch", 12), definition("Dinner", 18)]
        let evening = definition("Evening check-in", 20, onlyIfNothingLogged: true)
        let resolved = ReminderScheduler.resolveReminders(free: daily, pro: pro + [evening], hasPro: true)
        XCTAssertEqual(resolved, pro)
        XCTAssertEqual(resolved.count, ReminderLimits.maxCount)
    }

    func testDailyKeepsItsPlaceWithoutAnEveningCheckInAndFreeUsersGetOneReminder() {
        let daily = definition("Log today’s meals", 19, onlyIfNothingLogged: true)
        let dinner = definition("Dinner", 18)
        XCTAssertEqual(ReminderScheduler.resolveReminders(free: daily, pro: [dinner], hasPro: true), [dinner, daily])
        XCTAssertEqual(ReminderScheduler.resolveReminders(free: daily, pro: [dinner], hasPro: false), [daily])
    }

    func testMigrationKeepsTwentyForAnEnabledReminderWithoutAStoredHourOnce() throws {
        let suite = "ReminderSchedulerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: AppStorageKeys.reminderEnabled)

        ReminderScheduler.migrateLegacyDailyHour(defaults: defaults)
        XCTAssertEqual(defaults.object(forKey: AppStorageKeys.reminderHour) as? Int, 20)

        defaults.removeObject(forKey: AppStorageKeys.reminderHour)
        ReminderScheduler.migrateLegacyDailyHour(defaults: defaults)
        XCTAssertNil(defaults.object(forKey: AppStorageKeys.reminderHour), "A second launch must not rewrite a new config")
    }

    func testMigrationLeavesChosenHoursAndDisabledRemindersAlone() throws {
        let suite = "ReminderSchedulerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: AppStorageKeys.reminderEnabled)
        defaults.set(7, forKey: AppStorageKeys.reminderHour)
        ReminderScheduler.migrateLegacyDailyHour(defaults: defaults)
        XCTAssertEqual(defaults.object(forKey: AppStorageKeys.reminderHour) as? Int, 7)

        let other = "ReminderSchedulerTests.\(UUID().uuidString)"
        let disabled = try XCTUnwrap(UserDefaults(suiteName: other))
        defer { disabled.removePersistentDomain(forName: other) }
        ReminderScheduler.migrateLegacyDailyHour(defaults: disabled)
        XCTAssertNil(disabled.object(forKey: AppStorageKeys.reminderHour))
        disabled.set(true, forKey: AppStorageKeys.reminderEnabled)
        ReminderScheduler.migrateLegacyDailyHour(defaults: disabled)
        XCTAssertNil(disabled.object(forKey: AppStorageKeys.reminderHour), "Enabled after the migration ran keeps the 19:00 default")
    }

    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, calendar: Calendar? = nil) -> Date {
        (calendar ?? self.calendar).date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
