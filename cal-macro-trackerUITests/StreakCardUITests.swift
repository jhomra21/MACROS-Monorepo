import UIKit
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

    /// An earned medallion is a menu that equips its ring skin on Today; the equipped one is marked and persists.
    func testEarnedMedallionEquipsRingSkin() throws {
        for scheme in ["light", "dark"] {
            let app = launchInsights(colorScheme: scheme, badgeDays: 365)
            let badge = badgeButton("Six Months", in: app)
            XCTAssertTrue(badge.waitForExistence(timeout: 10), "Earned badge is not a control")
            try save(app.screenshot().image, named: "card-equip-before-\(scheme).png")

            badge.tap()
            let equip = app.buttons["Use on Today rings"]
            XCTAssertTrue(equip.waitForExistence(timeout: 5), "Equip action missing")
            Thread.sleep(forTimeInterval: 2.5)  // let the menu finish morphing out of the medallion
            try save(app.screenshot().image, named: "card-equip-menu-\(scheme).png")
            equip.tap()

            XCTAssertTrue(app.buttons["Six Months, 180 days, on Today rings"].waitForExistence(timeout: 5), "Equipped marker missing")
            Thread.sleep(forTimeInterval: 1)
            try save(app.screenshot().image, named: "card-equipped-\(scheme).png")
            badge.tap()
            XCTAssertTrue(app.buttons["Use default rings"].waitForExistence(timeout: 5), "Unequip action missing")
            app.buttons["Use default rings"].tap()
            XCTAssertTrue(app.buttons["Six Months, 180 days"].waitForExistence(timeout: 5), "Marker stayed after unequip")
            app.terminate()
        }
    }

    func testLockedMedallionCannotBeEquipped() {
        let app = launchInsights(badgeDays: 30)
        XCTAssertTrue(badgeButton("One Month", in: app).waitForExistence(timeout: 10))
        XCTAssertTrue(badgeButton("Three Months", in: app).exists, "Fixture streak of 90 days earns Gold")
        XCTAssertFalse(badgeButton("Six Months", in: app).exists, "Locked badge must not offer a skin")
        XCTAssertFalse(badgeButton("One Year", in: app).exists, "Locked badge must not offer a skin")
    }

    private func badgeButton(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(title), ")).firstMatch
    }

    private func save(_ image: UIImage, named name: String) throws {
        let root = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] ?? NSTemporaryDirectory()
        let directory = URL(fileURLWithPath: root, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try XCTUnwrap(image.pngData()).write(to: directory.appending(path: name))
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
        colorScheme: String? = nil, contentSize: String? = nil, showTips: Bool = false, keepsState: Bool = false,
        badgeDays: Int? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if let badgeDays { app.launchEnvironment["MACROS_FIXTURE_BADGE_DAYS"] = String(badgeDays) }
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
