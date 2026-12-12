import Foundation
import SwiftData

/// Writes the streak and last food for the widget and the Log Again control, using the same summary the app shows.
enum WidgetHabitPublisher {
    static func record(
        entries: [LoggingStreakEntry],
        lastFoodName: String?,
        today: CalendarDay,
        flexDays: Set<CalendarDay>
    ) -> WidgetHabitRecord {
        let summary = LoggingStreakSummary.make(entries: entries, today: today, flexDays: flexDays)
        return WidgetHabitRecord(
            streakDays: summary.current,
            lastCountedDay: summary.lastCountedDay?.sharingDayKey,
            lastFoodName: lastFoodName
        )
    }

    static func publish(
        from container: ModelContainer,
        today: CalendarDay = CalendarDay(date: .now),
        defaults: UserDefaults = .standard,
        storage: WidgetHabitStorage = .shared
    ) {
        let context = ModelContext(container)
        var descriptor = LogEntryQuery.descriptor(start: .distantPast, end: today.dayInterval.end, order: .forward)
        descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
        guard let entries = try? context.fetch(descriptor) else { return }
        storage.write(
            record(
                entries: entries.map { LoggingStreakEntry(dateLogged: $0.dateLogged, createdAt: $0.createdAt) },
                lastFoodName: LastLoggedFood.entry(in: context)?.foodName,
                today: today,
                flexDays: FlexDayMarks.days(
                    from: defaults.string(forKey: AppStorageKeys.streakFlexDays) ?? "", calendar: today.resolvedCalendar)
            )
        )
    }
}
