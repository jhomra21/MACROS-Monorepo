import XCTest

@testable import cal_macro_tracker

/// Failure lists: build/evidence/2026-12-14-perf-fixes/failure-modes.md (R3) and
/// build/evidence/2026-12-31-add-food-bugs/failure-modes.md (L).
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
        XCTAssertNil(state.onScreen, "nothing to keep on screen yet")
        state.accept([apple, applePie], forQuery: "apple", revision: 0)
        XCTAssertEqual(names(state.results(forQuery: "apple")), ["Apple", "Apple pie"])
        // The field moves on to "rice": the apple rows may stay on screen, but never as rice results.
        XCTAssertNil(state.results(forQuery: "rice"))
        XCTAssertEqual(state.onScreen?.query, "apple")
        XCTAssertEqual(names(state.onScreen?.rows.map(\.row)), ["Apple", "Apple pie"])
        state.accept([rice], forQuery: "rice", revision: 0)
        XCTAssertEqual(names(state.results(forQuery: "rice")), ["Rice"])
        XCTAssertNil(state.results(forQuery: "apple"))
    }

    func testAnEmptyBatchIsAnAnswerNotLoading() {
        var state = LocalSearchState<Row>()
        state.accept([], forQuery: "zzzz", revision: 0)
        XCTAssertEqual(state.results(forQuery: "zzzz")?.isEmpty, true)
        XCTAssertEqual(state.onScreen?.rows.isEmpty, true, "the empty message stays while the next search runs")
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
        // The field now says "rice", so the apple batch is not an answer; a delete must not make it one again.
        state.invalidate(removing: nil, visibleFor: "rice")
        XCTAssertNil(state.results(forQuery: "rice"))
        XCTAssertNil(state.results(forQuery: "apple"))
    }

    func testADeletedFoodStaysAwayFromRowsKeptForAnOlderQuery() {
        var state = LocalSearchState<Row>()
        state.accept([apple, applePie], forQuery: "apple", revision: 0)
        state.invalidate(removing: apple.id, visibleFor: "apple")
        XCTAssertNil(state.results(forQuery: "rice"))
        XCTAssertEqual(names(state.onScreen?.rows.map(\.row)), ["Apple pie"], "deleted, then the query changed")

        state = LocalSearchState<Row>()
        state.accept([apple, applePie], forQuery: "apple", revision: 0)
        state.invalidate(removing: apple.id, visibleFor: "rice")
        XCTAssertEqual(names(state.onScreen?.rows.map(\.row)), ["Apple pie"], "the query changed, then deleted")
        XCTAssertFalse(state.accept([apple], forQuery: "rice", revision: 0))
        XCTAssertEqual(names(state.onScreen?.rows.map(\.row)), ["Apple pie"])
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

    func testANewAnswerReusesTheSlotsAndADeleteOnlyTakesItsOwn() throws {
        var state = LocalSearchState<Row>()
        state.accept([apple, applePie, rice], forQuery: "a", revision: 0)
        let slots = try XCTUnwrap(state.onScreen).rows.map(\.id)
        state.invalidate(removing: applePie.id, visibleFor: "a")
        XCTAssertEqual(state.onScreen?.rows.map(\.id), [slots[0], slots[2]], "the other rows keep their cells")
        state.accept([rice, apple], forQuery: "b", revision: state.revision)
        XCTAssertEqual(state.onScreen?.rows.map(\.id), [slots[0], slots[1]], "a new answer fills the same cells from the top")
        XCTAssertTrue(state.answers("b"))
        XCTAssertFalse(state.answers("a"))
    }
}
