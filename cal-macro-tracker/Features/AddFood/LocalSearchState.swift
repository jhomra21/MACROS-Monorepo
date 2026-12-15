import Foundation

/// The on-device results shown in Add Food, each batch tagged with the query and revision it answers.
///
/// A search runs in the background, so the field can move on before it finishes. Rows are only handed out for the
/// query and revision they were found for; anything else reads as "loading", so rows from the previous query are never
/// shown or tappable, and a batch that started before a delete or an undo is refused.
struct LocalSearchState<Row: Identifiable> where Row.ID == UUID {
    private struct Batch {
        let query: String
        var revision: Int
        var rows: [Row]
    }

    /// Bumped whenever the stored foods change under the list. A search is keyed on it, so a change starts a new one.
    private(set) var revision = 0
    private var batch: Batch?

    /// The rows for `query` (trimmed), or nil while no batch for it and the current revision has arrived.
    func results(forQuery query: String) -> [Row]? {
        guard let batch, batch.query == query, batch.revision == revision else { return nil }
        return batch.rows
    }

    /// Stores a finished search. False, and nothing stored, when it started before the latest revision.
    @discardableResult
    mutating func accept(_ rows: [Row], forQuery query: String, revision searchedRevision: Int) -> Bool {
        guard searchedRevision == revision else { return false }
        batch = Batch(query: query, revision: revision, rows: rows)
        return true
    }

    /// Starts a new revision. Rows on screen for `query` stay (minus `removedID`) so the list does not flash while the
    /// next search runs; any batch still being searched belongs to the old revision and is refused.
    mutating func invalidate(removing removedID: UUID? = nil, visibleFor query: String) {
        let wasVisible = results(forQuery: query) != nil
        revision += 1
        guard wasVisible, var visible = batch else { return }
        if let removedID { visible.rows.removeAll { $0.id == removedID } }
        visible.revision = revision
        batch = visible
    }
}
