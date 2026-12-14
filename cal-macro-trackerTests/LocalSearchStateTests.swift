import XCTest

@testable import cal_macro_tracker

/// Failure list: build/evidence/2026-12-14-perf-fixes/failure-modes.md (R3).
final class LocalSearchStateTests: XCTestCase {
    private struct Row: Identifiable {
        let id = UUID()
        let name: String
    }

    private let apple = Row(name: "Apple")
    private let applePie = Row(name: "Apple pie")
    private let rice = Row(name: "Rice")

    private func names(_ rows: [Row]?) -> [String]? { rows?.map(\.name) }

    func testRowsOfThePreviousQueryAreNotHandedOutWhileTheNextSearchRuns() {
        var state = LocalSearchState<Row>()
        XCTAssertNil(state.results(forQuery: "apple"), "nothing has arrived yet")
        state.accept([apple, applePie], forQuery: "apple", revision: 0)
        XCTAssertEqual(names(state.results(forQuery: "apple")), ["Apple", "Apple pie"])
        // The field moves on to "rice": the apple rows must read as loading, not as rice results.
        XCTAssertNil(state.results(forQuery: "rice"))
        state.accept([rice], forQuery: "rice", revision: 0)
        XCTAssertEqual(names(state.results(forQuery: "rice")), ["Rice"])
        XCTAssertNil(state.results(forQuery: "apple"))
    }

    func testAnEmptyBatchIsAnAnswerNotLoading() {
        var state = LocalSearchState<Row>()
        state.accept([], forQuery: "zzzz", revision: 0)
        XCTAssertEqual(state.results(forQuery: "zzzz")?.isEmpty, true)
    }

    func testDeletingARowRemovesItAtOnceAndRefusesASearchThatStartedBeforeTheDelete() {
        var state = LocalSearchState<Row>()
        state.accept([apple, applePie], forQuery: "apple", revision: 0)
        let startedBeforeDelete = state.revision
        state.invalidate(removing: apple.id, visibleFor: "apple")
        XCTAssertNotEqual(state.revision, startedBeforeDelete)
        XCTAssertEqual(names(state.results(forQuery: "apple")), ["Apple pie"], "the row goes away without a flash")
        // The search that was already running finishes late with the deleted food in it.
        XCTAssertFalse(state.accept([apple, applePie], forQuery: "apple", revision: startedBeforeDelete))
        XCTAssertEqual(names(state.results(forQuery: "apple")), ["Apple pie"])
        XCTAssertTrue(state.accept([applePie], forQuery: "apple", revision: state.revision))
    }

    func testDeleteWhileTheListIsLoadingDoesNotRevealAStaleBatch() {
        var state = LocalSearchState<Row>()
        state.accept([apple], forQuery: "apple", revision: 0)
        // The field now says "rice", so the apple batch is hidden; a delete must not bring it back.
        state.invalidate(removing: nil, visibleFor: "rice")
        XCTAssertNil(state.results(forQuery: "rice"))
        XCTAssertNil(state.results(forQuery: "apple"))
    }

    func testUndoKeepsTheVisibleRowsAndAcceptsOnlyTheNewSearch() {
        var state = LocalSearchState<Row>()
        state.accept([applePie], forQuery: "apple", revision: 0)
        state.invalidate(visibleFor: "apple")
        XCTAssertEqual(names(state.results(forQuery: "apple")), ["Apple pie"])
        XCTAssertFalse(state.accept([], forQuery: "apple", revision: 0))
        XCTAssertTrue(state.accept([apple, applePie], forQuery: "apple", revision: state.revision))
        XCTAssertEqual(names(state.results(forQuery: "apple")), ["Apple", "Apple pie"])
    }
}
