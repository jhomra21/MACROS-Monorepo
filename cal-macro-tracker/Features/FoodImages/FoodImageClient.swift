import Foundation

/// Fetches food photo bytes through the Worker image route, so the user's address never reaches the photo host.
nonisolated struct FoodImageClient: Sendable {
    enum Size: String, CaseIterable, Sendable {
        case thumb
        case detail
    }

    var fetch: @Sendable (FoodImageKey, Size) async throws -> Data

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()

    static let live = FoodImageClient { key, size in
        guard let baseURL = await MainActor.run(body: { RemoteFoodSearchConfiguration.packagedFoodSearchBaseURL }) else {
            throw URLError(.badURL)
        }

        var url = baseURL
        for component in ["v2", "foods", "images", size.rawValue] + key.rawValue.split(separator: "/").map(String.init) {
            url.appendPathComponent(component)
        }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue(await MainActor.run { HTTPJSONClient.userAgent }, forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
