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
}
