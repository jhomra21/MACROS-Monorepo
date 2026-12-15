import SwiftData
import XCTest

@testable import cal_macro_tracker

/// Failure list: build/evidence/2026-12-14-perf-fixes/failure-modes.md (R1). Every scenario compares the store with the
/// full recomputation the app used before (every row, straight into `LoggingStreakSummary.make`) and records whether
/// the history had to be read again.
@MainActor
final class StreakSummaryStoreTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    private let calendar = Calendar.current
    private let now = Date.now
    private var today: CalendarDay { CalendarDay(date: now) }

    override func setUpWithError() throws {
        container = try AppModelContainerFactory.makePreviewContainer()
        // 3 years x 6 entries, with gaps and late-created days so the streak has breaks, flex bridges and uncounted days.
        for day in 0..<1095 {
            if day % 17 == 3 || (day > 600 && day % 41 == 0) { continue }
            for slot in 0..<6 {
                let base = calendar.date(byAdding: .day, value: -day, to: now)!
                let at = calendar.date(bySettingHour: 7 + slot * 2, minute: 0, second: 0, of: base)!
                context.insert(
                    LogEntryTestSupport.entry(dateLogged: at, createdAt: day % 29 == 5 ? at.addingTimeInterval(3 * 86_400) : at))
            }
        }
        try context.save()
    }

    private func entry(daysAgo: Int, hour: Int = 9, createdOffset: TimeInterval = 0) -> LogEntry {
        let at = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: calendar.date(byAdding: .day, value: -daysAgo, to: now)!)!
        return LogEntryTestSupport.entry(dateLogged: at, createdAt: at.addingTimeInterval(createdOffset))
    }

    private func entries(onDaysAgo daysAgo: Int) throws -> [LogEntry] {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
        return try context.fetch(FetchDescriptor<LogEntry>()).filter { calendar.isDate($0.dateLogged, inSameDayAs: day) }
    }

    private func direct(today: CalendarDay, flexDays: String) throws -> LoggingStreakSummary {
        var descriptor = LogEntryQuery.descriptor(start: .distantPast, end: today.dayInterval.end, order: .forward)
        descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
        return LoggingStreakSummary.make(
            entries: try context.fetch(descriptor).map { LoggingStreakEntry(dateLogged: $0.dateLogged, createdAt: $0.createdAt) },
            today: today, flexDays: FlexDayMarks.days(from: flexDays, calendar: today.resolvedCalendar))
    }

    /// Asserts equality with the full recomputation, and that the history was (or was not) read again.
    @discardableResult
    private func check(
        _ label: String, today day: CalendarDay? = nil, flexDays: String = "", rebuilds expected: Bool,
        file: StaticString = #filePath, line: UInt = #line
    ) throws -> LoggingStreakSummary {
        let day = day ?? today
        let before = StreakSummaryStore.rebuildCount(for: container)
        let actual = StreakSummaryStore.summary(in: context, today: day, flexDays: flexDays)
        let rebuilt = StreakSummaryStore.rebuildCount(for: container) > before
        XCTAssertEqual(actual, try direct(today: day, flexDays: flexDays), label, file: file, line: line)
        XCTAssertEqual(rebuilt, expected, "\(label): rebuild", file: file, line: line)
        return actual
    }

    func testSummaryMatchesFullRecomputationAcrossEdits() async throws {
        let flexKeys = [today.advanced(byDays: -40)!.sharingDayKey, today.advanced(byDays: -3)!.sharingDayKey].sorted()
            .joined(separator: ",")
        try check("initial", rebuilds: true)
        try check("initial with flex marks", flexDays: flexKeys, rebuilds: false)

        context.insert(entry(daysAgo: 0)); try context.save()
        try check("log today", rebuilds: false)
        context.insert(entry(daysAgo: -1)); try context.save()
        try check("future-dated entry is ignored", rebuilds: false)
        context.insert(entry(daysAgo: 3)); try context.save()
        try check("backdate fills a gap", rebuilds: false)
        context.insert(entry(daysAgo: 400)); context.insert(entry(daysAgo: 20, createdOffset: 9 * 86_400)); try context.save()
        try check("backdate old and late-created", rebuilds: false)

        try entries(onDaysAgo: 1).forEach { context.delete($0) }; try context.save()
        try check("delete all of yesterday", rebuilds: false)
        try entries(onDaysAgo: 300).forEach { context.delete($0) }; try context.save()
        try check("delete an old day with flex marks", flexDays: flexKeys, rebuilds: false)

        // Delete one old row and add another elsewhere in one save: the row count stays equal.
        if let oldRow = try entries(onDaysAgo: 500).first {
            context.delete(oldRow)
            context.insert(entry(daysAgo: 501)); try context.save()
            try check("swap one old row for another (same count)", rebuilds: false)
        }

        // Delete a covered day and add as many rows to another covered day: count and latest values match, and the
        // result changes, so only the row identities can show it.
        let before = StreakSummaryStore.summary(in: context, today: today, flexDays: "")
        let covered = try entries(onDaysAgo: 520)
        covered.forEach { context.delete($0) }
        covered.forEach { _ in context.insert(entry(daysAgo: 519)) }
        try context.save()
        XCTAssertNotEqual(before, try direct(today: today, flexDays: ""), "the swap must change the summary")
        try check("strict swap, same count and latest values", rebuilds: false)

        // One of several entries on a day, the earliest one, so the day's earliest createdAt moves.
        let today0 = try entries(onDaysAgo: 0)
        context.delete(try XCTUnwrap(today0.min { $0.createdAt < $1.createdAt })); try context.save()
        try check("delete the earliest entry of today", rebuilds: false)
        try entries(onDaysAgo: 0).forEach { context.delete($0) }; try context.save()
        try check("delete the rest of today", rebuilds: false)
        let bridge = try entries(onDaysAgo: 40).dropFirst()
        bridge.forEach { context.delete($0) }; try context.save()
        try check("delete some, not all, entries of an old day", rebuilds: false)

        let tomorrow = try XCTUnwrap(today.advanced(byDays: 1))
        try check("midnight rollover to tomorrow", today: tomorrow, rebuilds: false)
        try check("two days on", today: try XCTUnwrap(today.advanced(byDays: 2)), flexDays: flexKeys, rebuilds: false)
        try check("back to today", rebuilds: false)

        // Saves from a background context, as the backup importer does.
        let container = try XCTUnwrap(container)
        let doomed = try XCTUnwrap(try entries(onDaysAgo: 200).first).persistentModelID
        let seed = [entry(daysAgo: 0, hour: 10), entry(daysAgo: 2, hour: 10), entry(daysAgo: 250, hour: 10)]
        let backgroundEntries = seed.map { ($0.dateLogged, $0.createdAt) }
        await Task.detached {
            let background = ModelContext(container)
            for (logged, created) in backgroundEntries {
                background.insert(LogEntryTestSupport.entry(dateLogged: logged, createdAt: created))
            }
            if let row = background.model(for: doomed) as? LogEntry { background.delete(row) }
            try? background.save()
        }.value
        try check("insert and delete saved from a background context", rebuilds: false)

        context.insert(WeightEntry(day: "2026-12-14", recordedAt: now, weightKg: 70)); try context.save()
        try check("a save that touches no log entry", rebuilds: false)

        for offset in 0..<200 { context.insert(entry(daysAgo: 600 + offset, hour: 11)) }
        try context.save()
        try check("bulk insert (a backup import) rebuilds", rebuilds: true)

        var otherZone = Calendar(identifier: .gregorian)
        otherZone.timeZone = TimeZone(secondsFromGMT: 14 * 3_600)!
        let shifted = CalendarDay(date: now, calendar: otherZone)
        try check("time zone change rebuilds", today: shifted, rebuilds: true)
        try check("time zone change back rebuilds", rebuilds: true)
    }

    /// A Replace import saves from a background model actor and can keep the row count while moving every date. The
    /// listener of `StreakSummaryStore.didChange` asks for a summary at once, as the streak card does; it must already
    /// see the import, or the card would cache the old streak.
    func testReplaceImportWithSameCountAndDifferentDatesIsSeenByTheFirstListener() async throws {
        let other = try AppModelContainerFactory.makePreviewContainer()
        let seedContext = other.mainContext
        for day in 0..<10 { seedContext.insert(entry(daysAgo: day)) }
        try seedContext.save()
        let suite = "StreakSummaryStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let settings = BackupSettings.current(standardDefaults: defaults, ringDefaults: defaults)
        var backup = try BackupExporter.makeBackup(from: seedContext, settings: settings)
        XCTAssertEqual(backup.logEntries.count, 10)
        // Same rows (and count), every one moved back 20 days: today's streak ends, and the old days are a new run.
        backup.logEntries = backup.logEntries.map {
            var moved = $0
            moved.dateLogged = calendar.date(byAdding: .day, value: -20, to: $0.dateLogged)!
            moved.createdAt = moved.dateLogged
            return moved
        }
        let before = StreakSummaryStore.summary(in: seedContext, today: today, flexDays: "")
        XCTAssertEqual(before.current, 10)

        let listenerSawIt = expectation(description: "listener asked for a summary after the import")
        listenerSawIt.assertForOverFulfill = false
        nonisolated(unsafe) var seen: LoggingStreakSummary?
        let observer = NotificationCenter.default.addObserver(
            forName: StreakSummaryStore.didChange, object: nil, queue: nil
        ) { _ in
            MainActor.assumeIsolated {
                let summary = StreakSummaryStore.summary(in: seedContext, today: self.today, flexDays: "")
                if summary != before {
                    seen = summary
                    listenerSawIt.fulfill()
                }
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }

        try await BackupImporter.apply(
            backup, to: other, mode: .replace, standardDefaults: defaults, ringDefaults: defaults)
        await fulfillment(of: [listenerSawIt], timeout: 10)

        var descriptor = FetchDescriptor<LogEntry>()
        descriptor.propertiesToFetch = [\LogEntry.dateLogged, \LogEntry.createdAt]
        let expected = LoggingStreakSummary.make(
            entries: try ModelContext(other).fetch(descriptor).map {
                LoggingStreakEntry(dateLogged: $0.dateLogged, createdAt: $0.createdAt)
            }, today: today, flexDays: [])
        XCTAssertEqual(seen, expected)
        XCTAssertEqual(expected.current, 0)
        XCTAssertEqual(StreakSummaryStore.summary(in: seedContext, today: today, flexDays: ""), expected)
    }

    /// The earliest createdAt of a day is cached, so only deleting that entry may move it. Three entries on one old day:
    /// the earliest was made in time (the day counts), the other two were made late. Delete the earliest and the day
    /// stops counting; delete a late one and nothing changes.
    func testDeletingTheEarliestEntryOfADayMovesTheCachedValueAndOthersDoNot() throws {
        for row in try context.fetch(FetchDescriptor<LogEntry>()) { context.delete(row) }
        let late: TimeInterval = 5 * 86_400
        let early = entry(daysAgo: 10, hour: 8)
        context.insert(early)
        let lateA = entry(daysAgo: 10, hour: 9, createdOffset: late)
        let lateB = entry(daysAgo: 10, hour: 10, createdOffset: late + 60)
        context.insert(lateA)
        context.insert(lateB)
        try context.save()
        let counted = try check("three entries on one day", rebuilds: true)
        XCTAssertEqual(counted.lastCountedDay, today.advanced(byDays: -10))

        context.delete(lateA); try context.save()
        XCTAssertEqual(try check("delete a late entry", rebuilds: false).lastCountedDay, today.advanced(byDays: -10))
        context.delete(early); try context.save()
        let moved = try check("delete the earliest entry", rebuilds: false)
        XCTAssertNil(moved.lastCountedDay, "the one left was created too late to count")
        XCTAssertEqual(moved.totalLoggedDays, 1)
        context.delete(lateB); try context.save()
        XCTAssertEqual(try check("delete the last entry of the day", rebuilds: false).totalLoggedDays, 0)
    }

    func testAnotherContainerNeverReusesTheIndex() throws {
        try check("first container", rebuilds: true)
        let other = try AppModelContainerFactory.makePreviewContainer()
        other.mainContext.insert(entry(daysAgo: 0))
        try other.mainContext.save()
        let before = StreakSummaryStore.rebuildCount(for: other)
        let summary = StreakSummaryStore.summary(in: other.mainContext, today: today, flexDays: "")
        XCTAssertEqual(StreakSummaryStore.rebuildCount(for: other), before + 1)
        XCTAssertEqual(summary.totalLoggedDays, 1)
    }
}
