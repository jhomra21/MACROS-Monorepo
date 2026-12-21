import XCTest

/// The Log Again control, tapped for real in Control Center: the system runs the intent in the app, brings the app forward
/// and lands on Log Food, where the user still confirms.
///
/// Needs a simulator that runs the AppIntents services (linkd, siriactionsd). The slim QA profile turns them off. The
/// control is then either not listed (the test skips) or listed but crashing: CalMacroWidget traps in
/// LogAgainControl.body, SpringBoard loses its hierarchy and the test fails with "Critical process CalMacroWidget
/// crashed". Re-enable both services on the device before running this class:
/// `xcrun simctl spawn <UDID> launchctl enable system/com.apple.linkd` (and `system/com.apple.siriactionsd`), then reboot it.
final class ControlCenterUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 170 }
        set { super.executionTimeAllowance = newValue }
    }

    /// The app is alive in the background with the fixture store, so the control's intent runs inside it.
    func testLogAgainControlOpensPrefilledLogFoodWhileAppIsInBackground() throws {
        let app = launchFixtureApp()
        try tapLogAgainControl()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "The control did not bring the app forward")
        XCTAssertTrue(app.navigationBars["Log Food"].waitForExistence(timeout: 15), "Log Food did not open")
        XCTAssertTrue(app.buttons["Log Food"].exists, "The user must confirm with Log Food")
        // The demo history's newest entry is the Protein bar logged at 15:30, 1 serving.
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5), "The name field is missing")
        XCTAssertEqual(name.value as? String, "Protein bar", "Log Food is not prefilled with the most recent food")
        let amount = app.textFields["quantity-amount-field"]
        for _ in 0..<4 where !amount.exists { app.swipeUp() }
        XCTAssertEqual(amount.value as? String, "1", "Log Food is not prefilled with the last confirmed amount")
        attach(app, name: "control-center-log-again")
    }

    /// With the app not running, the system launches it without the fixture, so the store is the simulator's own. The
    /// route still has to survive the launch and land on a logging screen instead of being dropped on Today.
    func testLogAgainControlOpensLoggingWhenAppIsNotRunning() throws {
        let app = launchFixtureApp()
        app.terminate()
        try tapLogAgainControl()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30), "The control did not launch the app")
        let opened = app.navigationBars["Log Food"].waitForExistence(timeout: 20) || app.navigationBars["Add Food"].exists
        attach(app, name: "control-center-log-again-cold")
        XCTAssertTrue(opened, "A cold launch from the control did not open a logging screen")
    }

    private func launchFixtureApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launch()
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func tapLogAgainControl() throws {
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        openControlCenter(springboard)

        if springboard.buttons["Log again"].waitForExistence(timeout: 2) == false {
            springboard.buttons["Add Controls"].tap()
            springboard.buttons["Add a Control"].tap()
            let search = springboard.searchFields["Search Controls"]
            XCTAssertTrue(search.waitForExistence(timeout: 10), "The controls gallery did not open")
            search.tap()
            search.typeText("Log Again")
            let gallery = springboard.buttons["LogAgainControl"]
            guard gallery.waitForExistence(timeout: 10) else {
                throw XCTSkip("The control is not listed; this simulator does not run the AppIntents services")
            }
            gallery.tap()
            // Some runs add the control straight away and never show the Close step, so only tap it when it appears.
            let close = springboard.buttons["Close"]
            if close.waitForExistence(timeout: 5) { close.tap() }
            let done = springboard.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch
            XCTAssertTrue(done.waitForExistence(timeout: 10), "Control Center did not offer Done after adding the control")
            done.tap()
        }

        let control = springboard.buttons["Log again"]
        XCTAssertTrue(control.waitForExistence(timeout: 10), "The control is not in Control Center")
        control.tap()
    }

    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openControlCenter(_ springboard: XCUIApplication) {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.0))
            .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6)))
        _ = springboard.buttons["Add Controls"].waitForExistence(timeout: 5)
    }
}
