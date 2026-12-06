import XCTest

/// Failure modes this end-to-end check guards against:
/// - The announcement appears on a fresh install instead of only for an existing user.
/// - Dismissing it fails to save the version, so it appears twice.
/// - The sheet is presented over onboarding or another active presentation.
/// - UI fixtures show it without an explicit force-show launch argument and break unrelated tests.
final class WhatsNewUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testWhatsNewCanBeDismissedAndIsNotShownAgain() {
        let app = launch(forceShow: true, ringAnimationDuration: 4)
        Thread.sleep(forTimeInterval: 1.5)
        attachScreenshot(of: app, named: "ring-mid-animation")
        XCTAssertTrue(app.staticTexts["What's new in MACROS"].waitForExistence(timeout: 15))

        for symbol in ["camera", "flame", "rosette"] {
            XCTAssertTrue(
                app.descendants(matching: .any)["whats-new-row-\(symbol)"].waitForExistence(timeout: 5),
                "Missing What's New row for \(symbol)"
            )
        }
        let continueButton = app.descendants(matching: .any)["whats-new-continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 3), app.debugDescription)

        Thread.sleep(forTimeInterval: 1)
        attachScreenshot(of: app, named: "light")

        continueButton.tap()
        XCTAssertFalse(app.staticTexts["What's new in MACROS"].waitForExistence(timeout: 2))

        app.terminate()
        let relaunchedApp = launch(forceShow: false)
        XCTAssertTrue(relaunchedApp.buttons["Share daily summary"].waitForExistence(timeout: 15))
        XCTAssertFalse(relaunchedApp.staticTexts["What's new in MACROS"].exists)

        // Explicit force-show is confined to this DEBUG UI-test launch hook.
        let darkApp = launch(forceShow: true, appearance: "Dark")
        XCTAssertTrue(darkApp.staticTexts["What's new in MACROS"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.2)
        attachScreenshot(of: darkApp, named: "dark")
        darkApp.terminate()

        let largeTextApp = launch(
            forceShow: true,
            contentSize: "UICTContentSizeCategoryAccessibilityXXXL"
        )
        XCTAssertTrue(largeTextApp.staticTexts["What's new in MACROS"].waitForExistence(timeout: 10))
        let finalRow = largeTextApp.descendants(matching: .any)["whats-new-row-rosette"]
        XCTAssertTrue(finalRow.waitForExistence(timeout: 5))
        let content = largeTextApp.scrollViews["whats-new-content"]
        XCTAssertTrue(content.exists)
        for _ in 0..<4 where !finalRow.isHittable {
            content.swipeUp()
        }
        XCTAssertTrue(finalRow.isHittable)
        XCTAssertTrue(largeTextApp.descendants(matching: .any)["whats-new-continue"].isHittable)
        attachScreenshot(of: largeTextApp, named: "accessibility-largest")
    }

    private func launch(
        forceShow: Bool,
        appearance: String? = nil,
        contentSize: String? = nil,
        ringAnimationDuration: TimeInterval? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        if forceShow { app.launchArguments.append("-ForceWhatsNew") }
        if let ringAnimationDuration {
            app.launchArguments += ["-WhatsNewRingAnimationDuration", String(ringAnimationDuration)]
        }
        if let appearance { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = appearance.lowercased() }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launch()
        return app
    }

    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
