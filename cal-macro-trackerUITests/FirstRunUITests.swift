import XCTest

/// First launch to first logged food, through the real onboarding and the log-first tutorial.
final class FirstRunUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testFirstFoodLoggedWithinFirstMinute() throws {
        let started = Date()
        let app = launchFresh()

        walkGoalsKnownNumbers(app)
        XCTAssertTrue(app.staticTexts["Your rings are ready"].waitForExistence(timeout: 10))
        attach(app, "1-goal-preview")
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["Celebration sounds"].waitForExistence(timeout: 5))
        let toggle = app.switches["onboarding.sounds.toggle"]
        XCTAssertTrue(toggle.exists)
        XCTAssertEqual(toggle.value as? String, "0", "Sounds must start off")
        attach(app, "2-sounds-off")
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["Stay on track"].waitForExistence(timeout: 5))
        attach(app, "3-reminders")
        app.buttons["Not now"].tap()

        XCTAssertTrue(app.staticTexts["Add MACROS to your Home Screen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Tap the widget to log"].exists, "Guide content missing")
        attach(app, "3b-home-screen-guide")
        app.buttons["Continue"].tap()

        XCTAssertTrue(tutorialCaption(app).waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(app.buttons["Add Food"].exists && app.buttons["Camera"].exists)
        attach(app, "4-tutorial-log-first-food")
        app.buttons["Add Food"].tap()

        let firstFood = app.collectionViews.cells.firstMatch
        XCTAssertTrue(firstFood.waitForExistence(timeout: 10), app.debugDescription)
        let foodName = firstFood.staticTexts.firstMatch.label
        firstFood.tap()
        let logButton = app.buttons["Log Food"]
        XCTAssertTrue(logButton.waitForExistence(timeout: 10))
        logButton.tap()

        XCTAssertTrue(app.staticTexts[foodName].waitForExistence(timeout: 10), "Logged food missing on Today")
        let elapsed = Date().timeIntervalSince(started)
        XCTAssertFalse(tutorialCaption(app).exists, "Tutorial should end after the first log")
        XCTAssertFalse(app.staticTexts["No food logged yet"].exists)
        attach(app, "5-today-after-first-log")
        let note = XCTAttachment(string: "elapsed-seconds-from-launch-to-first-log: \(String(format: "%.1f", elapsed))")
        note.name = "elapsed"
        note.lifetime = .keepAlways
        add(note)
        XCTAssertLessThan(elapsed, 45, "First log took \(elapsed) s")
    }

    /// Fresh install with every Today tip allowed: the first food ends the tutorial, the first-food card shows alone,
    /// and no tip appears on top of it, while it is up or after it is dismissed.
    func testFirstFoodCardAfterTutorialNeverSharesTheScreenWithATip() throws {
        let app = launchFresh(allowsTips: true)
        walkGoalsKnownNumbers(app)
        app.buttons["Continue"].tap()
        app.buttons["Continue"].tap()
        app.buttons["Not now"].tap()
        finishHomeScreenPage(app)
        XCTAssertTrue(tutorialCaption(app).waitForExistence(timeout: 15))
        XCTAssertFalse(tipIsVisible(app), "A tip showed during the tutorial")
        try saveEvidence(app, "e2e-1-tutorial")

        app.buttons["Add Food"].tap()
        let firstFood = app.collectionViews.cells.firstMatch
        XCTAssertTrue(firstFood.waitForExistence(timeout: 10))
        firstFood.tap()
        app.buttons["Log Food"].tap()

        let card = app.staticTexts["Your first food is in."]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "First food card missing")
        XCTAssertFalse(tutorialCaption(app).exists)
        XCTAssertFalse(tipIsVisible(app), "A tip showed with the first-food card")
        try saveEvidence(app, "e2e-2-first-food-card")

        app.buttons["today-moment-dismiss"].tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 3))
        sleep(4)
        XCTAssertFalse(tipIsVisible(app), "A tip showed after the card was dismissed")
        XCTAssertFalse(card.exists, "Card came back")
        try saveEvidence(app, "e2e-3-card-dismissed")
    }

    func testSoundsOptInAndSkippingTheTutorial() {
        let app = launchFresh()
        walkGoalsKnownNumbers(app)
        app.buttons["Continue"].tap()
        let toggle = app.switches["onboarding.sounds.toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        attach(app, "sounds-on")
        app.buttons["Continue"].tap()
        app.buttons["Not now"].tap()
        XCTAssertTrue(app.staticTexts["Add MACROS to your Home Screen"].waitForExistence(timeout: 5))
        app.buttons["Not now"].tap()

        let skip = app.buttons["tutorial.skip.button"]
        XCTAssertTrue(skip.waitForExistence(timeout: 15))
        skip.tap()
        XCTAssertFalse(tutorialCaption(app).waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Add Food"].isHittable)
        XCTAssertTrue(app.staticTexts["No food logged yet"].exists, "Food list stays visible")
    }

    func testOnboardingHasNoStreakOrProScreens() {
        let app = launchFresh()
        walkGoalsKnownNumbers(app)
        let titles = ["Your rings are ready", "Celebration sounds", "Stay on track", "Add MACROS to your Home Screen"]
        for title in titles {
            XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5), title)
            XCTAssertFalse(app.staticTexts["Build a streak"].exists)
            XCTAssertFalse(app.staticTexts["MACROS Pro"].exists)
            if title == titles.last { break }
            app.buttons[title == "Stay on track" ? "Not now" : "Continue"].tap()
        }
    }

    func testCaptureScreenshots() {
        // Three full onboarding walks (light, dark, largest text) need more than the 60 s default.
        executionTimeAllowance = 90
        for (name, scheme, size) in [
            ("light", nil, nil), ("dark", "dark", nil), ("ax", nil, "UICTContentSizeCategoryAccessibilityXXXL")
        ] as [(String, String?, String?)] {
            let app = launchFresh(colorScheme: scheme, contentSize: size)
            walkGoalsKnownNumbers(app)
            XCTAssertTrue(app.staticTexts["Your rings are ready"].waitForExistence(timeout: 10))
            Thread.sleep(forTimeInterval: 1.6)
            attach(app, "preview-\(name)")
            app.buttons["Continue"].tap()
            XCTAssertTrue(app.staticTexts["Celebration sounds"].waitForExistence(timeout: 5))
            attach(app, "sounds-\(name)")
            app.buttons["Continue"].tap()
            XCTAssertTrue(app.staticTexts["Stay on track"].waitForExistence(timeout: 5))
            attach(app, "reminders-\(name)")
            app.buttons["Not now"].tap()
            XCTAssertTrue(app.staticTexts["Add MACROS to your Home Screen"].waitForExistence(timeout: 5))
            attach(app, "home-screen-guide-\(name)")
            app.buttons["Continue"].tap()
            XCTAssertTrue(tutorialCaption(app).waitForExistence(timeout: 15))
            Thread.sleep(forTimeInterval: 0.5)
            attach(app, "tutorial-\(name)")
            app.terminate()
        }
    }

    func testOptionalTipsAppearAfterTutorial() {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHOW_TIPS"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_DASHBOARD_TIPS"] = "1"
        app.launch()
        XCTAssertTrue(app.staticTexts["Tap the rings"].waitForExistence(timeout: 15), app.debugDescription)
        attach(app, "ring-tip")
        XCTAssertFalse(tutorialCaption(app).exists)
    }

    /// The last onboarding page, skipped the same way as the reminders page.
    private func finishHomeScreenPage(_ app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["Add MACROS to your Home Screen"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
    }

    /// The caption is one combined accessibility element, so it is found by identifier.
    private func tutorialCaption(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["tutorial.caption"]
    }

    private func walkGoalsKnownNumbers(_ app: XCUIApplication) {
        let start = app.buttons["Get Started"]
        XCTAssertTrue(start.waitForExistence(timeout: 20), app.debugDescription)
        start.tap()
        let known = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "I already know my numbers")).firstMatch
        XCTAssertTrue(known.waitForExistence(timeout: 5))
        known.tap()
        let next = app.buttons["Continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertTrue(next.isEnabled, "Default goals should be valid")
        next.tap()
    }

    private func tipIsVisible(_ app: XCUIApplication) -> Bool {
        ["Tap the rings", "Focus on a macro", "Put MACROS on your Home Screen", "Tap the widget to log"].contains {
            app.staticTexts[$0].exists
        }
    }

    private func saveEvidence(_ app: XCUIApplication, _ name: String) throws {
        attach(app, name)
        guard let root = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] else { return }
        try FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
        try app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: root).appendingPathComponent("\(name).png"))
    }

    private func launchFresh(
        colorScheme: String? = nil, contentSize: String? = nil, allowsTips: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FRESH_INSTALL"] = "1"
        if allowsTips {
            app.launchEnvironment["MACROS_FIXTURE_SHOW_TIPS"] = "1"
            app.launchEnvironment["MACROS_FIXTURE_DASHBOARD_TIPS"] = "1"
        }
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launch()
        return app
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
