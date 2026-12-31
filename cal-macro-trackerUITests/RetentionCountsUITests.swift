import Network
import XCTest

/// Failure mode 20 in ActiveDayTests.md. The app runs against a loopback mock of the worker, never production: the DEBUG
/// fixture points `PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE` at it. The request log keeps body fields only, written to
/// `MACROS_EVIDENCE_DIR` when set.
final class RetentionCountsUITests: XCTestCase {
    private var mock: LoopbackWorker!

    override func setUp() {
        continueAfterFailure = false
        mock = LoopbackWorker()
    }

    override func tearDown() {
        mock.stop()
        mock.writeLog(named: name)
    }

    override var executionTimeAllowance: TimeInterval {
        get { 300 }
        set { super.executionTimeAllowance = newValue }
    }

    /// 1. Offline on day 1 stays pending. When the network returns, one POST; nothing after, even after more logs and a relaunch.
    func testOfflineLogOnDayOneIsSentOnceAfterTheNetworkReturns() throws {
        try mock.start(status: 200)
        let port = mock.port
        mock.stop()
        var app = launch(mode: "installed", daysAgo: 1, port: port)
        logChickenBowl(in: app)
        sleep(4)
        XCTAssertTrue(mock.requests.isEmpty, "nothing can arrive while the worker is unreachable")
        app.terminate()

        try mock.start(status: 200, port: port)
        app = launch(mode: "installed", daysAgo: 1, port: port, keepsState: true)
        XCTAssertTrue(waitUntil { mock.requests.count == 1 }, "the pending day is sent after the network returns")
        XCTAssertEqual(mock.requests.first?.fields, expectedFields(day: 1, daysAgo: 1))
        logChickenBowl(in: app)
        sleep(4)
        app.terminate()
        app = launch(mode: "installed", daysAgo: 1, port: port, keepsState: true)
        sleep(4)
        XCTAssertEqual(mock.requests.count, 1, "no second request after success")
        app.terminate()
    }

    /// 2. Day 7 and day 30 each send once, with two logs on the day.
    func testDaySevenSendsOnce() throws {
        try assertOneRequest(installedDaysAgo: 7, day: 7)
    }

    func testDayThirtySendsOnce() throws {
        try assertOneRequest(installedDaysAgo: 30, day: 30)
    }

    /// Days that are not 0, 1, 7 or 30 send nothing.
    func testDayTwoSendsNothing() throws {
        try mock.start(status: 200)
        let app = launch(mode: "installed", daysAgo: 2, port: mock.port)
        logChickenBowl(in: app)
        sleep(4)
        XCTAssertTrue(mock.requests.isEmpty)
        app.terminate()
    }

    private func assertOneRequest(installedDaysAgo: Int, day: Int) throws {
        try mock.start(status: 200)
        let app = launch(mode: "installed", daysAgo: installedDaysAgo, port: mock.port)
        logChickenBowl(in: app)
        XCTAssertTrue(waitUntil { mock.requests.count == 1 })
        logChickenBowl(in: app)
        sleep(4)
        XCTAssertEqual(mock.requests.count, 1)
        XCTAssertEqual(mock.requests.first?.fields, expectedFields(day: day, daysAgo: installedDaysAgo))
        app.terminate()
    }

    /// 3. An upgraded 1.4.x user (onboarding done at the first 1.5 launch) sends nothing, on any launch or log.
    func testUpgradedUserSendsNothing() throws {
        try mock.start(status: 200)
        var app = launch(mode: "upgraded", daysAgo: 0, port: mock.port)
        logChickenBowl(in: app)
        sleep(4)
        app.terminate()
        app = launch(mode: "upgraded", daysAgo: 0, port: mock.port, keepsState: true)
        logChickenBowl(in: app)
        sleep(4)
        XCTAssertTrue(mock.requests.isEmpty)
        app.terminate()
    }

    /// 5. A 400 (the worker rejects an impossible day) is final: one request, no retry on a later launch.
    func testARejectedDayIsNeverRetried() throws {
        try mock.start(status: 400)
        var app = launch(mode: "installed", daysAgo: 0, port: mock.port)
        logChickenBowl(in: app)
        XCTAssertTrue(waitUntil { mock.requests.count == 1 })
        app.terminate()
        app = launch(mode: "installed", daysAgo: 0, port: mock.port, keepsState: true)
        logChickenBowl(in: app)
        sleep(4)
        XCTAssertEqual(mock.requests.count, 1)
        app.terminate()
    }

    private func expectedFields(day: Int, daysAgo: Int) -> [String: String] {
        let installed = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let sinceMonday = (utc.component(.weekday, from: installed) + 5) % 7
        let monday = utc.date(byAdding: .day, value: -sinceMonday, to: utc.startOfDay(for: installed)) ?? installed
        let parts = utc.dateComponents([.year, .month, .day], from: monday)
        let week = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
        return ["v": "1", "event": "active_day", "day": String(day), "cohortWeek": week]
    }

    private func waitUntil(timeout: TimeInterval = 20, _ condition: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }

    private func logChickenBowl(in app: XCUIApplication) {
        app.buttons["Add Food"].tap()
        let search = app.searchFields["Search foods and meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Chicken and rice")
        let row = app.buttons["food-row-Chicken and rice bowl"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        app.buttons["Log Food"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
    }

    private func launch(mode: String, daysAgo: Int, port: UInt16, keepsState: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launchEnvironment["MACROS_FIXTURE_EMPTY_TODAY"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_RETENTION"] = mode
        app.launchEnvironment["MACROS_FIXTURE_RETENTION_DAYS_AGO"] = String(daysAgo)
        if keepsState { app.launchEnvironment["MACROS_FIXTURE_KEEP_RETENTION"] = "1" }
        app.launchEnvironment["PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE"] = "http://127.0.0.1:\(port)"
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = fixtures.appending(path: "search.json").path
        app.launchArguments += ["-reviewPromptedAppVersion", "9.9", "-reviewLastRequestedAt", "0", "-streakCelebratedBadgeDays", "999"]
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Today did not load")
        return app
    }
}

/// A one-route stand-in for the worker on 127.0.0.1. It answers every POST with `status` and keeps the body fields only.
private final class LoopbackWorker: @unchecked Sendable {
    struct Request { let path: String; let fields: [String: String] }

    private let queue = DispatchQueue(label: "loopback-worker")
    private var listener: NWListener?
    private var recorded: [Request] = []
    private var status = 200
    private(set) var port: UInt16 = 0

    var requests: [Request] { queue.sync { recorded } }

    func start(status: Int, port: UInt16? = nil) throws {
        queue.sync { self.status = status }
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        parameters.requiredLocalEndpoint = NWEndpoint.hostPort(
            host: "127.0.0.1", port: port.flatMap(NWEndpoint.Port.init(rawValue:)) ?? .any)
        let listener = try NWListener(using: parameters)
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { if case .ready = $0 { ready.signal() } }
        listener.newConnectionHandler = { [weak self] connection in self?.serve(connection) }
        listener.start(queue: queue)
        guard ready.wait(timeout: .now() + 20) == .success, let bound = listener.port?.rawValue else {
            throw URLError(.cannotConnectToHost)
        }
        self.listener = listener
        self.port = bound
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    func writeLog(named name: String) {
        guard
            let directory = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"]
                ?? ProcessInfo.processInfo.environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"]
        else { return }
        let lines = requests.map { request -> String in
            let body = (try? JSONSerialization.data(withJSONObject: request.fields, options: [.sortedKeys])) ?? Data()
            return "POST \(request.path) \(String(decoding: body, as: UTF8.self))"
        }
        let url = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let safe = name.filter { $0.isLetter || $0.isNumber }
        try? (lines.joined(separator: "\n") + "\n").write(
            to: url.appending(path: "requests-\(safe).log"), atomically: true, encoding: .utf8)
    }

    private func serve(_ connection: NWConnection) {
        connection.start(queue: queue)
        read(connection, buffer: Data())
    }

    private func read(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            var buffer = buffer
            if let data { buffer.append(data) }
            if let request = Self.parse(buffer) {
                recorded.append(request)
                let head = "HTTP/1.1 \(status) OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                connection.send(content: Data(head.utf8), completion: .contentProcessed { _ in connection.cancel() })
            } else if isComplete || error != nil {
                connection.cancel()
            } else {
                read(connection, buffer: buffer)
            }
        }
    }

    private static func parse(_ data: Data) -> Request? {
        guard let split = data.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let head = String(decoding: data[..<split.lowerBound], as: UTF8.self)
        let length =
            head.split(separator: "\r\n")
            .first { $0.lowercased().hasPrefix("content-length:") }
            .flatMap { Int($0.split(separator: ":")[1].trimmingCharacters(in: .whitespaces)) } ?? 0
        let body = data[split.upperBound...]
        guard body.count >= length else { return nil }
        let path = head.split(separator: " ").dropFirst().first.map(String.init) ?? ""
        let object = (try? JSONSerialization.jsonObject(with: body.prefix(length))) as? [String: Any] ?? [:]
        return Request(path: path, fields: object.mapValues { "\($0)" })
    }
}
