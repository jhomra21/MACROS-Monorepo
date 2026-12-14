import OSLog
import SwiftData
import SwiftUI

/// Builds the streak summary from the log entries' two dates and records earned badges.
///
/// The history is not held in a live query. `StreakSummaryStore` keeps a reduced copy of the older history, so a
/// parent re-render, a screen change or a new log fetches only the last few days. `best` and `totalLoggedDays`
/// depend on the whole history, which is why the reduced copy covers all of it rather than a window.
struct LoggingStreakReader<Content: View>: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.streakFlexDays) private var flexDays = ""
    @AppStorage(AppStorageKeys.streakHighestBadgeDays) private var highestBadgeDays = 0
    @State private var cache = Cache()
    /// Bumped after every save, so history that changed without changing today or the flex marks is noticed.
    @State private var saveCount = 0

    let today: CalendarDay
    @ViewBuilder let content: (LoggingStreakSummary, [StreakBadge]) -> Content

    init(
        today: CalendarDay,
        @ViewBuilder content: @escaping (LoggingStreakSummary, [StreakBadge]) -> Content
    ) {
        self.today = today
        self.content = content
    }

    var body: some View {
        let summary = summary
        content(summary, StreakBadge.earned(best: summary.best, highestEarnedDays: highestBadgeDays))
            .onChange(of: summary.best, initial: true) { _, best in
                let earnedDays = StreakBadge.earned(best: best, highestEarnedDays: highestBadgeDays).last?.days ?? 0
                if earnedDays > highestBadgeDays { highestBadgeDays = earnedDays }
            }
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { notification in
                guard LogHistoryChange.touchesLogEntries(notification) else { return }
                LogHistoryChange.onMain { saveCount &+= 1 }
            }
    }

    private var summary: LoggingStreakSummary {
        let request = Request(today: today, flexDays: flexDays, saveCount: saveCount)
        if let summary = cache.summary, cache.request == request { return summary }
        let summary = StreakSummaryStore.summary(in: modelContext, today: today, flexDays: flexDays)
        cache.request = request
        cache.summary = summary
        return summary
    }

    private struct Request: Equatable {
        let today: CalendarDay
        let flexDays: String
        let saveCount: Int
    }

    /// Memoization only. It is written while the body runs and is never read by SwiftUI, so it needs no observation.
    private final class Cache {
        var request: Request?
        var summary: LoggingStreakSummary?
    }
}

/// Builds summaries without reading the whole history on every log.
///
/// Entries older than two days before today are reduced once to one entry per day (the day, and the earliest
/// `createdAt` that day). The streak rules only ask whether a day has an entry and whether any entry on it was
/// created in time, and the earliest `createdAt` answers both, so the summary is identical to one built from every
/// row. That reduced history is reused while a fingerprint of those older rows (count, latest `dateLogged`, latest
/// `createdAt`) and a counter of saves that deleted any log entry is unchanged; only the last few days are fetched
/// again. Backdating a log into the older rows changes the count and rebuilds it. A delete rebuilds it too, which also
/// covers a delete plus an insert in one save that leaves the count equal. `dateLogged` and `createdAt` are never
/// reassigned after a row is created, so updates cannot change either.
///
/// One value is kept for the whole app, shared by Today and the streak card and surviving view re-creation.
/// Main-actor only; only one store and one day are live at a time.
@MainActor
enum StreakSummaryStore {
    private struct Baseline: Equatable {
        let container: ObjectIdentifier
        let deletions: Int
        let calendar: Calendar
        let boundary: Date
        let count: Int
        let latestLogged: Date?
        let latestCreated: Date?
    }

    private struct Memo: Equatable {
        let baseline: Baseline
        let recent: [LoggingStreakEntry]
        let today: CalendarDay
        let flexDays: String
    }

    /// Counts saves that deleted a log entry. The observer runs on whichever thread saved, so the counter is locked.
    private static let deletions = OSAllocatedUnfairLock(initialState: 0)
    private static let deletionObserver: NSObjectProtocol = NotificationCenter.default.addObserver(
        forName: ModelContext.didSave, object: nil, queue: nil
    ) { notification in
        let key = ModelContext.NotificationKey.deletedIdentifiers.rawValue
        guard let deleted = notification.userInfo?[key] as? [PersistentIdentifier],
            deleted.contains(where: { $0.entityName == String(describing: LogEntry.self) })
        else { return }
        deletions.withLock { $0 &+= 1 }
    }

    private static var baselineDays: (baseline: Baseline, days: [LoggingStreakEntry])?
    private static var latest: (memo: Memo, summary: LoggingStreakSummary)?

    static func summary(in context: ModelContext, today: CalendarDay, flexDays: String) -> LoggingStreakSummary {
        _ = deletionObserver
        // Entries dated after today do not count, so they never enter either part.
        let end = today.dayInterval.end
        let boundary = today.advanced(byDays: -2)?.startDate ?? today.startDate
        let flex = FlexDayMarks.days(from: flexDays, calendar: today.resolvedCalendar)

        guard let baseline = baseline(in: context, calendar: today.resolvedCalendar, boundary: boundary) else {
            return LoggingStreakSummary.make(entries: entries(in: context, from: .distantPast, to: end), today: today, flexDays: flex)
        }
        let recent = entries(in: context, from: boundary, to: end)
        let memo = Memo(baseline: baseline, recent: recent, today: today, flexDays: flexDays)
        if let latest, latest.memo == memo { return latest.summary }

        let older = olderDays(in: context, baseline: baseline)
        let summary = LoggingStreakSummary.make(entries: older + recent, today: today, flexDays: flex)
        latest = (memo, summary)
        return summary
    }

    private static func baseline(in context: ModelContext, calendar: Calendar, boundary: Date) -> Baseline? {
        let older = #Predicate<LogEntry> { $0.dateLogged < boundary }
        guard let count = try? context.fetchCount(FetchDescriptor<LogEntry>(predicate: older)) else { return nil }

        func newest(by keyPath: KeyPath<LogEntry, Date>) -> Date? {
            var descriptor = FetchDescriptor<LogEntry>(predicate: older, sortBy: [SortDescriptor(keyPath, order: .reverse)])
            descriptor.fetchLimit = 1
            descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
            return (try? context.fetch(descriptor))?.first?[keyPath: keyPath]
        }

        return Baseline(
            container: ObjectIdentifier(context.container),
            deletions: deletions.withLock { $0 },
            calendar: calendar,
            boundary: boundary,
            count: count,
            latestLogged: newest(by: \.dateLogged),
            latestCreated: newest(by: \.createdAt)
        )
    }

    /// One entry per day before the boundary, rebuilt only when the baseline fingerprint changed.
    private static func olderDays(in context: ModelContext, baseline: Baseline) -> [LoggingStreakEntry] {
        if let baselineDays, baselineDays.baseline == baseline { return baselineDays.days }

        var earliestCreated: [Date: Date] = [:]
        for entry in entries(in: context, from: .distantPast, to: baseline.boundary) {
            let day = baseline.calendar.startOfDay(for: entry.dateLogged)
            earliestCreated[day] = min(earliestCreated[day] ?? entry.createdAt, entry.createdAt)
        }
        let days = earliestCreated.map { LoggingStreakEntry(dateLogged: $0.key, createdAt: $0.value) }
            .sorted { $0.dateLogged < $1.dateLogged }
        baselineDays = (baseline, days)
        return days
    }

    private static func entries(in context: ModelContext, from start: Date, to end: Date) -> [LoggingStreakEntry] {
        var descriptor = LogEntryQuery.descriptor(start: start, end: end, order: .forward)
        descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
        let fetched = (try? context.fetch(descriptor)) ?? []
        return fetched.map { LoggingStreakEntry(dateLogged: $0.dateLogged, createdAt: $0.createdAt) }
    }
}
