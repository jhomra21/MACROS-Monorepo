import XCTest

/// Weekly recap on Today and its optional Monday notification. Failure modes: cal-macro-trackerTests/WeeklyRecapTests.md.
/// Every scenario starts from the DEBUG fixture. A tapped notification is stood in for by the `calmacrotracker://weekly-recap`
/// open request, which takes the same route (`AppOpenRequest.weeklyRecap`) as the notification response.
final class WeeklyRecapUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Monday, five or more logged days last week: right lines; dismiss; relaunch and it is not shown again.
    func testMondayCardShowsNumbersAndIsNotShownAgainAfterRelaunch() {
        var app = launch(extra: ["MACROS_FIXTURE_MONDAY_RECAP": "1"])
        XCTAssertTrue(app.staticTexts["Last week"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["You logged 7 of 7 days."].exists)
        XCTAssertTrue(label(app, beginsWith: "Average ").exists)
        XCTAssertTrue(label(app, beginsWith: "Calories on target ").exists, "Calorie goal days missing")
        XCTAssertTrue(label(app, beginsWith: "Streak: ").exists, "Streak missing")
        XCTAssertTrue(app.staticTexts["Judged against your current goals."].exists)
        XCTAssertTrue(app.buttons["today-moment-recap-reminder"].exists, "The reminder offer is missing")
        saveEvidence(app, "1-monday-recap-card")
        app.buttons["today-moment-dismiss"].tap()
        XCTAssertTrue(app.staticTexts["Last week"].waitForNonExistence(timeout: 3))
        app.terminate()

        app = launch(extra: ["MACROS_FIXTURE_MONDAY_RECAP": "1", "MACROS_FIXTURE_KEEP_MOMENTS": "1"])
        sleep(4)
        XCTAssertFalse(app.staticTexts["Last week"].exists, "The recap came back for the same week")
    }

    func testNoCardOffMondayAndNoCardForAWeekWithoutLogs() {
        var app = launch()
        sleep(3)
        XCTAssertFalse(app.staticTexts["Last week"].exists, "Recap showed outside Monday")
        app.terminate()
        app = launch(extra: ["MACROS_FIXTURE_MONDAY_RECAP": "1", "MACROS_FIXTURE_FIRST_LOG": "1"])
        sleep(4)
        XCTAssertFalse(app.staticTexts["Last week"].exists, "A week with no logs got a recap")
    }

    /// The request shows the card on a day that is not Monday, even with Settings open, and only once.
    func testRecapRequestFromSettingsShowsTheCardOnceOnAnyDay() {
        var app = launch(extra: ["MACROS_FIXTURE_KEEP_MOMENTS": "1"])
        app.buttons["Open settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
        app.open(URL(string: "calmacrotracker://weekly-recap")!)
        XCTAssertTrue(app.staticTexts["Last week"].waitForExistence(timeout: 15), "The request did not show the recap")
        XCTAssertFalse(app.navigationBars["Settings"].exists, "Settings stayed open")
        XCTAssertFalse(app.navigationBars["Add Food"].exists, "The request opened Add Food")
        saveEvidence(app, "2-recap-opened-from-request")
        app.buttons["today-moment-dismiss"].tap()
        app.open(URL(string: "calmacrotracker://weekly-recap")!)
        sleep(4)
        XCTAssertFalse(app.staticTexts["Last week"].exists, "The card came back for the same week")
        app.terminate()

        // A cold start carries the request too.
        app = launch(extra: ["MACROS_FIXTURE_OPEN_URL": "calmacrotracker://weekly-recap"])
        XCTAssertTrue(app.staticTexts["Last week"].waitForExistence(timeout: 15), "A cold start lost the request")
    }

    func testRecapRequestWithNoLogsShowsNothing() {
        let app = launch(extra: ["MACROS_FIXTURE_FIRST_LOG": "1", "MACROS_FIXTURE_OPEN_URL": "calmacrotracker://weekly-recap"])
        sleep(4)
        XCTAssertFalse(app.staticTexts["Last week"].exists)
        XCTAssertFalse(app.navigationBars["Add Food"].exists)
    }

    /// The switch in Settings asks for permission, then one recap request is listed when the week has a log, none otherwise.
    func testSettingsToggleSchedulesOneRecapOnlyWhenTheWeekHasALog() {
        let app = launch()
        openSettingsReminders(in: app)
        let toggle = app.switches["weekly-recap-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0", "The recap reminder must be off by default")
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 10) { allow.tap() }
        let scheduled = app.staticTexts["weekly-recap-scheduled"]
        XCTAssertTrue(scheduled.waitForExistence(timeout: 10))
        XCTAssertEqual(toggle.value as? String, "1", "The tap did not switch the recap reminder on")
        XCTAssertTrue(
            waitFor({ scheduled.label == "Scheduled recaps: 1" }, seconds: 15), "Expected one recap, got \(scheduled.label)")
        XCTAssertTrue((scheduled.value as? String ?? "").hasPrefix("recap.weekly."), "Unexpected id: \(scheduled.value ?? "")")
        saveEvidence(app, "3-settings-recap-scheduled")
        app.terminate()

        let empty = launch(extra: ["MACROS_FIXTURE_FIRST_LOG": "1"])
        openSettingsReminders(in: empty)
        let emptyToggle = empty.switches["weekly-recap-toggle"]
        XCTAssertTrue(emptyToggle.waitForExistence(timeout: 5))
        emptyToggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        let emptyAllow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        if emptyAllow.waitForExistence(timeout: 5) { emptyAllow.tap() }
        XCTAssertEqual(emptyToggle.value as? String, "1")
        let none = empty.staticTexts["weekly-recap-scheduled"]
        XCTAssertTrue(none.waitForExistence(timeout: 10))
        sleep(3)
        XCTAssertEqual(none.label, "Scheduled recaps: 0", "A week with no logs must not get a notification")
    }

    // MARK: Helpers

    private func label(_ app: XCUIApplication, beginsWith prefix: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    private func openSettingsReminders(in app: XCUIApplication) {
        app.buttons["Open settings"].tap()
        let toggle = app.switches["weekly-recap-toggle"]
        for _ in 0..<10 where !toggle.exists || !toggle.isHittable { app.swipeUp() }
    }

    private func waitFor(_ condition: () -> Bool, seconds: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.5)
        }
        return condition()
    }

    private func launch(extra: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        for (key, value) in extra { app.launchEnvironment[key] = value }
        app.launch()
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 30), "Today did not load")
        return app
    }

    private func saveEvidence(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        guard let root = ProcessInfo.processInfo.environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"]
            ?? ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"]
        else { return }
        try? FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: root).appendingPathComponent("\(name).png"))
    }
}
