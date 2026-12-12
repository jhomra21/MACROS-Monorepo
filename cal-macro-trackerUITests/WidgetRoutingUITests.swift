import XCTest

/// Failure modes this end-to-end check guards against:
/// - A widget link while Settings or a sheet is open leaves the user off Today.
/// - The Add Food link opens nothing, or opens the wrong screen.
/// - The Log Again link saves a log without the user confirming the amount.
/// - The Settings guide row is missing or the sheet does not open.
/// - The Home Screen guide sheet appears in fixtures that did not ask for it, or repeats after Done.
final class WidgetRoutingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testTodayLinkClosesSettingsAndLandsOnToday() {
        let app = launch()
        app.buttons["Open settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))

        open("calmacrotracker://today", in: app)
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 10), "Did not return to Today")
        XCTAssertFalse(app.navigationBars["Settings"].exists)
        attach(app, name: "today-link")
    }

    func testTodayLinkLeavesAnotherDayForToday() {
        let app = launch()
        app.windows.firstMatch.swipeRight()
        let back = app.buttons["Return to today"]
        XCTAssertTrue(back.waitForExistence(timeout: 5), "The swipe did not open another day")

        open("calmacrotracker://today", in: app)
        XCTAssertTrue(back.waitForNonExistence(timeout: 10), "The Today link left the dashboard on another day")
        attach(app, name: "today-link-from-other-day")
    }

    func testAddFoodLinkOpensAddFood() {
        let app = launch()
        open("calmacrotracker://add-food", in: app)
        XCTAssertTrue(app.navigationBars["Add Food"].waitForExistence(timeout: 10), "Add Food did not open")
        attach(app, name: "add-food-link")
    }

    func testLogAgainLinkOpensLogFoodWithoutSaving() {
        let app = launch()
        open("calmacrotracker://log-again", in: app)
        XCTAssertTrue(app.navigationBars["Log Food"].waitForExistence(timeout: 10), "Log Food did not open")
        XCTAssertTrue(app.buttons["Log Food"].exists, "The user must confirm with Log Food")
        attach(app, name: "log-again-link")
    }

    func testSettingsGuideRowOpensSheetInLightDarkAndLargestText() {
        for (name, scheme, size) in [
            ("guide-light", "light", nil), ("guide-dark", "dark", nil),
            ("guide-accessibility", "light", "UICTContentSizeCategoryAccessibilityXXXL")
        ] as [(String, String, String?)] {
            let app = launch(colorScheme: scheme, contentSize: size)
            app.buttons["Open settings"].tap()
            let row = app.buttons["add-widget-guide-row"]
            for _ in 0..<12 where !row.isHittable { app.swipeUp() }
            XCTAssertTrue(row.waitForExistence(timeout: 10), "Guide row missing")
            row.tap()
            XCTAssertTrue(app.staticTexts["Tap the widget to log food"].waitForExistence(timeout: 10), "Guide sheet did not open")
            XCTAssertTrue(app.staticTexts["Touch and hold an empty spot on your Home Screen."].exists)
            attach(app, name: name)
            app.terminate()
        }
    }

    func testTodayShowsNoWidgetTipAndNoGuideSheetByDefault() {
        let app = launch()
        XCTAssertFalse(app.staticTexts["Put MACROS on your Home Screen"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["Tap the widget to log food"].exists)
    }

    /// An existing user with three or more logged days gets the guide once, as a system sheet that Done closes.
    func testExistingUserSeesGuideSheetOnceAndNeverAgain() {
        let app = launch(guide: "1")
        XCTAssertTrue(app.staticTexts["Tap the widget to log food"].waitForExistence(timeout: 15), "Guide sheet missing")
        XCTAssertFalse(app.staticTexts["Put MACROS on your Home Screen"].exists, "No inline tip belongs on Today")
        attach(app, name: "guide-sheet-medium")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Tap the widget to log food"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Open settings"].isHittable, "Today should be usable again")
        app.terminate()

        let again = launch(guide: "keep")
        XCTAssertFalse(again.staticTexts["Tap the widget to log food"].waitForExistence(timeout: 6), "Guide came back")
    }

    private func open(_ url: String, in app: XCUIApplication) {
        app.open(URL(string: url)!)
    }

    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch(colorScheme: String? = nil, contentSize: String? = nil, guide: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if let guide { app.launchEnvironment["MACROS_FIXTURE_HOME_GUIDE"] = guide }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launch()
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }
}
