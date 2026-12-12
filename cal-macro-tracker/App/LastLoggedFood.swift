import Foundation
import SwiftData

/// The newest single food in the log. Meals are skipped because they reopen through their own detail screen.
enum LastLoggedFood {
    private static let scanLimit = 25

    static func entry(in context: ModelContext) -> LogEntry? {
        var descriptor = FetchDescriptor<LogEntry>(sortBy: [
            SortDescriptor(\.dateLogged, order: .reverse), SortDescriptor(\.createdAt, order: .reverse)
        ])
        descriptor.fetchLimit = scanLimit
        return (try? context.fetch(descriptor))?.first { !$0.isMealLog }
    }

    /// The amount the user last confirmed, in the mode they confirmed it. A missing amount stays missing.
    static func confirmedAmount(of entry: LogEntry) -> Double? {
        let amount = entry.quantityModeKind == .servings ? entry.servingsConsumed : entry.gramsConsumed
        return amount.flatMap { $0 > 0 ? $0 : nil }
    }
}
