import Foundation

nonisolated enum AppleLookupResult: Equatable, Sendable {
    case payload(Data), retryLater, invalid
}

/// Asks Apple's AdServices endpoint what an attribution token means. The phone calls Apple directly, so our server never
/// sees the token.
struct AdAttributionClient {
    static let endpoint = URL(string: "https://api-adservices.apple.com/api/v1/")!
    static let attempts = 3
    static let retryDelay = Duration.seconds(5)

    let transport: (URLRequest) async throws -> (Data, Int)
    let sleep: (Duration) async -> Void

    static let live = AdAttributionClient(
        transport: { request in
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw HTTPJSONClientError.invalidResponse }
            return (data, http.statusCode)
        },
        sleep: { try? await Task.sleep(for: $0) })

    static func makeRequest(token: String) -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("text/plain", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(token.utf8)
        return request
    }

    /// 200 is a payload, 400 is an invalid token, and 404 is retried: Apple says attribution data can take a short while
    /// to be available, and asks apps to wait 5 seconds between up to 3 attempts. The wait is a plain sleep inside the
    /// caller's task, so it ends when that task is cancelled and never reschedules itself. Anything else, including being
    /// offline, is "try again on a later launch".
    func lookup(token: String) async -> AppleLookupResult {
        let request = Self.makeRequest(token: token)
        for attempt in 1...Self.attempts {
            guard let (data, status) = try? await transport(request) else { return .retryLater }
            switch status {
            case 200: return .payload(data)
            case 400: return .invalid
            case 404:
                guard attempt < Self.attempts, !Task.isCancelled else { return .retryLater }
                await sleep(Self.retryDelay)
            default: return .retryLater
            }
        }
        return .retryLater
    }
}
