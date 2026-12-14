import SwiftData
import XCTest

@testable import cal_macro_tracker

@MainActor
final class LogHistoryChangeTests: XCTestCase {
    private var container: ModelContainer!

    override func setUpWithError() throws {
        container = try AppModelContainerFactory.makePreviewContainer()
    }

    func testSavingOnlyAWeightEntryIsNotALogHistoryChange() throws {
        let context = container.mainContext
        let notifications = try LogEntryTestSupport.savedNotifications {
            context.insert(WeightEntry(day: "2026-12-14", recordedAt: .now, weightKg: 70))
            try context.save()
        }
        XCTAssertFalse(notifications.isEmpty)
        XCTAssertTrue(notifications.allSatisfy { LogHistoryChange.touchesLogEntries($0) == false })
    }

    func testInsertingAndDeletingALogEntryAreLogHistoryChanges() throws {
        let context = container.mainContext
        let entry = LogEntryTestSupport.entry(dateLogged: .now)
        let inserted = try LogEntryTestSupport.savedNotifications {
            context.insert(entry)
            try context.save()
        }
        XCTAssertTrue(inserted.contains { LogHistoryChange.touchesLogEntries($0) })
        let deleted = try LogEntryTestSupport.savedNotifications {
            context.delete(entry)
            try context.save()
        }
        XCTAssertTrue(deleted.contains { LogHistoryChange.touchesLogEntries($0) })
    }

    func testUpdatingALogEntryIsNotALogHistoryChange() throws {
        let context = container.mainContext
        let entry = LogEntryTestSupport.entry(dateLogged: .now)
        context.insert(entry)
        try context.save()
        let notifications = try LogEntryTestSupport.savedNotifications {
            entry.foodName = "Renamed"
            try context.save()
        }
        XCTAssertFalse(notifications.isEmpty)
        XCTAssertTrue(notifications.allSatisfy { LogHistoryChange.touchesLogEntries($0) == false })
    }

    func testNotificationWithoutIdentifiersCountsAsAChange() {
        XCTAssertTrue(LogHistoryChange.touchesLogEntries(Notification(name: ModelContext.didSave)))
    }

    /// The real case: a model actor saves on its own executor, as the backup importer does.
    func testSaveFromABackgroundContextIsReportedAndHandledOnMain() async throws {
        let container = try XCTUnwrap(container)
        let handled = expectation(description: "handled on main")
        let observer = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: nil, queue: nil) { notification in
            guard LogHistoryChange.touchesLogEntries(notification) else { return }
            let postedOffMain = Thread.isMainThread == false
            LogHistoryChange.onMain {
                XCTAssertTrue(postedOffMain, "the test needs a save that is posted off the main thread")
                XCTAssertTrue(Thread.isMainThread)
                handled.fulfill()
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        await Task.detached {
            let context = ModelContext(container)
            context.insert(LogEntryTestSupport.entry(dateLogged: .now))
            try? context.save()
        }.value
        await fulfillment(of: [handled], timeout: 10)
    }

    func testOnMainRunsAtOnceWhenAlreadyOnMain() {
        var ran = false
        LogHistoryChange.onMain { ran = true }
        XCTAssertTrue(ran)
    }
}
