import Foundation
import XCTest
@testable import cal_macro_tracker

final class WidgetHabitTests: XCTestCase {
    // Failure inventory: a stale streak must not show as current; an empty day must open Add Food while a day with
    // zero-calorie entries must not; unknown or malformed links must not route; storage must reject other versions.
    private let calendar = Calendar(identifier: .gregorian)
    private lazy var today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 9))!

    private func key(daysAgo: Int) -> String {
        SharedPersonWidgetClock.dayKey(for: calendar.date(byAdding: .day, value: -daysAgo, to: today)!, calendar: calendar)
    }

    func testStreakShowsWhenLastCountedDayIsTodayOrYesterday() {
        for daysAgo in [0, 1] {
            let record = WidgetHabitRecord(streakDays: 6, lastCountedDay: key(daysAgo: daysAgo), lastFoodName: nil)
            XCTAssertEqual(record.displayedStreakDays(on: today, calendar: calendar), 6)
        }
    }

    func testStreakHidesWhenOlderOrMissing() {
        let old = WidgetHabitRecord(streakDays: 6, lastCountedDay: key(daysAgo: 2), lastFoodName: nil)
        XCTAssertEqual(old.displayedStreakDays(on: today, calendar: calendar), 0)
        let none = WidgetHabitRecord(streakDays: 0, lastCountedDay: nil, lastFoodName: "Rice")
        XCTAssertEqual(none.displayedStreakDays(on: today, calendar: calendar), 0)
    }

    func testPublisherRecordUsesTheAppStreakRules() {
        let day = CalendarDay(date: today, calendar: calendar)
        let entries = (0..<3).map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            return LoggingStreakEntry(dateLogged: date, createdAt: date)
        }
        let record = WidgetHabitPublisher.record(entries: entries, lastFoodName: "Oats", today: day, flexDays: [])
        XCTAssertEqual(record.streakDays, 3)
        XCTAssertEqual(record.lastCountedDay, key(daysAgo: 0))
        XCTAssertEqual(record.lastFoodName, "Oats")
    }

    func testWidgetLinkOpensAddFoodOnEmptyDayAndTodayOtherwise() {
        XCTAssertEqual(DailyMacroSnapshot.empty.openRequest, .addFood(.addFood))
        let logged = DailyMacroSnapshot(totals: .zero, goals: .default, entryCount: 1)
        XCTAssertEqual(logged.openRequest, .today)
    }

    func testOpenRequestURLsRoundTrip() {
        for request in [AppOpenRequest.today, .logAgain, .addFood(.addFood)] {
            XCTAssertEqual(AppOpenRequest(url: request.url), request)
        }
        XCTAssertNil(AppOpenRequest(url: URL(string: "calmacrotracker://nowhere")!))
        XCTAssertNil(AppOpenRequest(url: URL(string: "https://today")!))
    }

    func testStorageRoundTripsAndRejectsOtherVersions() throws {
        let suiteName = "WidgetHabitTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storage = WidgetHabitStorage(defaults: defaults)
        XCTAssertNil(storage.record)

        let record = WidgetHabitRecord(streakDays: 4, lastCountedDay: "2026-12-11", lastFoodName: "Oats")
        storage.write(record)
        XCTAssertEqual(storage.record, record)

        defaults.set(Data(#"{"version":99,"streakDays":4}"#.utf8), forKey: WidgetHabitStorage.key)
        XCTAssertNil(storage.record)
    }
}
