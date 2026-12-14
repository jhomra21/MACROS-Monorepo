import OSLog
import SwiftData
import SwiftUI

/// Builds the streak summary from the log entries' two dates and records earned badges.
///
/// The history is not held in a live query. `StreakSummaryStore` keeps a per-day index of it and updates that index
/// from the saves that changed log entries, so a parent re-render, a screen change, a new log, a delete or a new day
/// does not read the history again.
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
