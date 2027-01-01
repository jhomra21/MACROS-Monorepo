import XCTest
@testable import cal_macro_tracker

final class FoodSearchSessionTypingTests: XCTestCase {
    @MainActor
    func testTypingAWordSendsOneRequestAfterThePause() async throws {
        var queries: [String] = []
        let session = FoodSearchSession { query, _ in
            queries.append(query)
            return FoodSearchPage(query: query, results: [], nextCursor: nil)
        }
        var running: Task<Void, Never>?
        // The search view restarts its task on every keystroke; a pause shorter than the wait cancels the earlier one.
        for query in ["chi", "chic", "chick", "chicke", "chicken"] {
            running?.cancel()
            running = Task { await session.load(query: query) }
            try await Task.sleep(for: .milliseconds(120))
        }
        await running?.value
        XCTAssertEqual(queries, ["chicken"])
        XCTAssertTrue(session.hasSearched)
    }

    @MainActor
    func testRequestWaitsForTheTypingPause() async {
        XCTAssertEqual(FoodSearchSession.typingPause, .milliseconds(400))
        var sentAt: ContinuousClock.Instant?
        let session = FoodSearchSession { query, _ in
            sentAt = .now
            return FoodSearchPage(query: query, results: [], nextCursor: nil)
        }
        let start = ContinuousClock.now
        await session.load(query: "chicken")
        let waited = start.duration(to: sentAt ?? start)
        XCTAssertGreaterThanOrEqual(waited, .milliseconds(380))
        XCTAssertLessThan(waited, .milliseconds(900))
    }

    @MainActor
    func testSubmitSkipsThePause() async {
        let session = FoodSearchSession { query, _ in
            FoodSearchPage(query: query, results: [], nextCursor: nil)
        }
        session.submit(query: "chicken")
        let start = ContinuousClock.now
        await session.load(query: "chicken")
        XCTAssertLessThan(start.duration(to: .now), .milliseconds(300))
    }

    // Failure list: build/evidence/2026-12-31-add-food-bugs/failure-modes.md (O).

    @MainActor
    func testOldRowsStayUntilTheNewAnswerAndOnlyAnswerTheirOwnQuery() async throws {
        let rice = try result("rice")
        let ricotta = try result("ricotta")
        var release: CheckedContinuation<FoodSearchPage, Never>?
        let session = FoodSearchSession { query, _ in
            if query == "rico" { return await withCheckedContinuation { release = $0 } }
            return FoodSearchPage(query: query, results: [rice], nextCursor: "next")
        }
        await session.load(query: "ric", debounce: false)
        XCTAssertEqual(session.answeredQuery, "ric")

        let running = Task { await session.load(query: "rico", debounce: false) }
        while release == nil { await Task.yield() }
        XCTAssertEqual(session.results.map(\.id), ["rice"])
        XCTAssertEqual(session.answeredQuery, "ric")
        XCTAssertTrue(session.isLoading)
        XCTAssertNil(session.nextCursor, "old rows must not offer the old query's next page")

        release?.resume(returning: FoodSearchPage(query: "rico", results: [ricotta], nextCursor: nil))
        await running.value
        XCTAssertEqual(session.results.map(\.id), ["ricotta"])
        XCTAssertEqual(session.answeredQuery, "rico")
        XCTAssertFalse(session.isLoading)
    }

    @MainActor
    func testOldRowsAreDroppedByAFailureAndByAShortQuery() async throws {
        let rice = try result("rice")
        let session = FoodSearchSession { query, _ in
            if query == "rico" { throw URLError(.notConnectedToInternet) }
            return FoodSearchPage(query: query, results: [rice], nextCursor: nil)
        }
        await session.load(query: "ric", debounce: false)
        await session.load(query: "rico", debounce: false)
        XCTAssertTrue(session.didFail)
        XCTAssertTrue(session.results.isEmpty)
        XCTAssertNil(session.answeredQuery)

        await session.load(query: "ric", debounce: false)
        XCTAssertFalse(session.didFail)
        XCTAssertEqual(session.results.map(\.id), ["rice"])
        await session.load(query: "ri", debounce: false)
        XCTAssertTrue(session.results.isEmpty)
        XCTAssertNil(session.answeredQuery)
        XCTAssertFalse(session.isLoading)
    }

    @MainActor
    func testAFailedNextPageKeepsTheRowsAndRetriesThatPage() async throws {
        let rice = try result("rice")
        let brownRice = try result("brown-rice")
        var cursors: [String?] = []
        let session = FoodSearchSession { query, cursor in
            cursors.append(cursor)
            if cursors.count == 2 { throw URLError(.notConnectedToInternet) }
            return FoodSearchPage(query: query, results: [cursor == nil ? rice : brownRice], nextCursor: cursor == nil ? "next" : nil)
        }
        await session.load(query: "rice", debounce: false)
        session.loadMore()
        await session.load(query: "rice")
        XCTAssertTrue(session.didFail)
        XCTAssertEqual(session.results.map(\.id), ["rice"])
        XCTAssertEqual(session.answeredQuery, "rice")
        session.retry()
        await session.load(query: "rice")
        XCTAssertEqual(session.results.map(\.id), ["rice", "brown-rice"])
        XCTAssertEqual(cursors, [nil, "next", "next"])
    }

    @MainActor
    func testACancelledSearchIsSearchedAgainAndACancelledNextPageStopsLoading() async throws {
        let rice = try result("rice")
        var calls = 0
        let session = FoodSearchSession { query, cursor in
            calls += 1
            if cursor != nil { try await Task.sleep(for: .seconds(60)) }
            return FoodSearchPage(query: query, results: [rice], nextCursor: "next")
        }
        await session.load(query: "ric", debounce: false)
        let typed = Task { await session.load(query: "rice") }
        while session.query != "rice" { await Task.yield() }
        typed.cancel()
        await typed.value
        XCTAssertTrue(session.isLoading, "the search that replaces it must not see the loading state drop")

        await session.load(query: "rice", debounce: false)
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(session.answeredQuery, "rice")
        XCTAssertFalse(session.isLoading)

        session.loadMore()
        let nextPage = Task { await session.load(query: "rice") }
        while calls < 3 { await Task.yield() }
        nextPage.cancel()
        await nextPage.value
        await session.load(query: "rice")
        XCTAssertFalse(session.isLoading)
        XCTAssertEqual(session.results.map(\.id), ["rice"])
    }

    private func result(_ id: String) throws -> RemoteSearchResult {
        try JSONDecoder().decode(
            RemoteSearchResult.self,
            from: Data(
                """
                {"id":"\(id)","source":"usda","externalProductID":"\(id)","name":"\(id)","servingDescription":"100 g",
                "nutrition":{"calories":100,"protein":2,"fat":1,"carbs":20},"requiredReviewNutrients":[]}
                """.utf8)
        )
    }
}
