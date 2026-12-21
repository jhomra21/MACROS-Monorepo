import Foundation

/// Posts one anonymous event (a purchase milestone or an active-day count) to the food worker. There is no install header, so nothing links two events together.
enum AttributionEventClient {
    private static let jsonClient = HTTPJSONClient()

    static func makeRequest(for event: some Encodable) throws -> URLRequest {
        var request = try jsonClient.makeProxyRequest(
            pathComponents: ["v1", "attribution", "events"],
            timeoutInterval: 10,
            unavailableConfigurationError: HTTPJSONClientError.invalidResponse
        )
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(event)
        return request
    }

    /// A 400 will never be accepted, so it is final. Offline, a missing route (404, before the worker is deployed), 429
    /// and 5xx are tried again on a later launch.
    static func result(forStatus status: Int) -> SendResult {
        switch status {
        case 200...299: .accepted
        case 400: .rejected
        default: .retryLater
        }
    }

    static func send(_ event: some Encodable & Sendable) async -> SendResult {
        guard let request = try? makeRequest(for: event),
            let (_, response) = try? await jsonClient.data(for: request)
        else { return .retryLater }
        return result(forStatus: response.statusCode)
    }
}
