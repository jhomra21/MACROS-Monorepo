import XCTest

/// Release-readiness performance baseline. Measurement harness only: no pass/fail thresholds, because simulator timings on a
/// shared Mac are too noisy to gate on. Every test runs on the in-memory DEBUG fixture (Pro, 89 days of demo history) with a
/// scripted offline search route. Run one test at a time on a locked simulator and read the numbers from the xcresult.
final class AppPerformanceUITests: XCTestCase {
    private let chicken = "Chicken and rice bowl"

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 420 }
        set { super.executionTimeAllowance = newValue }
    }

    private var fiveIterations: XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        return options
    }

    private var manualIterations: XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        options.invocationOptions = [.manuallyStart, .manuallyStop]
        return options
    }

    // MARK: 1 and 2. Launch

    func testColdLaunchFirstFrame() {
        let app = configuredApp()
        measure(metrics: [XCTApplicationLaunchMetric()], options: fiveIterations) { app.launch() }
    }

    func testColdLaunchWaitUntilResponsive() {
        let app = configuredApp()
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)], options: fiveIterations) { app.launch() }
    }

    func testLaunchToTodayPopulated() {
        let app = configuredApp()
        measure(metrics: [XCTClockMetric()], options: fiveIterations) {
            app.launch()
            XCTAssertTrue(app.buttons["ring-center-toggle"].waitForExistence(timeout: 30), "Rings missing")
            let firstEntry = app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS 'Food, Chicken and rice bowl'")
            ).firstMatch
            XCTAssertTrue(firstEntry.waitForExistence(timeout: 30), "Food list missing")
        }
    }

    // MARK: Large history (3 years, 6 entries a day, about 6,500 rows)

    func testLaunchToTodayPopulatedLargeHistory() {
        let app = configuredApp(historyDays: Self.largeHistoryDays)
        measure(metrics: [XCTClockMetric()], options: fiveIterations) {
            app.launch()
            XCTAssertTrue(app.buttons["ring-center-toggle"].waitForExistence(timeout: 90), "Rings missing")
            XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 90), "Home missing")
        }
    }

    func testTodayScrollFullDayLargeHistory() {
        let app = launchWithFullDay(historyDays: Self.largeHistoryDays)
        let list = scrollTarget(app)
        measure(
            metrics: [
                XCTOSSignpostMetric.scrollDecelerationMetric, XCTOSSignpostMetric.scrollDraggingMetric,
                XCTHitchMetric(application: app)
            ], options: fiveIterations
        ) {
            list.swipeUp(velocity: .fast)
            list.swipeUp(velocity: .fast)
            list.swipeDown(velocity: .fast)
            list.swipeDown(velocity: .fast)
        }
    }

    func testLogFoodFromSearchLargeHistory() {
        let app = launchWithFullDay(historyDays: Self.largeHistoryDays)
        logFoodFromSearchMeasurement(app)
    }

    func testSearchSavedFoodLastKeystrokeLargeHistory() {
        searchSavedFoodMeasurement(historyDays: Self.largeHistoryDays)
    }

    // MARK: 3. Today scroll

    func testTodayScrollFullDay() {
        let app = launchWithFullDay()
        let list = scrollTarget(app)
        measure(
            metrics: [
                XCTOSSignpostMetric.scrollDecelerationMetric, XCTOSSignpostMetric.scrollDraggingMetric,
                XCTHitchMetric(application: app)
            ], options: fiveIterations
        ) {
            list.swipeUp(velocity: .fast)
            list.swipeUp(velocity: .fast)
            list.swipeDown(velocity: .fast)
            list.swipeDown(velocity: .fast)
        }
    }

    func testTodayScrollExpandedRing() {
        let app = launchWithFullDay()
        app.buttons["ring-center-toggle"].tap()
        let list = scrollTarget(app)
        measure(
            metrics: [
                XCTOSSignpostMetric.scrollDecelerationMetric, XCTOSSignpostMetric.scrollDraggingMetric,
                XCTHitchMetric(application: app)
            ], options: fiveIterations
        ) {
            list.swipeUp(velocity: .fast)
            list.swipeUp(velocity: .fast)
            list.swipeDown(velocity: .fast)
            list.swipeDown(velocity: .fast)
        }
    }

    // MARK: 4. Day switching

    func testDaySwitching() {
        let app = launchWithFullDay()
        let ring = app.buttons["ring-center-toggle"]
        XCTAssertTrue(ring.exists)
        let back = app.buttons["Return to today"]
        measure(metrics: [XCTClockMetric(), XCTHitchMetric(application: app)], options: fiveIterations) {
            for _ in 0..<10 {
                swipeDay(app, toward: .previous)
                XCTAssertTrue(back.waitForExistence(timeout: 5), "Did not move to the previous day")
                swipeDay(app, toward: .next)
                XCTAssertTrue(back.waitForNonExistence(timeout: 5), "Did not return to today")
            }
        }
    }

    // MARK: 5. Add Food

    func testAddFoodOpenToFirstRow() {
        let app = launchWithFullDay()
        measure(metrics: [XCTClockMetric()], options: manualIterations) {
            startMeasuring()
            app.buttons["Add Food"].tap()
            XCTAssertTrue(app.buttons["food-row-\(chicken)"].waitForExistence(timeout: 20), "First row missing")
            stopMeasuring()
            app.buttons["Cancel"].tap()
            XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        }
    }

    func testAddFoodScroll() {
        let app = launchWithFullDay()
        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.buttons["food-row-\(chicken)"].waitForExistence(timeout: 20), "First row missing")
        measure(
            metrics: [
                XCTOSSignpostMetric.scrollDecelerationMetric, XCTOSSignpostMetric.scrollDraggingMetric,
                XCTHitchMetric(application: app)
            ], options: fiveIterations
        ) {
            app.swipeUp(velocity: .fast)
            app.swipeUp(velocity: .fast)
            app.swipeDown(velocity: .fast)
            app.swipeDown(velocity: .fast)
        }
    }

    /// Memory and CPU of typing and clearing the same words again and again; the peak must not grow from one iteration to the next.
    func testRepeatedSearchMemory() {
        let app = configuredApp()
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        app.buttons["Add Food"].tap()
        let field = app.searchFields["Search foods and meals"]
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        measure(metrics: [XCTMemoryMetric(application: app), XCTCPUMetric(application: app)], options: fiveIterations) {
            for word in ["meal", "chicken", "rice", "salad"] {
                for letter in word { field.typeText(String(letter)) }
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: word.count))
            }
        }
    }

    /// Time from the last keystroke until a row that did not match the query has left the list. The 400 ms typing pause is part of it.
    func testSearchSavedFoodLastKeystroke() {
        searchSavedFoodMeasurement(historyDays: nil)
    }

    private func searchSavedFoodMeasurement(historyDays: Int?) {
        // A fresh launch per iteration: the sheet's search state does not reset cleanly between repeated opens.
        let app = configuredApp(historyDays: historyDays)
        measure(metrics: [XCTClockMetric()], options: manualIterations) {
            app.launch()
            XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
            app.buttons["Add Food"].tap()
            let decoy = app.buttons["food-row-Almonds"]
            XCTAssertTrue(decoy.waitForExistence(timeout: 20))
            let field = app.searchFields["Search foods and meals"]
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            field.tap()
            let query = Array("chicken ri")
            for character in query.dropLast() { field.typeText(String(character)) }
            startMeasuring()
            field.typeText(String(query.last!))
            XCTAssertTrue(decoy.waitForNonExistence(timeout: 10), "Results never narrowed")
            XCTAssertTrue(app.buttons["food-row-\(chicken)"].exists)
            stopMeasuring()
            app.terminate()
        }
    }

    /// Offline stand-in for a packaged or USDA-only query: the scripted route answers only the exact query `spinach fe`.
    func testSearchPackagedLastKeystroke() throws {
        let app = launchWithFullDay(searchRoute: try packagedRoute(query: "spinach fe"))
        measure(metrics: [XCTClockMetric()], options: manualIterations) {
            app.buttons["Add Food"].tap()
            let field = app.searchFields["Search foods and meals"]
            XCTAssertTrue(field.waitForExistence(timeout: 20))
            field.tap()
            let query = Array("spinach fe")
            for character in query.dropLast() { field.typeText(String(character)) }
            startMeasuring()
            field.typeText(String(query.last!))
            let row = app.buttons["food-row-Greek Wrap"]
            XCTAssertTrue(row.waitForExistence(timeout: 20), "Scripted results never appeared")
            stopMeasuring()
            closeSearchSheet(app)
        }
    }

    /// Not a timing test: records the visible on-device row order for several queries, so the order can be diffed between builds.
    /// Writes to the file named by `ORDER_OUT` (pass it as `TEST_RUNNER_ORDER_OUT`).
    func testLocalSearchRowOrder() throws {
        guard let out = ProcessInfo.processInfo.environment["ORDER_OUT"] else {
            throw XCTSkip("Set TEST_RUNNER_ORDER_OUT to record the row order")
        }
        let app = configuredApp()
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        app.buttons["Add Food"].tap()
        let field = app.searchFields["Search foods and meals"]
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        var lines: [String] = []
        func rows() -> String {
            let predicate = NSPredicate(format: "identifier BEGINSWITH 'food-row-'")
            return app.buttons.matching(predicate).allElementsBoundByIndex
                .filter { $0.frame.height > 0 }
                .sorted { $0.frame.minY < $1.frame.minY }
                .map { $0.identifier }
                .joined(separator: " | ")
        }
        XCTAssertTrue(app.buttons["food-row-Almonds"].waitForExistence(timeout: 20))
        lines.append("<recent> => " + rows())
        field.tap()
        var typed = ""
        for query in ["c", "ch", "chicken", "chicken r", "a", "ri", "salm", "pasta", "zzzz"] {
            // Clear and type the whole query so each search starts from the same state.
            let clear = app.buttons["Clear text"]
            if clear.exists { clear.tap() }
            field.typeText(query)
            typed = query
            Thread.sleep(forTimeInterval: 2.0)
            lines.append("\(typed) => " + rows())
        }
        try lines.joined(separator: "\n").write(toFile: out, atomically: true, encoding: .utf8)
    }

    // MARK: 6. Log from search

    func testLogFoodFromSearch() {
        logFoodFromSearchMeasurement(launchWithFullDay())
    }

    private func logFoodFromSearchMeasurement(_ app: XCUIApplication) {
        measure(metrics: [XCTClockMetric(), XCTHitchMetric(application: app)], options: manualIterations) {
            let before = todayItemCount(in: app)
            app.buttons["Add Food"].tap()
            let row = app.buttons["food-row-Almonds"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 20))
            row.tap()
            let log = app.buttons["Log Food"]
            XCTAssertTrue(log.waitForExistence(timeout: 10))
            startMeasuring()
            log.tap()
            XCTAssertTrue(log.waitForNonExistence(timeout: 15), "Sheet did not close")
            let updated = app.staticTexts["\(before + 1) items"]
            XCTAssertTrue(updated.waitForExistence(timeout: 15), "Today did not update")
            stopMeasuring()
        }
    }

    // MARK: 8 and 9. Screens

    func testOpenHistory() {
        let app = launchWithFullDay()
        openAndClose(app, button: "Open history")
    }

    func testOpenInsights() {
        let app = launchWithFullDay()
        openAndClose(app, button: "Open insights")
    }

    func testOpenSettings() {
        let app = launchWithFullDay()
        openAndClose(app, button: "Open settings")
    }

    // MARK: 10. Onboarding welcome

    func testOnboardingWelcomeIdle() {
        let app = configuredApp()
        app.launchEnvironment["MACROS_FIXTURE_FRESH_INSTALL"] = "1"
        app.launch()
        XCTAssertTrue(app.staticTexts.firstMatch.waitForExistence(timeout: 30))
        Thread.sleep(forTimeInterval: 2)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "onboarding-welcome"
        shot.lifetime = .keepAlways
        add(shot)
        measure(metrics: [XCTCPUMetric(application: app), XCTMemoryMetric(application: app)], options: fiveIterations) {
            Thread.sleep(forTimeInterval: 5)
        }
    }

    // MARK: Helpers

    private enum Direction { case previous, next }

    private static let largeHistoryDays = 1_095

    private func configuredApp(searchRoute: URL? = nil, historyDays: Int? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if let historyDays {
            app.launchEnvironment["MACROS_FIXTURE_HISTORY_DAYS"] = String(historyDays)
            // A long streak would otherwise raise the badge celebration over Today and block the gestures.
            app.launchEnvironment["MACROS_FIXTURE_BADGE_DAYS"] = "365"
        }
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        // The fixture search route keeps every query offline; without it the app would call the production proxy.
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] = "/tmp/macros-perf-ui/\(UUID().uuidString)"
        if let searchRoute { app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = searchRoute.path }
        return app
    }

    /// Demo history is 89 days of 4 to 5 entries. Today gets six more repeats through the row's Log Again swipe action, so the
    /// day list has 10 rows.
    private func launchWithFullDay(searchRoute: URL? = nil, historyDays: Int? = nil) -> XCUIApplication {
        let app = configuredApp(searchRoute: searchRoute, historyDays: historyDays)
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: historyDays == nil ? 30 : 120), "Home did not load")
        let before = todayItemCount(in: app)
        for index in 1...6 {
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Food, '")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10), "First Today row missing")
            let action = app.buttons["Log Again"].firstMatch
            // A swipe that lands while the list is still settling after the previous log is dropped, so retry the reveal.
            for _ in 0..<3 where !action.exists {
                let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.3))
                start.press(forDuration: 0.1, thenDragTo: row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
                _ = action.waitForExistence(timeout: 5)
            }
            if !action.exists {
                try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/perf-fail.png"))
                try? "index \(index) frame \(row.frame)".write(toFile: "/tmp/perf-fail.txt", atomically: true, encoding: .utf8)
            }
            XCTAssertTrue(action.exists, "Log Again action missing")
            action.tap()
            XCTAssertTrue(app.staticTexts["\(before + index) items"].waitForExistence(timeout: 10), "Repeat \(index) did not log")
        }
        XCTAssertEqual(todayItemCount(in: app), 10)
        return app
    }

    /// With the keyboard up the sheet's Cancel button is not reachable, so drag the sheet down from its grabber.
    private func closeSearchSheet(_ app: XCUIApplication) {
        let cancel = app.buttons["Cancel"]
        if cancel.exists, cancel.isHittable { cancel.tap() }
        if !app.buttons["Add Food"].waitForExistence(timeout: 3) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
        }
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10), "Add Food sheet did not close")
        Thread.sleep(forTimeInterval: 1.5)
    }

    private func scrollTarget(_ app: XCUIApplication) -> XCUIElement {
        let list = app.collectionViews.firstMatch
        return list.exists ? list : app.scrollViews.firstMatch
    }

    private func swipeDay(_ app: XCUIApplication, toward direction: Direction) {
        let header = app.buttons["ring-center-toggle"]
        let start = header.coordinate(withNormalizedOffset: CGVector(dx: direction == .previous ? -2.0 : 2.0, dy: 0.5))
        let end = header.coordinate(withNormalizedOffset: CGVector(dx: direction == .previous ? 2.0 : -2.0, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    }

    private func openAndClose(_ app: XCUIApplication, button: String) {
        let open = app.buttons[button]
        XCTAssertTrue(open.waitForExistence(timeout: 20))
        measure(metrics: [XCTClockMetric(), XCTHitchMetric(application: app)], options: manualIterations) {
            startMeasuring()
            open.tap()
            XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: 20), "Screen did not open")
            XCTAssertTrue(open.waitForNonExistence(timeout: 20), "Today still on screen")
            Thread.sleep(forTimeInterval: 0.5)
            stopMeasuring()
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(open.waitForExistence(timeout: 10), "Did not return to Today")
        }
    }

    private func todayItemCount(in app: XCUIApplication) -> Int {
        let header = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ items?")).firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 10), "Today's item count is missing")
        return Int(header.label.split(separator: " ").first ?? "") ?? -1
    }

    private func fullSwipe(_ row: XCUIElement) {
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    }

    /// Rewrites the bundled packaged-food page so only `query` finds it, which keeps the last keystroke observable.
    private func packagedRoute(query: String) throws -> URL {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/spinach-feta-wrap-page.json")
        var page = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: source)) as? [String: Any])
        page["query"] = query
        let destination = FileManager.default.temporaryDirectory.appending(path: "perf-search-\(UUID().uuidString).json")
        try JSONSerialization.data(withJSONObject: page).write(to: destination)
        return destination
    }
}
