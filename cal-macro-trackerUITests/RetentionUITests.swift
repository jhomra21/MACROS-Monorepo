import XCTest

/// Free Insights, the celebration-sound setting and the badge sheet's sound call path.
final class RetentionUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testFreeUserSeesSevenDayChartsAndLongerRangesAskForPro() {
        let app = launch(pro: false)
        openInsights(app)
        XCTAssertTrue(app.staticTexts["Calories"].waitForExistence(timeout: 10), "Free 7-day charts missing")
        XCTAssertTrue(app.staticTexts["Macros"].exists)
        XCTAssertFalse(app.staticTexts["Insights is a Pro feature"].exists, "Charts are still behind the Pro gate")
        XCTAssertFalse(app.buttons["Unlock Insights"].exists)
        attach(app, "insights-free-7d")
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Calories"].exists)
        attach(app, "insights-free-7d-charts")

        app.buttons["Insights range"].tap()
        let thirty = app.buttons["30 days"]
        XCTAssertTrue(thirty.waitForExistence(timeout: 5))
        thirty.tap()
        XCTAssertTrue(app.buttons["pro.plan.yearly"].waitForExistence(timeout: 10), "Longer range did not open the Pro paywall")
        attach(app, "insights-30d-paywall")
    }

    func testPriorPeriodComparisonIsProOnly() {
        let comparison = NSPredicate(format: "label CONTAINS 'vs previous'")
        var app = launch(pro: true)
        openInsights(app)
        XCTAssertTrue(app.staticTexts["Calories"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(comparison).firstMatch.waitForExistence(timeout: 5), "Pro compares with the week before")
        app.terminate()

        app = launch(pro: false)
        openInsights(app)
        XCTAssertTrue(app.staticTexts["Calories"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts.matching(comparison).firstMatch.waitForExistence(timeout: 3), "Free tiles read days 8 to 14")
        app.swipeUp()
        app.swipeUp()
        XCTAssertFalse(app.staticTexts.matching(comparison).firstMatch.exists, "Free chart cards read days 8 to 14")
    }

    func testFreeInsightsDarkAndLargestText() {
        var app = launch(pro: false, colorScheme: "dark")
        openInsights(app)
        XCTAssertTrue(app.staticTexts["Calories"].waitForExistence(timeout: 10))
        attach(app, "insights-free-dark")
        app.swipeUp()
        app.swipeUp()
        attach(app, "insights-free-dark-charts")
        app.terminate()

        app = launch(pro: false, arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openInsights(app)
        XCTAssertTrue(app.staticTexts["Calories"].waitForExistence(timeout: 10))
        attach(app, "insights-free-ax5")
    }

    func testCelebrationSoundsToggleInSettingsPersists() {
        var app = launch(pro: true)
        let toggle = openSoundToggle(app)
        if toggle.value as? String == "1" { toggle.switches.firstMatch.tap() }
        XCTAssertEqual(soundToggle(app).value as? String, "0", "Sounds should start off")
        attach(app, "settings-sounds-off")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(soundToggle(app).value as? String, "1")
        attach(app, "settings-sounds-on")
        app.terminate()

        app = launch(pro: true)
        XCTAssertEqual(openSoundToggle(app).value as? String, "1", "Setting did not persist across launches")
        soundToggle(app).switches.firstMatch.tap()
        XCTAssertEqual(soundToggle(app).value as? String, "0", "Turning the setting off did not stick")
    }

    func testBadgeSheetCallsSoundOnlyWhenEnabled() {
        var app = launch(pro: true, badgeSheet: 7, arguments: ["-celebrationSoundsEnabled", "YES"])
        XCTAssertTrue(sheet(app).waitForExistence(timeout: 15), "Badge sheet missing")
        XCTAssertEqual(soundLog(app).value as? String, "celebration-sound-played: badge")
        XCTAssertTrue(app.staticTexts["A full week of logging. That is a real habit starting."].exists)
        attach(app, "badge-sheet-sounds-on")
        app.terminate()

        app = launch(pro: true, badgeSheet: 30, arguments: ["-celebrationSoundsEnabled", "NO"])
        XCTAssertTrue(sheet(app).waitForExistence(timeout: 15), "Badge sheet missing")
        XCTAssertEqual(soundLog(app).value as? String, "none")
        XCTAssertTrue(app.staticTexts["A month of showing up. Your routine is taking shape."].exists)
        attach(app, "badge-sheet-sounds-off")
    }

    private func sheet(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "streak-milestone-sheet").firstMatch
    }

    private func soundLog(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "celebration-sound-log").firstMatch
    }

    private func soundToggle(_ app: XCUIApplication) -> XCUIElement {
        app.switches["Celebration sounds"]
    }

    private func openSoundToggle(_ app: XCUIApplication) -> XCUIElement {
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 30), "Home did not load")
        app.buttons["Open settings"].tap()
        let toggle = soundToggle(app)
        for _ in 0..<8 where !toggle.isHittable { app.swipeUp() }
        XCTAssertTrue(toggle.isHittable, "Sound toggle not reachable")
        return toggle
    }

    private func openInsights(_ app: XCUIApplication) {
        let open = app.buttons["Open insights"]
        XCTAssertTrue(open.waitForExistence(timeout: 30), "Home did not load")
        open.tap()
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch(
        pro: Bool, colorScheme: String? = nil, badgeSheet: Int? = nil, arguments: [String] = []
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = pro ? "1" : "0"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if let badgeSheet { app.launchEnvironment["MACROS_FIXTURE_BADGE_GALLERY"] = "sheet-\(badgeSheet)" }
        app.launchArguments += arguments
        app.launch()
        return app
    }
}
