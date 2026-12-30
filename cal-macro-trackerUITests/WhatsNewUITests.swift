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

    func testExistingUserSeesWhatsNewOnceAfterContinue() {
        let app = launch(whatsNewMode: "existing", resetWhatsNewVersion: true)
        XCTAssertTrue(app.staticTexts["What's new in MACROS"].waitForExistence(timeout: 15))

        for symbol in ["arrow.clockwise", "chart.pie", "chart.bar", "medal"] {
            XCTAssertTrue(
                app.descendants(matching: .any)["whats-new-row-\(symbol)"].waitForExistence(timeout: 5),
                "Missing What's New row for \(symbol)"
            )
        }
        let titles = ["Log again in one tap", "See what's left today", "Insights free for 7 days", "Level up your streak"]
        for title in titles {
            XCTAssertTrue(app.staticTexts[title].exists, "Missing What's New title \(title)")
        }
        XCTAssertTrue(
            app.staticTexts["Swipe right on a food you logged before to add it again. Undo is right there."].exists,
            "Log again subtitle should describe the swipe")
        XCTAssertTrue(app.staticTexts["Version 1.4"].exists)
        let continueButton = app.descendants(matching: .any)["whats-new-continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 3), app.debugDescription)

        continueButton.tap()
        XCTAssertTrue(waitUntilDismissed(app))

        app.terminate()
        let relaunchedApp = launch(whatsNewMode: "existing")
        XCTAssertTrue(relaunchedApp.buttons["Share daily summary"].waitForExistence(timeout: 15))
        XCTAssertFalse(relaunchedApp.staticTexts["What's new in MACROS"].exists)
        relaunchedApp.terminate()
    }

    func testWhatsNewScreenshotAppearances() {
        // Explicit force-show is confined to these DEBUG screenshot captures.
        let lightApp = launch(forceShow: true, ringAnimationDuration: 4)
        XCTAssertTrue(lightApp.staticTexts["What's new in MACROS"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.3)
        attachScreenshot(of: lightApp, named: "ring-0.3s")
        Thread.sleep(forTimeInterval: 1.2)
        let midAnimationScreenshot = attachScreenshot(of: lightApp, named: "ring-mid-animation")
        Thread.sleep(forTimeInterval: 2)
        attachScreenshot(of: lightApp, named: "ring-3.5s")
        Thread.sleep(forTimeInterval: 1)
        let finalScreenshot = attachScreenshot(of: lightApp, named: "light")
        XCTAssertNotEqual(
            midAnimationScreenshot,
            finalScreenshot,
            "The ring should still be animating at 1.5 seconds"
        )
        lightApp.terminate()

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
        let finalRow = largeTextApp.descendants(matching: .any)["whats-new-row-medal"]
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

    func testExistingUserDismissalIsNotShownAgain() {
        let app = launch(whatsNewMode: "existing", resetWhatsNewVersion: true)
        XCTAssertTrue(app.staticTexts["What's new in MACROS"].waitForExistence(timeout: 15))
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        start.press(forDuration: 0.05, thenDragTo: end)
        XCTAssertTrue(waitUntilDismissed(app))
        app.terminate()

        let relaunchedApp = launch(whatsNewMode: "existing")
        XCTAssertTrue(relaunchedApp.buttons["Share daily summary"].waitForExistence(timeout: 15))
        XCTAssertFalse(relaunchedApp.staticTexts["What's new in MACROS"].exists)
    }

    func testPatchVersionUsesMajorMinorCardAndUnknownVersionShowsNothing() {
        let patch = launch(whatsNewMode: "existing", resetWhatsNewVersion: true, appVersion: "1.4.1")
        XCTAssertTrue(patch.staticTexts["Version 1.4"].waitForExistence(timeout: 15))
        patch.terminate()

        let unknown = launch(whatsNewMode: "existing", resetWhatsNewVersion: true, appVersion: "9.9")
        XCTAssertTrue(unknown.buttons["Share daily summary"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(unknown.staticTexts["What's new in MACROS"].exists)
    }

    func testSettingsAboutRowOpensWhatsNewEvenWhenSeen() {
        let app = launch(whatsNewMode: "fresh", resetWhatsNewVersion: true)
        openSettingsWhatsNewRow(in: app).tap()
        XCTAssertTrue(app.staticTexts["What's new in MACROS"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["whats-new-row-medal"].exists)
        app.descendants(matching: .any)["whats-new-continue"].tap()
        XCTAssertTrue(waitUntilDismissed(app))
    }

    func testSettingsRowFallsBackToNewestEarlierCardForUnknownVersion() {
        let app = launch(whatsNewMode: "fresh", resetWhatsNewVersion: true, appVersion: "9.9")
        openSettingsWhatsNewRow(in: app).tap()
        XCTAssertTrue(app.staticTexts["Version 1.6"].waitForExistence(timeout: 5))
    }

    func testSettingsAboutScreenshots() {
        for appearance in ["light", "dark"] {
            let app = launch(appearance: appearance, whatsNewMode: "fresh", resetWhatsNewVersion: true)
            _ = openSettingsWhatsNewRow(in: app)
            attachScreenshot(of: app, named: "settings-about-\(appearance)")
            app.terminate()
        }
    }

    func testFreshUserDoesNotSeeWhatsNew() {
        let app = launch(whatsNewMode: "fresh", resetWhatsNewVersion: true)
        XCTAssertTrue(app.buttons["Share daily summary"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(app.staticTexts["What's new in MACROS"].exists)
    }

    func testUpdatingFrom151ShowsThe16CardOnce() {
        let before = launch(whatsNewMode: "existing", resetWhatsNewVersion: true, appVersion: "1.5.1")
        XCTAssertTrue(before.staticTexts["Version 1.5"].waitForExistence(timeout: 15))
        before.buttons["whats-new-continue"].tap()
        XCTAssertTrue(waitUntilDismissed(before))
        before.terminate()

        let updated = launch(whatsNewMode: "existing", appVersion: "1.6")
        XCTAssertTrue(updated.staticTexts["Version 1.6"].waitForExistence(timeout: 15))
        for title in ["One photo, one meal", "Save meals you repeat", "Your photo, your choice"] {
            XCTAssertTrue(updated.staticTexts[title].exists, "Missing What's New title \(title)")
        }
        updated.buttons["whats-new-continue"].tap()
        XCTAssertTrue(waitUntilDismissed(updated))
        updated.terminate()

        let relaunched = launch(whatsNewMode: "existing", appVersion: "1.6")
        XCTAssertTrue(relaunched.buttons["Share daily summary"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(relaunched.staticTexts["What's new in MACROS"].exists)
    }

    func testNewUserInOnboardingDoesNotSeeWhatsNew() {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FRESH_INSTALL"] = "1"
        // Neither "existing" nor "fresh": the app decides from its own stored state, as a release build does.
        app.launchEnvironment["MACROS_FIXTURE_WHATS_NEW"] = "stored"
        app.launchEnvironment["MACROS_FIXTURE_APP_VERSION"] = "1.6"
        app.launch()
        XCTAssertTrue(app.buttons["Get Started"].waitForExistence(timeout: 15), app.debugDescription)
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(app.staticTexts["What's new in MACROS"].exists)
    }

    private func launch(
        forceShow: Bool = false,
        appearance: String? = nil,
        contentSize: String? = nil,
        ringAnimationDuration: TimeInterval? = nil,
        whatsNewMode: String? = nil,
        resetWhatsNewVersion: Bool = false,
        appVersion: String = "1.4"
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_FIXTURE_APP_VERSION"] = appVersion
        if forceShow { app.launchArguments.append("-ForceWhatsNew") }
        if let ringAnimationDuration {
            app.launchArguments += ["-WhatsNewRingAnimationDuration", String(ringAnimationDuration)]
        }
        if let appearance { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = appearance.lowercased() }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        if let whatsNewMode { app.launchEnvironment["MACROS_FIXTURE_WHATS_NEW"] = whatsNewMode }
        if resetWhatsNewVersion { app.launchEnvironment["MACROS_FIXTURE_WHATS_NEW_RESET"] = "1" }
        app.launch()
        return app
    }

    private func openSettingsWhatsNewRow(in app: XCUIApplication) -> XCUIElement {
        XCTAssertTrue(app.buttons["Share daily summary"].waitForExistence(timeout: 15))
        let settings = app.buttons["Open settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 5), app.debugDescription)
        settings.tap()
        let row = app.buttons["settings-whats-new"]
        for _ in 0..<12 where !row.exists || !row.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(row.isHittable, app.debugDescription)
        return row
    }

    @discardableResult
    private func attachScreenshot(of app: XCUIApplication, named name: String) -> Data {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        return screenshot.pngRepresentation
    }

    private func waitUntilDismissed(_ app: XCUIApplication) -> Bool {
        let title = app.staticTexts["What's new in MACROS"]
        let dismissed = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: dismissed, object: title)
        return XCTWaiter.wait(for: [expectation], timeout: 5) == .completed
    }
}
