import Foundation
import SwiftData

struct DailyMacroSnapshot: Hashable {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    /// Entries logged today. A zero total can still have entries, so the widget link reads this, not the totals.
    var entryCount = 0

    /// Where a tap on the personal widgets lands: Add Food on an empty day, otherwise Today.
    var openRequest: AppOpenRequest {
        entryCount == 0 ? .addFood(.addFood) : .today
    }

    static let empty = DailyMacroSnapshot(totals: .zero, goals: .default)
}

struct DailyNutritionSnapshot: Hashable {
    let totals: NutritionSnapshot
    let entryCount: Int
}

enum DailyMacroSnapshotLoader {
    static func load(for date: Date = .now, in container: ModelContainer) throws -> DailyMacroSnapshot {
        let modelContext = ModelContext(container)
        let entries: [LogEntry] = try modelContext.fetch(LogEntryQuery.descriptor(for: CalendarDay(date: date)))
        let goals = DailyGoals.activeRecord(from: try modelContext.fetch(FetchDescriptor<DailyGoals>()))

        return DailyMacroSnapshot(
            totals: NutritionSnapshot.totals(for: entries),
            goals: MacroGoalsSnapshot(goals: goals),
            entryCount: entries.count
        )
    }

    static func loadNutrition(for date: Date = .now, in container: ModelContainer, calendar: Calendar = .current) throws
        -> DailyNutritionSnapshot
    {
        let modelContext = ModelContext(container)
        let entries: [LogEntry] = try modelContext.fetch(LogEntryQuery.descriptor(for: CalendarDay(date: date, calendar: calendar)))
        return DailyNutritionSnapshot(totals: NutritionSnapshot.totals(for: entries), entryCount: entries.count)
    }
}
