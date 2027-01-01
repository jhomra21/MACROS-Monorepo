import Foundation

/// The on-device results shown in Add Food, each batch tagged with the query and revision it answers.
///
/// A search runs in the background, so the field can move on before it finishes. The last batch stays on screen until the
/// next one arrives, but `results(forQuery:)` only hands rows out for the query and revision they were found for: rows
/// that are on screen without being results must not respond to anything. A batch that started before a delete or an undo
/// is refused.
struct LocalSearchState<Row: Identifiable> where Row.ID == UUID {
    /// A row in the place it had when its batch arrived. The list identifies rows by that place, so the next batch updates the
    /// same cells instead of building a second set beside them, and a delete still removes its own cell.
    struct PlacedRow: Identifiable {
        struct ID: Hashable {
            let place: Int
        }

        let id: ID
        let row: Row
    }

    private struct Batch {
        let query: String
        var revision: Int
        var rows: [PlacedRow]
    }

    /// Bumped whenever the stored foods change under the list. A search is keyed on it, so a change starts a new one.
    private(set) var revision = 0
    private var batch: Batch?

    /// The last batch to arrive, whatever is typed now, or nil while nothing has arrived yet.
    var onScreen: (query: String, rows: [PlacedRow])? { batch.map { ($0.query, $0.rows) } }

    /// The rows for `query` (trimmed), or nil while no batch for it and the current revision has arrived.
    func results(forQuery query: String) -> [Row]? {
        answers(query) ? batch?.rows.map(\.row) : nil
    }

    /// Whether the rows on screen are the results for `query` (trimmed) at the current revision.
    func answers(_ query: String) -> Bool {
        batch?.query == query && batch?.revision == revision
    }

    /// Stores a finished search. False, and nothing stored, when it started before the latest revision.
    @discardableResult
    mutating func accept(_ rows: [Row], forQuery query: String, revision searchedRevision: Int) -> Bool {
        guard searchedRevision == revision else { return false }
        let placed = rows.enumerated().map { PlacedRow(id: .init(place: $0.offset), row: $0.element) }
        batch = Batch(query: query, revision: revision, rows: placed)
        return true
    }

    /// Starts a new revision. Rows on screen stay (minus `removedID`) so the list does not flash while the next search
    /// runs, and still count as results if they answered `query`; any batch still being searched belongs to the old
    /// revision and is refused.
    mutating func invalidate(removing removedID: UUID? = nil, visibleFor query: String) {
        let wasAnswer = answers(query)
        revision += 1
        if let removedID { batch?.rows.removeAll { $0.row.id == removedID } }
        if wasAnswer { batch?.revision = revision }
    }
}
