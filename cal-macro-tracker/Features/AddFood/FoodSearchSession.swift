import Foundation
import Observation

struct FoodSearchRequest: Hashable {
    let query: String
    let revision: Int
}

@MainActor
@Observable
final class FoodSearchSession {
    /// Each keystroke restarts the wait, so typing a word sends one request after the pause, not one per letter.
    static let typingPause: Duration = .milliseconds(400)

    private(set) var query = ""
    /// The last answer. It stays while the next query is searched, so check `answeredQuery` before acting on a row.
    private(set) var results: [RemoteSearchResult] = []
    /// The query `results` answers, or nil when there is no answer to keep.
    private(set) var answeredQuery: String?
    private(set) var nextCursor: String?
    private(set) var isLoading = false
    private(set) var didFail = false
    private(set) var hasSearched = false
    private(set) var revision = 0

    private var generation = UUID()
    private var pendingQuery: String?
    private var pendingCursor: String?
    private var failedCursor: String?
    private let search: (String, String?) async throws -> FoodSearchPage

    init(
        search: @escaping (String, String?) async throws -> FoodSearchPage = { query, cursor in
            try await FoodSearchClient().searchFoods(query: query, cursor: cursor)
        }
    ) {
        self.search = search
    }

    func submit(query: String) {
        request(query: query, cursor: nil)
    }

    func retry() {
        request(query: query, cursor: failedCursor)
    }

    func loadMore() {
        guard !isLoading, let nextCursor else { return }
        request(query: query, cursor: nextCursor)
    }

    private func request(query: String, cursor: String?) {
        generation = UUID()
        pendingQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        pendingCursor = cursor
        revision += 1
    }

    func load(query rawQuery: String, debounce: Bool = true) async {
        let normalizedQuery = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let immediate = pendingQuery == normalizedQuery
        let cursor = immediate ? pendingCursor : nil
        pendingQuery = nil
        pendingCursor = nil
        // Navigation can restart the view task without changing the search.
        if !immediate, query == normalizedQuery, hasSearched { return }
        let requestID = UUID()
        generation = requestID
        query = normalizedQuery
        failedCursor = cursor
        // Typing keeps the last outcome on screen, a failure too, until the next one; an explicit request starts over.
        if immediate { didFail = false }
        if cursor == nil {
            nextCursor = nil
            hasSearched = false
        }
        guard normalizedQuery.count >= FoodSearchClient.minimumQueryLength else {
            dropAnswer()
            didFail = false
            isLoading = false
            return
        }
        isLoading = true
        defer {
            // A cancelled new query is always searched again, so it keeps its loading state for the search replacing it. A
            // cancelled next page may not be.
            if generation == requestID, cursor != nil || !Task.isCancelled { isLoading = false }
        }
        do {
            if debounce && !immediate {
                try await Task.sleep(for: Self.typingPause)
            }
            try Task.checkCancellation()
            let page = try await search(normalizedQuery, cursor)
            guard !Task.isCancelled, generation == requestID else { return }
            if cursor != nil {
                var seen = Set(results.map(\.id))
                results += page.results.filter { seen.insert($0.id).inserted }
            } else {
                results = page.results
                answeredQuery = normalizedQuery
            }
            nextCursor = page.nextCursor
            hasSearched = true
            didFail = false
        } catch {
            guard !Task.isCancelled, generation == requestID else { return }
            ReviewPromptSession.recordProblem("food search failed")
            if cursor == nil { dropAnswer() }
            didFail = true
        }
    }

    private func dropAnswer() {
        results = []
        answeredQuery = nil
    }
}
