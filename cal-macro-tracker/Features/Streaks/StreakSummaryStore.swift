import OSLog
import SwiftData

/// Builds streak summaries without reading the log history on every log.
///
/// The store keeps one index for the whole app: for each local day, the `createdAt` of each entry logged on it. That
/// is all the streak rules read (whether a day has an entry, and whether one was created in time), so a summary built
/// from the index equals one built from every row, including `best` and `totalLoggedDays`.
///
/// The index is built once with a full read, then updated from the saves that inserted or deleted log entries (see
/// `LogHistoryChange`), so a log, a delete of today's or an old entry, a screen change and the day rolling over
/// cost no history read. It is rebuilt only for a different container, a calendar or time zone change, a bulk save (a
/// backup import or restore) or when the row count in the store disagrees with the index. Updating a row cannot move
/// it: `dateLogged` and `createdAt` are never reassigned after a row is created.
///
/// One index is kept per container (a few at most; the app has one, tests have several). Main-actor only. Saves can
/// come from any thread, so their identifiers wait behind a lock, per container, until that container's next summary.
@MainActor
enum StreakSummaryStore {
    /// More changed rows than this between two summaries is a bulk change, where one rebuild is cheaper than fetching.
    private static let incrementalLimit = 64
    private static let maxIndexes = 4

    private struct Pending: Sendable {
        var inserted: Set<PersistentIdentifier> = []
        var deleted: Set<PersistentIdentifier> = []
        var needsRebuild = false

        mutating func record(_ changes: LogHistoryChange.Identifiers) {
            guard needsRebuild == false else { return }
            inserted.formUnion(changes.inserted)
            deleted.formUnion(changes.deleted)
            if changes.isUnknown || inserted.count + deleted.count > StreakSummaryStore.incrementalLimit {
                needsRebuild = true
                inserted = []
                deleted = []
            }
        }
    }

    private struct Index {
        /// Held, so the address the index is filed under cannot be reused by another container while it exists.
        let container: ModelContainer
        let calendar: Calendar
        var lastUsed = 0
        var memo: (today: CalendarDay, flexDays: String, summary: LoggingStreakSummary)?
        private(set) var createdByDay: [Date: [PersistentIdentifier: Date]] = [:]
        private(set) var dayByID: [PersistentIdentifier: Date] = [:]
        /// The earliest `createdAt` of each logged day, kept up to date by `add` and `remove` so building a summary
        /// reads one value per day instead of every entry.
        private(set) var earliestByDay: [Date: Date] = [:]

        init(container: ModelContainer, calendar: Calendar) {
            self.container = container
            self.calendar = calendar
        }

        @discardableResult
        mutating func add(_ id: PersistentIdentifier, dateLogged: Date, createdAt: Date) -> Bool {
            guard dayByID[id] == nil else { return false }
            memo = nil
            let day = calendar.startOfDay(for: dateLogged)
            createdByDay[day, default: [:]][id] = createdAt
            dayByID[id] = day
            earliestByDay[day] = Swift.min(earliestByDay[day] ?? createdAt, createdAt)
            return true
        }

        @discardableResult
        mutating func remove(_ id: PersistentIdentifier) -> Bool {
            guard let day = dayByID.removeValue(forKey: id) else { return false }
            memo = nil
            let removedCreatedAt = createdByDay[day]?.removeValue(forKey: id)
            guard let remaining = createdByDay[day]?.values, remaining.isEmpty == false else {
                createdByDay[day] = nil
                earliestByDay[day] = nil
                return true
            }
            // Only deleting the earliest entry of a day can move that day's value, and it costs that day's entries.
            if removedCreatedAt == earliestByDay[day] { earliestByDay[day] = remaining.min() }
            return true
        }

        /// One entry per logged day, created when the earliest entry of that day was.
        var entries: [LoggingStreakEntry] {
            earliestByDay.map { LoggingStreakEntry(dateLogged: $0.key, createdAt: $0.value) }
        }
    }

    /// Posted on the main actor after a save that inserted or deleted log entries has been recorded, so a listener that
    /// asks for a summary then always sees that save. Views listen to this, never to `ModelContext.didSave`: with two
    /// observers of the same save, the view could ask before the index heard about it and cache a stale streak.
    static let didChange = Notification.Name("StreakSummaryStore.didChange")

    private static let pending = OSAllocatedUnfairLock(initialState: [ObjectIdentifier: Pending]())

    /// The one observer of `ModelContext.didSave`. It runs on the thread that saved, which is not the main thread when
    /// a background model actor saves (the backup importer): it records first, then announces on the main actor.
    private static let observer: NSObjectProtocol = NotificationCenter.default.addObserver(
        forName: ModelContext.didSave, object: nil, queue: nil
    ) { notification in
        guard let changes = LogHistoryChange.identifiers(in: notification) else { return }
        let source = (notification.object as? ModelContext).map { ObjectIdentifier($0.container) }
        pending.withLock { all in
            if let source {
                all[source]?.record(changes)
            } else {
                // A save that does not say which store it belongs to could be any of them.
                for key in all.keys { all[key]?.record(LogHistoryChange.Identifiers(isUnknown: true)) }
            }
        }
        LogHistoryChange.onMain { NotificationCenter.default.post(name: didChange, object: nil) }
    }

    /// Installs the observer. Called by the first view that reads summaries, before any summary is asked for.
    static func start() { _ = observer }

    private static var indexes: [ObjectIdentifier: Index] = [:]
    private static var tick = 0

    #if DEBUG
    private static var rebuilds: [ObjectIdentifier: Int] = [:]

    /// Full reads of a container's history so far. Visible to tests, which assert that a delete or a new day does not
    /// read it again.
    static func rebuildCount(for container: ModelContainer) -> Int { rebuilds[ObjectIdentifier(container)] ?? 0 }
    #endif

    static func summary(in context: ModelContext, today: CalendarDay, flexDays: String) -> LoggingStreakSummary {
        start()
        let calendar = today.resolvedCalendar
        let key = ObjectIdentifier(context.container)
        let changes = pending.withLock { all in
            let taken = all[key]
            all[key] = Pending()
            return taken
        }
        refresh(key: key, in: context, calendar: calendar, changes: changes)

        guard var index = indexes[key] else {
            return LoggingStreakSummary.make(entries: [], today: today, flexDays: [])
        }
        tick += 1
        index.lastUsed = tick
        defer { indexes[key] = index }
        if let memo = index.memo, memo.today == today, memo.flexDays == flexDays { return memo.summary }
        let flex = FlexDayMarks.days(from: flexDays, calendar: calendar)
        let summary = LoggingStreakSummary.make(entries: index.entries, today: today, flexDays: flex)
        index.memo = (today, flexDays, summary)
        return summary
    }

    /// `changes` is nil when this container has no index yet.
    private static func refresh(key: ObjectIdentifier, in context: ModelContext, calendar: Calendar, changes: Pending?) {
        if let changes, let current = indexes[key], current.calendar == calendar, changes.needsRebuild == false,
            applyIncrementally(changes, key: key, in: context)
        {
            return
        }
        rebuild(key: key, in: context, calendar: calendar)
    }

    /// False when the index cannot be trusted afterwards, so the caller rebuilds it.
    private static func applyIncrementally(_ changes: Pending, key: ObjectIdentifier, in context: ModelContext) -> Bool {
        for id in changes.deleted { indexes[key]?.remove(id) }
        if changes.inserted.isEmpty == false {
            let ids = changes.inserted
            var descriptor = FetchDescriptor<LogEntry>(predicate: #Predicate { ids.contains($0.persistentModelID) })
            descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
            guard let inserted = try? context.fetch(descriptor) else { return false }
            for entry in inserted {
                indexes[key]?.add(entry.persistentModelID, dateLogged: entry.dateLogged, createdAt: entry.createdAt)
            }
        }
        // A save this store never heard about, or a row not readable yet, shows up as a different row count.
        guard let total = try? context.fetchCount(FetchDescriptor<LogEntry>()) else { return false }
        return total == indexes[key]?.dayByID.count
    }

    private static func rebuild(key: ObjectIdentifier, in context: ModelContext, calendar: Calendar) {
        #if DEBUG
        rebuilds[key, default: 0] += 1
        #endif
        // Saves from here on are recorded for this container, and applying one the fetch below already saw is harmless.
        pending.withLock { $0[key] = Pending() }
        var descriptor = FetchDescriptor<LogEntry>()
        descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
        guard let entries = try? context.fetch(descriptor) else {
            indexes[key] = nil
            return
        }
        var rebuilt = Index(container: context.container, calendar: calendar)
        for entry in entries {
            rebuilt.add(entry.persistentModelID, dateLogged: entry.dateLogged, createdAt: entry.createdAt)
        }
        tick += 1
        rebuilt.lastUsed = tick
        indexes[key] = rebuilt
        // The one just built is the most recently used, so it is never the one dropped.
        if indexes.count > maxIndexes, let oldest = indexes.min(by: { $0.value.lastUsed < $1.value.lastUsed })?.key {
            indexes[oldest] = nil
            pending.withLock { $0[oldest] = nil }
        }
    }
}
