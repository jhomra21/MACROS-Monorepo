import XCTest

/// The Log Again control, tapped for real in Control Center: the system runs the intent in the app, brings the app forward
/// and lands on Log Food, where the user still confirms.
///
/// Needs a simulator that runs the AppIntents services (linkd, siriactionsd). The slim QA profile turns them off, and
/// the control then crashes in the gallery, so this test skips when the control cannot be listed.
final class ControlCenterUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 170 }
        set { super.executionTimeAllowance = newValue }
    }

    func testLogAgainControlOpensLogFoodFromControlCenter() throws {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launch()
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 30), "Home did not load")

        // The app stays alive in the background, with the fixture store, so the control's intent runs inside it.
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
            springboard.buttons["Close"].tap()
            springboard.buttons.matching(NSPredicate(format: "label == 'Done'")).firstMatch.tap()
        }

        let control = springboard.buttons["Log again"]
        XCTAssertTrue(control.waitForExistence(timeout: 10), "The control is not in Control Center")
        control.tap()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "The control did not bring the app forward")
        XCTAssertTrue(app.navigationBars["Log Food"].waitForExistence(timeout: 15), "Log Food did not open")
        XCTAssertTrue(app.buttons["Log Food"].exists, "The user must confirm with Log Food")
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "control-center-log-again"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openControlCenter(_ springboard: XCUIApplication) {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.0))
            .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6)))
        _ = springboard.buttons["Add Controls"].waitForExistence(timeout: 5)
    }
}
