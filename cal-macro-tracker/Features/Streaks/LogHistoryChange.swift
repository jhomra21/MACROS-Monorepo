import Foundation
import SwiftData

/// What a `ModelContext.didSave` notification says about log entries.
///
/// The notification is posted on the thread that saved, which is not the main thread when a background model actor
/// saves (backup import), so nothing here touches view state directly.
nonisolated enum LogHistoryChange {
    private static let entityName = String(describing: LogEntry.self)

    /// True when the save inserted or deleted a log entry, or says nothing about what it changed. Updates are
    /// ignored: `dateLogged` and `createdAt` are never reassigned after a row is created.
    static func touchesLogEntries(_ notification: Notification) -> Bool {
        guard let info = notification.userInfo else { return true }
        let keys: [ModelContext.NotificationKey] = [.insertedIdentifiers, .deletedIdentifiers]
        return keys.contains { key in
            (info[key.rawValue] as? [PersistentIdentifier])?.contains { $0.entityName == entityName } ?? false
        }
    }

    /// The log entries a save inserted and deleted. `nil` when it touched none. `isUnknown` is set when the
    /// notification does not say what changed, so a caller must not trust an incremental update.
    struct Identifiers: Sendable {
        var inserted: Set<PersistentIdentifier> = []
        var deleted: Set<PersistentIdentifier> = []
        var isUnknown = false
    }

    static func identifiers(in notification: Notification) -> Identifiers? {
        guard let info = notification.userInfo else { return Identifiers(isUnknown: true) }
        func logEntries(_ key: ModelContext.NotificationKey) -> Set<PersistentIdentifier> {
            Set((info[key.rawValue] as? [PersistentIdentifier] ?? []).filter { $0.entityName == entityName })
        }
        let found = Identifiers(inserted: logEntries(.insertedIdentifiers), deleted: logEntries(.deletedIdentifiers))
        return found.inserted.isEmpty && found.deleted.isEmpty ? nil : found
    }

    /// Runs `work` on the main actor, at once when already on the main thread so a save from the main context
    /// still updates in the same turn.
    static func onMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated { work() }
        } else {
            DispatchQueue.main.async { MainActor.assumeIsolated { work() } }
        }
    }
}
