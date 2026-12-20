import XCTest

/// First launch to first logged food, through the real onboarding and the log-first tutorial.
final class FirstRunUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testFirstFoodLoggedWithinFirstMinute() throws {
        // The calculated path has seven question pages before the reveal; XCUITest spends about a second per lookup.
        executionTimeAllowance = 90
        let started = Date()
        let app = launchFresh()

        walkCalculatedPathToReveal(app)
        attach(app, "1-reveal")
        app.buttons["Looks good"].tap()
        XCTAssertTrue(app.staticTexts["Try Pro free for 7 days"].waitForExistence(timeout: 5))
        app.buttons["Not now"].tap()
        skipHeardAbout(app)

        XCTAssertTrue(app.staticTexts["Celebration sounds"].waitForExistence(timeout: 5))
        let toggle = app.switches["onboarding.sounds.toggle"]
        XCTAssertTrue(toggle.exists)
        XCTAssertEqual(toggle.value as? String, "0", "Sounds must start off")
        attach(app, "2-sounds-off")
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["Reminders"].waitForExistence(timeout: 5))
        attach(app, "3-reminders")
        app.buttons["Not now"].tap()

        XCTAssertTrue(app.staticTexts["Add the widget"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Step 3. Choose MACROS."].exists, "Guide steps missing")
        attach(app, "3b-home-screen-guide")
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.staticTexts["You're all set"].waitForExistence(timeout: 5))
        attach(app, "3c-finish")
        app.buttons["Start"].tap()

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
        XCTAssertLessThan(elapsed, 75, "First log took \(elapsed) s")
    }

    /// Fresh install with every Today tip allowed: the first food ends the tutorial, the first-food card shows alone,
    /// and no tip appears on top of it, while it is up or after it is dismissed.
    func testFirstFoodCardAfterTutorialNeverSharesTheScreenWithATip() throws {
        let app = launchFresh(allowsTips: true)
        walkGoalsKnownNumbers(app)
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

    func testPoundUsersSeeRoundedPounds() throws {
        let app = launchFresh(extraArguments: ["-weightUnit", "pounds"])
        startOnboarding(app)
        app.buttons["onboarding.goal.lose"].tap()
        tapContinue(app)

        XCTAssertTrue(app.staticTexts["How fast?"].waitForExistence(timeout: 5))
        for (index, label) in ["0.5 lb/week", "1 lb/week", "1.5 lb/week"].enumerated() {
            let card = app.buttons["onboarding.pace.\(index)"]
            XCTAssertTrue(card.waitForExistence(timeout: 5))
            XCTAssertTrue(card.label.contains(label), "\(card.label) should contain \(label)")
        }
        XCTAssertTrue(app.buttons["onboarding.pace.1"].isSelected, "1 lb/week is the recommended default")
        try saveEvidence(app, "pace-lb")
    }

    func testProTrialCanBeSkippedAfterGoalReveal() {
        let app = launchFresh()
        walkCalculatedPathToReveal(app)
        app.buttons["Looks good"].tap()

        XCTAssertTrue(app.staticTexts["Try Pro free for 7 days"].waitForExistence(timeout: 5))
        let notNow = app.buttons["onboarding.proTrial.notNow"]
        XCTAssertTrue(notNow.exists)
        notNow.tap()
        XCTAssertTrue(app.staticTexts["How did you hear about MACROS?"].waitForExistence(timeout: 5))
        skipHeardAbout(app)
        XCTAssertTrue(app.staticTexts["Celebration sounds"].waitForExistence(timeout: 5))
    }

    /// The question is optional: Continue waits for a pick, a pick selects one card, and Skip moves on without one.
    func testHeardAboutQuestionIsOptionalAndSingleChoice() {
        let app = launchFresh()
        walkGoalsKnownNumbersToHeardAbout(app)
        let tiktok = app.buttons["onboarding.heardAbout.tiktok"]
        XCTAssertTrue(tiktok.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue"].isEnabled, "Continue needs a pick; Skip is the way past")
        XCTAssertEqual(app.buttons.matching(identifier: "onboarding.heardAbout.skip").count, 1)
        tiktok.tap()
        XCTAssertTrue(tiktok.isSelected)
        app.buttons["onboarding.heardAbout.friend"].tap()
        XCTAssertTrue(app.buttons["onboarding.heardAbout.friend"].isSelected)
        XCTAssertFalse(tiktok.isSelected, "One answer at a time")
        tapContinue(app)
        XCTAssertTrue(app.staticTexts["Celebration sounds"].waitForExistence(timeout: 5))
    }

    func testSoundsOptInAndSkippingTheTutorial() {
        let app = launchFresh()
        walkGoalsKnownNumbers(app)
        let toggle = app.switches["onboarding.sounds.toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        attach(app, "sounds-on")
        app.buttons["Continue"].tap()
        app.buttons["Not now"].tap()
        XCTAssertTrue(app.staticTexts["Add the widget"].waitForExistence(timeout: 5))
        app.buttons["Not now"].tap()
        startFromFinishPage(app)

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
        let titles = ["Celebration sounds", "Reminders", "Add the widget", "You're all set"]
        for title in titles {
            XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5), title)
            XCTAssertFalse(app.staticTexts["Build a streak"].exists)
            XCTAssertFalse(app.staticTexts["MACROS Pro"].exists)
            if title == titles.last { break }
            app.buttons[title == "Reminders" ? "Not now" : "Continue"].tap()
        }
    }

    func testCaptureScreenshotsLight() throws { try captureScreenshots(name: "light", scheme: nil, size: nil) }

    func testCaptureScreenshotsDark() throws { try captureScreenshots(name: "dark", scheme: "dark", size: nil) }

    func testCaptureScreenshotsLargestText() throws {
        try captureScreenshots(name: "ax", scheme: nil, size: "UICTContentSizeCategoryAccessibilityXXXL")
    }

    /// One full onboarding walk; each appearance is its own test so none outgrows the time allowance.
    private func captureScreenshots(name: String, scheme: String?, size: String?) throws {
        executionTimeAllowance = 90
        do {
            let app = launchFresh(colorScheme: scheme, contentSize: size)
            walkCalculatedPathToReveal(app)
            Thread.sleep(forTimeInterval: 2.0)
            attach(app, "reveal-\(name)")
            app.buttons["Looks good"].tap()
            XCTAssertTrue(app.staticTexts["Try Pro free for 7 days"].waitForExistence(timeout: 5))
            try saveEvidence(app, "pro-trial-\(name)")
            app.buttons["Not now"].tap()
            XCTAssertTrue(app.staticTexts["How did you hear about MACROS?"].waitForExistence(timeout: 5))
            try saveEvidence(app, "heard-about-\(name)")
            skipHeardAbout(app)
            XCTAssertTrue(app.staticTexts["Celebration sounds"].waitForExistence(timeout: 5))
            attach(app, "sounds-\(name)")
            app.buttons["Continue"].tap()
            XCTAssertTrue(app.staticTexts["Reminders"].waitForExistence(timeout: 5))
            attach(app, "reminders-\(name)")
            app.buttons["Not now"].tap()
            XCTAssertTrue(app.staticTexts["Add the widget"].waitForExistence(timeout: 5))
            attach(app, "home-screen-guide-\(name)")
            app.buttons["Continue"].tap()
            XCTAssertTrue(app.staticTexts["You're all set"].waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 0.5)
            attach(app, "finish-\(name)")
            app.buttons["Start"].tap()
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

    /// The widget guide, then the finish page.
    private func finishHomeScreenPage(_ app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["Add the widget"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
        startFromFinishPage(app)
    }

    /// The caption is one combined accessibility element, so it is found by identifier.
    private func tutorialCaption(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["tutorial.caption"]
    }

    private func tapContinue(_ app: XCUIApplication) {
        let next = app.buttons["Continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(next.isEnabled, "Continue should be enabled")
        next.tap()
    }

    private func startOnboarding(_ app: XCUIApplication) {
        let start = app.buttons["Get Started"]
        XCTAssertTrue(start.waitForExistence(timeout: 20), app.debugDescription)
        start.tap()
        XCTAssertTrue(app.staticTexts["What's your goal?"].waitForExistence(timeout: 5))
    }

    /// Welcome to the Celebration sounds page through "I know my numbers", skipping the optional source question.
    private func walkGoalsKnownNumbers(_ app: XCUIApplication) {
        walkGoalsKnownNumbersToHeardAbout(app)
        skipHeardAbout(app)
    }

    /// The optional source question comes right after the Pro trial page, or the macros page on this path.
    private func skipHeardAbout(_ app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["How did you hear about MACROS?"].waitForExistence(timeout: 5), app.debugDescription)
        app.buttons["onboarding.heardAbout.skip"].tap()
    }

    /// Welcome to the source question through "I know my numbers": calories, then macros.
    private func walkGoalsKnownNumbersToHeardAbout(_ app: XCUIApplication) {
        startOnboarding(app)
        let known = app.buttons["onboarding.knowNumbers"]
        XCTAssertTrue(known.waitForExistence(timeout: 5))
        known.tap()
        XCTAssertTrue(app.staticTexts["Daily calories"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["onboarding.manual.calories"].waitForExistence(timeout: 5))
        tapContinue(app)
        XCTAssertTrue(app.staticTexts["Your macros"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["onboarding.manual.protein"].exists, "Macro rows missing")
        tapContinue(app)
        XCTAssertTrue(app.staticTexts["How did you hear about MACROS?"].waitForExistence(timeout: 5))
    }

    /// Welcome to the target reveal, one question per page, with the default answers and a weight loss goal.
    private func walkCalculatedPathToReveal(_ app: XCUIApplication) {
        startOnboarding(app)
        let lose = app.buttons["onboarding.goal.lose"]
        XCTAssertTrue(lose.waitForExistence(timeout: 5))
        lose.tap()
        XCTAssertTrue(lose.isSelected, "The tapped goal card should be selected")
        tapContinue(app)

        XCTAssertTrue(app.staticTexts["How fast?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Step 2 of 10"].exists, "Progress bar missing")
        tapContinue(app)

        for title in ["About you", "How tall are you?", "How much do you weigh?", "How active are you?"] {
            XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5), title)
            tapContinue(app)
        }

        let calories = app.descendants(matching: .any)["onboarding.reveal.calories"]
        XCTAssertTrue(calories.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.buttons["Looks good"].exists)
    }

    private func startFromFinishPage(_ app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["You're all set"].waitForExistence(timeout: 5))
        app.buttons["Start"].tap()
    }

    private func tipIsVisible(_ app: XCUIApplication) -> Bool {
        ["Tap the rings", "Focus on a macro", "Put MACROS on your Home Screen", "Tap the widget to log food"].contains {
            app.staticTexts[$0].exists
        }
    }

    private func saveEvidence(_ app: XCUIApplication, _ name: String) throws {
        attach(app, name)
        guard let root = ProcessInfo.processInfo.environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"]
            ?? ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"]
        else { return }
        try FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
        try app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: root).appendingPathComponent("\(name).png"))
    }

    private func launchFresh(
        colorScheme: String? = nil, contentSize: String? = nil, allowsTips: Bool = false,
        extraArguments: [String] = []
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
        app.launchArguments += extraArguments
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
