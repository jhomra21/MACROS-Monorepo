import XCTest

/// Drives the real logging screens against the DEBUG fixture and shows when the system review prompt appears.
/// The AppReview log lines (`log show --predicate 'category == "AppReview"'`) are the other half of the evidence.
/// Launch arguments shadow the stored prompt keys, so each launch starts from the value the scenario names.
final class ReviewPromptUITests: XCTestCase {
    private var evidenceDirectory: URL {
        let path = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] ?? ProcessInfo.processInfo.environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"]
        return URL(fileURLWithPath: path ?? NSTemporaryDirectory(), isDirectory: true)
    }

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 120 }
        set { super.executionTimeAllowance = newValue }
    }

    /// (a) The log that completes the goal asks after two idle seconds. (b) A later log the same day does not.
    func testGoalCompletingLogAsksOnceAndLaterLogDoesNot() {
        let app = launch()
        logChickenBowl(in: app)
        settle(app, "a-1-log-below-goal")
        logChickenBowl(in: app)
        shoot("a-2-goal-log-just-logged")
        // The protein goal card is up; the request waits for it to leave, then for its own idle seconds.
        XCTAssertTrue(app.buttons["today-moment-dismiss"].waitForExistence(timeout: 10), "Goal card missing")
        sleep(4)
        XCTAssertFalse(app.buttons["Not Now"].exists, "Prompt landed on top of the goal card")
        app.buttons["today-moment-dismiss"].tap()
        XCTAssertTrue(app.buttons["Not Now"].waitForExistence(timeout: 20), "Prompt missing after goal log")
        shoot("a-3-prompt-after-idle")
        dismissPrompt(app)
        logChickenBowl(in: app)
        sleep(5)
        shoot("b-1-later-log-no-prompt")
    }

    /// (c) A goal log on a day whose minor version was already asked does not ask.
    func testGoalLogWithSlotAlreadyUsedDoesNotAsk() {
        let app = launch(prompted: "1.4.1")
        logChickenBowl(in: app)
        logChickenBowl(in: app)
        sleep(5)
        shoot("c-1-slot-used-no-prompt")
    }

    /// (d) A failed meal photo estimate earlier in the session turns requests off.
    func testMealPhotoErrorTurnsRequestsOffForTheSession() {
        let app = launch(extraArguments: ["-MealPhotoMockResponse", "error", "-MealPhotoMockDelayMilliseconds", "300"])
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        let more = app.buttons["More camera options"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        app.buttons["Choose a Photo"].tap()
        let failed = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "didn't work")).firstMatch
        XCTAssertTrue(failed.waitForExistence(timeout: 15), "Photo estimate error missing")
        shoot("d-1-photo-error")
        app.buttons["Close camera"].firstMatch.tap()
        // Closing the camera returns to the Add Food sheet, which is still open.
        logChickenBowl(in: app, sheetIsOpen: true)
        sleep(3)
        logChickenBowl(in: app)
        sleep(5)
        shoot("d-2-goal-log-after-error-no-prompt")
    }

    /// (e) Closing the 7-day celebration asks.
    func testClosingSevenDayCelebrationAsks() {
        let app = launch(
            extra: ["MACROS_FIXTURE_STREAK_DAYS": "7", "MACROS_FIXTURE_EMPTY_TODAY": "1"],
            celebratedBadgeDays: 0)
        logChickenBowl(in: app)
        let sheet = app.descendants(matching: .any).matching(identifier: "streak-milestone-sheet").firstMatch
        let appeared = sheet.waitForExistence(timeout: 15)
        shoot("e-0-after-log")
        XCTAssertTrue(appeared, "7-day sheet missing")
        shoot("e-1-celebration-open")
        sleep(4)
        shoot("e-2-no-prompt-while-sheet-open")
        app.buttons["Done"].tap()
        sleep(5)
        shoot("e-3-prompt-after-close")
        app.terminate()
        restoreCelebratedBadges()
    }

    /// Day complete on a 7-day badge day: the badge sheet first, then the card, then the review request.
    func testDayCompleteOnBadgeDayShowsSheetThenCardThenReviewRequest() {
        let app = launch(
            extra: ["MACROS_FIXTURE_STREAK_DAYS": "7", "MACROS_FIXTURE_RING_MULTIPLES": "0.7,0.3,0.3"], celebratedBadgeDays: 0)
        logChickenBowl(in: app)
        let sheet = app.descendants(matching: .any).matching(identifier: "streak-milestone-sheet").firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 15), "7-day sheet missing")
        XCTAssertFalse(app.staticTexts["Day complete."].exists, "The card landed on top of the badge sheet")
        shoot("f-1-badge-sheet-first")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Day complete."].waitForExistence(timeout: 10), "Card missing after the sheet")
        shoot("f-2-card-after-sheet")
        sleep(4)
        XCTAssertFalse(app.buttons["Not Now"].exists, "Prompt landed on top of the day-complete card")
        app.buttons["today-moment-dismiss"].tap()
        XCTAssertTrue(app.buttons["Not Now"].waitForExistence(timeout: 20), "Prompt missing after the card left")
        shoot("f-3-prompt-after-card")
        app.terminate()
        restoreCelebratedBadges()
    }

    /// The scenario above leaves "7 days celebrated" in the simulator's defaults, which would raise the 30-day sheet over
    /// Today in the next test class. Celebrating the demo history's badge once more puts the stored value back to its high mark.
    private func restoreCelebratedBadges() {
        let app = launch(celebratedBadgeDays: 0)
        logChickenBowl(in: app)
        let sheet = app.descendants(matching: .any).matching(identifier: "streak-milestone-sheet").firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 15), "Demo history badge sheet missing")
        app.buttons["Done"].tap()
        sleep(1)
    }

    private func logChickenBowl(in app: XCUIApplication, sheetIsOpen: Bool = false) {
        if !sheetIsOpen { app.buttons["Add Food"].tap() }
        let search = app.searchFields["Search foods and meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Chicken and rice")
        let row = app.buttons["food-row-Chicken and rice bowl"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        app.buttons["Log Food"].tap()
    }

    private func settle(_ app: XCUIApplication, _ name: String) {
        sleep(4)
        shoot(name)
    }

    private func dismissPrompt(_ app: XCUIApplication) {
        let notNow = app.buttons["Not Now"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 5), "Review prompt missing")
        notNow.tap()
        XCTAssertTrue(notNow.waitForNonExistence(timeout: 5))
    }

    private func shoot(_ name: String) {
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "\(name).png"))
    }

    private func launch(
        prompted: String = "", extra: [String: String] = [:], extraArguments: [String] = [], celebratedBadgeDays: Int = 999
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_REVIEW_PROMPT"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = "0"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = photoPath()
        // A scripted search answer, so the simulator's missing network is not itself a search error.
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = fixtures.appending(path: "search.json").path
        for (key, value) in extra { app.launchEnvironment[key] = value }
        // The demo history earns long-streak badges; marking them celebrated keeps their sheet off Today
        // except in the scenario about the 7-day sheet.
        app.launchArguments +=
            ["-reviewPromptedAppVersion", prompted, "-reviewLastRequestedAt", "0", "-streakCelebratedBadgeDays", String(celebratedBadgeDays)]
            + extraArguments
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Today did not load")
        return app
    }

    private func photoPath() -> String {
        let source = Bundle(for: Self.self).url(forResource: "meal-plate", withExtension: "jpg")!
        let destination = FileManager.default.temporaryDirectory.appending(path: "review-prompt-meal-plate.jpg")
        try? FileManager.default.removeItem(at: destination)
        try! FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }
}
