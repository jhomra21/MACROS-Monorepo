import Foundation

struct FoodSearchPage: Decodable {
    let query: String
    let results: [RemoteSearchResult]
    let nextCursor: String?
}

private struct FoodSearchErrorResponse: Decodable {}

enum FoodSearchClientError: LocalizedError {
    case unavailable

    var errorDescription: String? { "Try again" }
}

struct FoodSearchClient {
    static let minimumQueryLength = 3

    private let jsonClient: HTTPJSONClient

    init(session: URLSession = .shared) {
        jsonClient = HTTPJSONClient(session: session)
    }

    func searchFoods(query: String, cursor: String? = nil) async throws -> FoodSearchPage {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalizedQuery.count >= Self.minimumQueryLength else {
            throw FoodSearchClientError.unavailable
        }
        #if DEBUG
        if let fixture = UITestFixture.current?.foodImages, let data = try? Data(contentsOf: fixture.searchPageURL) {
            await UITestFixture.current?.holdSearch()
            let page = try JSONDecoder().decode(FoodSearchPage.self, from: data)
            // The Worker returns nothing when a word matches no product name; `MACROS_FIXTURE_FOOD_SEARCH_EXACT` reproduces that.
            guard fixture.searchesExactQueryOnly == false || page.query.caseInsensitiveCompare(normalizedQuery) == .orderedSame else {
                return FoodSearchPage(query: normalizedQuery, results: [], nextCursor: nil)
            }
            return page
        }
        #endif
        let request = try jsonClient.makeProxyRequest(
            pathComponents: ["v2", "foods", "search"],
            queryItems: [
                URLQueryItem(name: "q", value: normalizedQuery),
                cursor.map { URLQueryItem(name: "cursor", value: $0) }
            ],
            unavailableConfigurationError: FoodSearchClientError.unavailable
        )
        return try await jsonClient.proxyResponse(
            for: request,
            responseType: FoodSearchPage.self,
            errorResponseType: FoodSearchErrorResponse.self,
            invalidResponseError: FoodSearchClientError.unavailable
        ) { _, _, _ in
            FoodSearchClientError.unavailable
        }
    }
}
