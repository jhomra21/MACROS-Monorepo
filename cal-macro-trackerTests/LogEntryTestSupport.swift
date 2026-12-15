import Foundation
import SwiftData

@testable import cal_macro_tracker

nonisolated enum LogEntryTestSupport {
    static func entry(dateLogged: Date, createdAt: Date? = nil, name: String = "Food") -> LogEntry {
        LogEntry(
            foodItemID: nil, dateLogged: dateLogged, foodName: name, source: .custom, servingDescription: "1",
            gramsPerServing: 100, caloriesPerServing: 100, proteinPerServing: 10, fatPerServing: 5, carbsPerServing: 10,
            quantityMode: .servings, servingsConsumed: 1, caloriesConsumed: 100, proteinConsumed: 10, fatConsumed: 5,
            carbsConsumed: 10, createdAt: createdAt ?? dateLogged, updatedAt: dateLogged)
    }

    /// Collects every `ModelContext.didSave` notification posted while `work` runs, on whatever thread posted it.
    static func savedNotifications(during work: () throws -> Void) rethrows -> [Notification] {
        let lock = NSLock()
        nonisolated(unsafe) var collected: [Notification] = []
        let observer = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: nil, queue: nil) { notification in
            lock.withLock { collected.append(notification) }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        try work()
        return lock.withLock { collected }
    }
}
