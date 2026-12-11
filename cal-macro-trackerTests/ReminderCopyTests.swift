import XCTest
@testable import cal_macro_tracker

final class ReminderCopyTests: XCTestCase {
    func testFreeReminderDefaultsToSevenInTheEvening() {
        XCTAssertEqual(ReminderLimits.defaultDailyHour, 19)
    }

    func testPlainCopyRotatesDayToDayAndWrapsAround() {
        let count = ReminderCopy.plainBodies.count
        let lines = (0..<count).map { ReminderCopy.body(streakDay: nil, dayOrdinal: 1_000 + $0) }
        XCTAssertEqual(Set(lines).count, count)
        XCTAssertEqual(ReminderCopy.body(streakDay: nil, dayOrdinal: 5), ReminderCopy.body(streakDay: nil, dayOrdinal: 5 + count))
        XCTAssertEqual(ReminderCopy.body(streakDay: nil, dayOrdinal: -1), ReminderCopy.plainBodies[count - 1])
    }

    func testStreakCopyNamesTheDayAndRotates() {
        let lines = (0..<3).map { ReminderCopy.body(streakDay: 6, dayOrdinal: $0) }
        XCTAssertEqual(Set(lines).count, 3)
        XCTAssertTrue(lines.allSatisfy { $0.contains("6") })
        XCTAssertEqual(ReminderCopy.body(streakDay: 6, dayOrdinal: 0), "Day 6 is waiting. Log anything to keep it going.")
    }

    func testCopyIsPlainAndKind() {
        let all = ReminderCopy.plainBodies + ReminderCopy.streakBodies(day: 9)
        for line in all {
            XCTAssertFalse(line.contains("—"), line)
            XCTAssertFalse(line.contains("!"), line)
            XCTAssertFalse(line.lowercased().contains("missed"), line)
            XCTAssertFalse(line.lowercased().contains("lose"), line)
            XCTAssertFalse(line.lowercased().contains("break"), line)
        }
    }

    func testStreakDayOnlyForTheDayRightAfterTheLastCountedDay() throws {
        let calendar = utcCalendar
        let today = CalendarDay(date: date(2026, 12, 11, calendar), calendar: calendar)
        let entries = (8...11).map {
            let logged = date(2026, 12, $0, calendar)
            return LoggingStreakEntry(dateLogged: logged, createdAt: logged)
        }
        let summary = LoggingStreakSummary.make(entries: entries, today: today, flexDays: [])
        XCTAssertEqual(summary.current, 4)

        let tomorrow = try XCTUnwrap(today.advanced(byDays: 1))
        let later = try XCTUnwrap(today.advanced(byDays: 2))
        XCTAssertEqual(ReminderCopy.streakDay(for: tomorrow, summary: summary), 5)
        XCTAssertNil(ReminderCopy.streakDay(for: later, summary: summary))
        XCTAssertNil(ReminderCopy.streakDay(for: today, summary: summary))
    }

    func testNoStreakCopyForAStreakOfOne() throws {
        let calendar = utcCalendar
        let today = CalendarDay(date: date(2026, 12, 11, calendar), calendar: calendar)
        let logged = date(2026, 12, 11, calendar)
        let summary = LoggingStreakSummary.make(
            entries: [LoggingStreakEntry(dateLogged: logged, createdAt: logged)], today: today, flexDays: [])
        XCTAssertNil(ReminderCopy.streakDay(for: try XCTUnwrap(today.advanced(byDays: 1)), summary: summary))
    }

    func testHorizonStaysUnderThePendingNotificationLimit() {
        XCTAssertEqual(ReminderLimits.horizonDays(reminderCount: 1), 28)
        XCTAssertEqual(ReminderLimits.horizonDays(reminderCount: 2), 28)
        XCTAssertEqual(ReminderLimits.horizonDays(reminderCount: 3), 20)
        XCTAssertEqual(ReminderLimits.horizonDays(reminderCount: 0), 28)
        for count in 0...ReminderLimits.maxCount {
            XCTAssertLessThanOrEqual(ReminderLimits.horizonDays(reminderCount: count) * max(1, count), 64)
        }
    }

    func testFourWeekWindowSkipsLoggedDays() {
        let calendar = utcCalendar
        let start = date(2026, 12, 11, calendar)
        let days = ReminderScheduler.upcomingDays(
            from: start, count: 28, loggedDates: [date(2026, 12, 12, calendar)], calendar: calendar)
        XCTAssertEqual(days.count, 27)
        XCTAssertEqual(days.last, calendar.startOfDay(for: date(2027, 1, 7, calendar)))
    }

    private var utcCalendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
}
