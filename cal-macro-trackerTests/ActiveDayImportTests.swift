import SwiftData
import XCTest

@testable import cal_macro_tracker

/// Failure mode 19 in ActiveDayTests.md: a backup import must never count as a day N log. The reporter listens to the real
/// notification centre exactly as the app does, and a log notification is the positive control.
@MainActor
final class ActiveDayImportTests: XCTestCase {
    func testABackupImportSendsNothingAndASingleLogNotificationSendsDayZero() async throws {
        let suite = "active-day-import-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let sent = SentDays()
        let reporter = ActiveDayReporter(
            store: ActiveDayStore(defaults: defaults),
            send: { event in
                sent.days.append(event.day)
                return .accepted
            },
            hasCompletedOnboarding: { true })
        ActiveDayStore(defaults: defaults).cohort = ActiveDayCohort(
            installDay: ActiveDayRule.dayKey(.now, calendar: .current), cohortWeek: ActiveDayRule.cohortWeek(forInstallAt: .now))
        reporter.observeLogs()

        let source = try makeContainer()
        let now = Date.now
        source.mainContext.insert(
            LogEntry(
                dateLogged: now, foodName: "Oats", source: .custom, servingDescription: "1 bowl", gramsPerServing: 80,
                caloriesPerServing: 300, proteinPerServing: 12, fatPerServing: 5, carbsPerServing: 50, quantityMode: .servings,
                servingsConsumed: 1, caloriesConsumed: 300, proteinConsumed: 12, fatConsumed: 5, carbsConsumed: 50,
                createdAt: now, updatedAt: now))
        let backup = try BackupExporter.makeBackup(
            from: source.mainContext, exportedAt: now, appVersion: "1.5",
            settings: .current(standardDefaults: defaults, ringDefaults: defaults))
        let target = try makeContainer()
        var logNotifications = 0
        let observer = NotificationCenter.default.addObserver(forName: .didSuccessfullyLogFood, object: nil, queue: .main) { _ in
            logNotifications += 1
        }
        defer { NotificationCenter.default.removeObserver(observer) }

        try await BackupImporter.apply(backup, to: target, mode: .replace, standardDefaults: defaults, ringDefaults: defaults)
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(logNotifications, 0, "an import posts no log notification")
        XCTAssertTrue(sent.days.isEmpty)
        XCTAssertTrue(ActiveDayStore(defaults: defaults).pendingDays.isEmpty)

        NotificationCenter.default.post(name: .didSuccessfullyLogFood, object: nil)
        for _ in 0..<50 where sent.days.isEmpty { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertEqual(sent.days, [0])
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: DailyGoals.self, BodyProfile.self, FoodItem.self, Meal.self, MealComponent.self,
            LoggedMealComponentSnapshot.self, LogEntry.self, WeightEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }
}

@MainActor
private final class SentDays {
    var days: [Int] = []
}
