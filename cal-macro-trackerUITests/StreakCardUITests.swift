import XCTest

final class StreakCardUITests: XCTestCase {
    private static let tipTitle = "Flex day"
    private static let tipMessage = "One day a week can be skipped without breaking your streak."

    override func setUp() {
        continueAfterFailure = false
    }

    func testStatsRowShowsFixtureNumbers() {
        let app = launchInsights()
        XCTAssertTrue(element(labeled: "Current streak, 90 days", in: app).waitForExistence(timeout: 10), "Current stat missing")
        XCTAssertTrue(element(labeled: "Best streak, 90 days", in: app).exists, "Best stat missing")
        XCTAssertTrue(element(labeled: "90 days logged", in: app).exists, "Logged stat missing")
        XCTAssertFalse(app.staticTexts["One flex day a week keeps your streak going."].exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "keeps your streak going")).firstMatch.exists)
    }

    func testFlexTipShowsUntilDayIsChosenAndStaysGone() {
        let app = launchInsights(showTips: true)
        XCTAssertTrue(app.staticTexts[Self.tipTitle].waitForExistence(timeout: 10), "Flex day tip missing")
        XCTAssertTrue(app.staticTexts[Self.tipMessage].exists)
        attach(app, name: "tip-showing")

        let menu = flexMenu(in: app)
        let today = app.buttons["Today"].firstMatch
        for _ in 0..<2 where !today.exists {
            menu.tap()
            _ = today.waitForExistence(timeout: 3)
        }
        today.tap()
        XCTAssertTrue(element(labeled: "Flex day: Today", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts[Self.tipTitle].waitForExistence(timeout: 2), "Tip stayed after choosing a flex day")

        app.terminate()
        let relaunched = launchInsights(showTips: true, keepsState: true)
        XCTAssertTrue(element(labeled: "Flex day: Today", in: relaunched).waitForExistence(timeout: 10))
        XCTAssertFalse(relaunched.staticTexts[Self.tipTitle].waitForExistence(timeout: 3), "Tip came back after relaunch")
    }

    func testCaptureScreenshots() {
        var app = launchInsights()
        attach(app, name: "card-light")
        app.terminate()

        app = launchInsights(colorScheme: "dark")
        attach(app, name: "card-dark")
        app.terminate()

        app = launchInsights(contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        attach(app, name: "card-accessibility-top")
        app.swipeUp()
        attach(app, name: "card-accessibility-scrolled")
    }

    /// The card's container identifier overrides its children's, so controls are found by label.
    private func flexMenu(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", "Plan a flex day", "Flex day: ")).firstMatch
    }

    private func element(labeled label: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launchInsights(
        colorScheme: String? = nil, contentSize: String? = nil, showTips: Bool = false, keepsState: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if showTips { app.launchEnvironment["MACROS_FIXTURE_SHOW_TIPS"] = "1" }
        if keepsState { app.launchEnvironment["MACROS_FIXTURE_KEEP_TIPS"] = "1" }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launch()
        let open = app.buttons["Open insights"]
        XCTAssertTrue(open.waitForExistence(timeout: 30), "Home did not load")
        open.tap()
        XCTAssertTrue(flexMenu(in: app).waitForExistence(timeout: 15), "Streak card did not load")
        return app
    }
}
