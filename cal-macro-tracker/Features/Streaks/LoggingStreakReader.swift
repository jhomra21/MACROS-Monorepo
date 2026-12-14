import SwiftData
import SwiftUI

/// Builds the streak summary from every log entry's two dates and records earned badges.
///
/// The history is not held in a live query. A summary is memoized on a cheap fingerprint (entry count, latest
/// `dateLogged`, latest `createdAt`, today, flex marks), so parent re-renders and screen changes cost a few
/// indexed queries at most, and the full two-column fetch runs only after the history actually changed. `best` and
/// `totalLoggedDays` depend on the whole history, so the fetch stays unbounded when it does run.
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
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
                saveCount &+= 1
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

/// The latest summary, shared by every reader (Today and the streak card) and kept across view re-creation.
/// Main-actor only; it holds one entry because only one store and one day are live at a time.
@MainActor
enum StreakSummaryStore {
    private struct Fingerprint: Equatable {
        let container: ObjectIdentifier
        let today: CalendarDay
        let flexDays: String
        let count: Int
        let latestLogged: Date?
        let latestCreated: Date?
    }

    private static var latest: (fingerprint: Fingerprint, summary: LoggingStreakSummary)?

    static func summary(in context: ModelContext, today: CalendarDay, flexDays: String) -> LoggingStreakSummary {
        // Entries dated after today do not count, so they must not change the fingerprint either.
        let end = today.dayInterval.end
        let fingerprint = fingerprint(in: context, today: today, flexDays: flexDays, end: end)
        if let fingerprint, let latest, latest.fingerprint == fingerprint { return latest.summary }

        var descriptor = LogEntryQuery.descriptor(start: .distantPast, end: end, order: .forward)
        descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
        let entries = (try? context.fetch(descriptor)) ?? []
        let summary = LoggingStreakSummary.make(
            entries: entries.map { LoggingStreakEntry(dateLogged: $0.dateLogged, createdAt: $0.createdAt) },
            today: today,
            flexDays: FlexDayMarks.days(from: flexDays, calendar: today.resolvedCalendar)
        )
        latest = fingerprint.map { ($0, summary) }
        return summary
    }

    private static func fingerprint(
        in context: ModelContext, today: CalendarDay, flexDays: String, end: Date
    ) -> Fingerprint? {
        let before = #Predicate<LogEntry> { $0.dateLogged < end }
        guard let count = try? context.fetchCount(FetchDescriptor<LogEntry>(predicate: before)) else { return nil }

        func newest(by keyPath: KeyPath<LogEntry, Date>) -> Date? {
            var descriptor = FetchDescriptor<LogEntry>(predicate: before, sortBy: [SortDescriptor(keyPath, order: .reverse)])
            descriptor.fetchLimit = 1
            descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
            return (try? context.fetch(descriptor))?.first?[keyPath: keyPath]
        }

        return Fingerprint(
            container: ObjectIdentifier(context.container),
            today: today,
            flexDays: flexDays,
            count: count,
            latestLogged: newest(by: \.dateLogged),
            latestCreated: newest(by: \.createdAt)
        )
    }
}
