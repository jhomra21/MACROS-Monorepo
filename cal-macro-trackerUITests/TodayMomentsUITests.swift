import XCTest

/// Today's daily loop: the "left today" ring readout, the single moment card, and the empty-state suggestions.
/// Every scenario starts from a DEBUG-only fixture and goes through the real screens.
final class TodayMomentsUITests: XCTestCase {
    private static let accessibilityXXXL = "UICTContentSizeCategoryAccessibilityXXXL"

    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: Left today

    func testRingCenterTogglesBetweenEatenAndLeftAndKeepsTheChoice() {
        var app = launch()
        let ring = ringButton(app)
        XCTAssertTrue(ring.label.contains("1310 calories, 890 calories left"), ring.label)
        attach(app, "left-today-eaten-light")

        let toggle = app.buttons["ring-center-toggle"]
        XCTAssertEqual(toggle.label, "Show calories left")
        toggle.tap()
        XCTAssertTrue(app.buttons["Show calories eaten"].waitForExistence(timeout: 3))
        XCTAssertTrue(
            app.staticTexts["890"].exists || ring.label.contains("890 calories left"), "Left value missing")
        XCTAssertTrue(
            app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Protein, ' AND label CONTAINS '55 grams left'"))
                .firstMatch.exists, "Macro legend did not switch to left")
        attach(app, "left-today-left-light")
        app.terminate()

        app = launch(extra: ["MACROS_FIXTURE_KEEP_MOMENTS": "1"])
        XCTAssertTrue(app.buttons["Show calories eaten"].waitForExistence(timeout: 10), "Choice was not kept")
        app.buttons["Show calories eaten"].tap()
        XCTAssertTrue(app.buttons["Show calories left"].waitForExistence(timeout: 3))
        app.terminate()

        app = launch(extra: ["MACROS_FIXTURE_COLOR_SCHEME": "dark", "MACROS_FIXTURE_KEEP_MOMENTS": "1"])
        app.buttons["ring-center-toggle"].tap()
        XCTAssertTrue(app.buttons["Show calories eaten"].waitForExistence(timeout: 3))
        attach(app, "left-today-left-dark")
    }

    func testLeftTodayFitsAtLargestTextSize() {
        let app = launch(contentSize: Self.accessibilityXXXL)
        app.buttons["ring-center-toggle"].tap()
        XCTAssertTrue(app.buttons["Show calories eaten"].waitForExistence(timeout: 3))
        attach(app, "left-today-ax5-top")
        let ring = ringButton(app)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(ring.frame.insetBy(dx: 1, dy: 1)) || ring.isHittable)
        scrollUp(app)
        attach(app, "left-today-ax5-legend")
    }

    func testOverGoalShowsPlusOverAndSpokenOver() {
        let app = launch(extra: ["MACROS_FIXTURE_OVER_GOAL": "1"])
        XCTAssertTrue(ringButton(app).label.contains("calories over goal"), ringButton(app).label)
        app.buttons["ring-center-toggle"].tap()
        XCTAssertTrue(app.buttons["Show calories eaten"].waitForExistence(timeout: 3))
        attach(app, "left-today-over")
    }

    // MARK: Empty state

    func testEmptyTodayNamesBothButtonsAndOffersRecentFoods() {
        let app = launch(extra: ["MACROS_FIXTURE_EMPTY_TODAY": "1"])
        XCTAssertTrue(
            app.staticTexts["Tap Add Food to search, or Camera to scan. Your first food starts the day."].waitForExistence(timeout: 10))
        let suggestions = app.descendants(matching: .any)["today-empty-suggestions"]
        XCTAssertTrue(suggestions.waitForExistence(timeout: 5), "Suggestions missing")
        let pills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log '"))
        XCTAssertTrue((2...3).contains(pills.count), "Expected 2 or 3 pills, got \(pills.count)")
        XCTAssertTrue(pills.firstMatch.isHittable, "Pills are covered by the bottom bar")
        attach(app, "empty-today-light")
        let first = pills.firstMatch
        let name = String(first.label.dropFirst(4))
        first.tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 5), "Log Food did not open")
        XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: 5) || app.textFields[name].exists)
        attach(app, "empty-today-prefilled-log-food")
    }

    func testEmptyTodayOnFreshInstallOffersCommonFoodsAndDarkAndLargeText() {
        var app = launch(extra: ["MACROS_FIXTURE_FIRST_LOG": "1", "MACROS_FIXTURE_COLOR_SCHEME": "dark"])
        XCTAssertTrue(app.descendants(matching: .any)["today-empty-suggestions"].waitForExistence(timeout: 10))
        attach(app, "empty-fresh-dark")
        app.terminate()
        app = launch(extra: ["MACROS_FIXTURE_FIRST_LOG": "1"], contentSize: Self.accessibilityXXXL)
        let suggestions = app.descendants(matching: .any)["today-empty-suggestions"]
        for _ in 0..<3 where !suggestions.exists {
            scrollUp(app)
            _ = suggestions.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(suggestions.exists, "Suggestions not reachable at the largest text size")
        attach(app, "empty-fresh-ax5")
    }

    // MARK: Moments

    func testFirstFoodEverShowsTheFirstFoodCardAndHowStreaksWork() {
        let app = launch(extra: ["MACROS_FIXTURE_FIRST_LOG": "1"])
        let pill = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log '")).firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Your first food is in."].exists)
        pill.tap()
        app.buttons["Log Food"].tap()

        XCTAssertTrue(app.staticTexts["Your first food is in."].waitForExistence(timeout: 10), "First food card missing")
        XCTAssertTrue(app.staticTexts["That is day 1. Log tomorrow to start your streak."].exists)
        attach(app, "first-food-light")

        app.buttons["today-moment-how-streaks-work"].tap()
        XCTAssertTrue(app.staticTexts["Log to keep it going"].waitForExistence(timeout: 5))
        attach(app, "how-streaks-work")
        app.buttons["Done"].tap()

        app.buttons["today-moment-dismiss"].tap()
        XCTAssertTrue(app.staticTexts["Your first food is in."].waitForNonExistence(timeout: 3), "Card did not dismiss")
        sleep(3)
        XCTAssertFalse(app.staticTexts["Your first food is in."].exists, "Card came back")
    }

    func testMomentWaitsWhileAnotherDayIsShownAndComesBackOnToday() {
        let app = launch(extra: ["MACROS_FIXTURE_STREAK_DAYS": "1"])
        let card = app.staticTexts["Your first food is in."]
        app.windows.firstMatch.swipeRight()
        let back = app.buttons["Return to today"]
        XCTAssertTrue(back.waitForExistence(timeout: 5), "The swipe did not open another day")
        sleep(4)
        XCTAssertFalse(card.exists, "A moment must not show for another day")

        back.tap()
        XCTAssertFalse(card.exists, "The moment was prepared while another day was shown, so it appeared with no wait")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "The moment was lost instead of waiting for Today")
        attach(app, "moment-after-returning-to-today")
    }

    func testFirstFoodCardInDarkAndLargeText() {
        var app = launch(extra: ["MACROS_FIXTURE_STREAK_DAYS": "1", "MACROS_FIXTURE_COLOR_SCHEME": "dark"])
        XCTAssertTrue(app.staticTexts["Your first food is in."].waitForExistence(timeout: 10))
        attach(app, "first-food-dark")
        app.terminate()
        app = launch(extra: ["MACROS_FIXTURE_STREAK_DAYS": "1"], contentSize: Self.accessibilityXXXL)
        XCTAssertTrue(app.staticTexts["Your first food is in."].waitForExistence(timeout: 10))
        scrollUp(app)
        attach(app, "first-food-ax5")
    }

    func testStreakNotesOnDaysThreeAndFiveOnly() {
        for (days, line) in [(3, "Nice rhythm. 4 days to Bronze."), (5, "Nice rhythm. 2 days to Bronze.")] {
            let app = launch(extra: ["MACROS_FIXTURE_STREAK_DAYS": "\(days)"])
            XCTAssertTrue(app.staticTexts["\(days) days in a row."].waitForExistence(timeout: 10), "Day \(days) note missing")
            XCTAssertTrue(app.staticTexts[line].exists, line)
            attach(app, "streak-note-day-\(days)")
            app.terminate()
        }
        let four = launch(extra: ["MACROS_FIXTURE_STREAK_DAYS": "4"])
        XCTAssertTrue(ringButton(four).waitForExistence(timeout: 10))
        sleep(3)
        XCTAssertFalse(four.buttons["today-moment-dismiss"].exists, "Day 4 should have no note")
    }

    func testWelcomeBackNamesTheBestStreak() {
        let app = launch(extra: ["MACROS_FIXTURE_BROKEN_STREAK": "1"])
        XCTAssertTrue(app.staticTexts["Welcome back."].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Your best is 7 days. Today is day 1."].exists)
        attach(app, "welcome-back-light")
    }

    func testMondayRecapShowsLastWeekOnceAndDismisses() {
        let app = launch(extra: ["MACROS_FIXTURE_MONDAY_RECAP": "1"])
        XCTAssertTrue(app.staticTexts["Last week"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["You logged 7 of 7 days."].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Average '")).firstMatch.exists)
        attach(app, "weekly-recap-light")
        app.buttons["today-moment-dismiss"].tap()
        XCTAssertTrue(app.staticTexts["Last week"].waitForNonExistence(timeout: 3))
    }

    func testWeeklyRecapInDarkAndLargeText() {
        var app = launch(extra: ["MACROS_FIXTURE_MONDAY_RECAP": "1", "MACROS_FIXTURE_COLOR_SCHEME": "dark"])
        XCTAssertTrue(app.staticTexts["Last week"].waitForExistence(timeout: 10))
        attach(app, "weekly-recap-dark")
        app.terminate()
        app = launch(extra: ["MACROS_FIXTURE_MONDAY_RECAP": "1"], contentSize: Self.accessibilityXXXL)
        XCTAssertTrue(app.staticTexts["Last week"].waitForExistence(timeout: 10))
        scrollUp(app)
        attach(app, "weekly-recap-ax5")
    }

    func testReachingTheProteinGoalShowsOneNoteAndNeverForCalories() {
        let app = launch(extra: ["MACROS_FIXTURE_RING_MULTIPLES": "0.7,0.3,0.3"])
        XCTAssertTrue(ringButton(app).waitForExistence(timeout: 10))
        sleep(2)
        XCTAssertFalse(app.buttons["today-moment-dismiss"].exists, "A note showed before any goal was reached")
        logChickenBowl(in: app)
        XCTAssertTrue(app.staticTexts["Protein goal reached."].waitForExistence(timeout: 10), "Protein note missing")
        XCTAssertFalse(app.staticTexts["A balanced day."].exists)
        attach(app, "protein-goal-light")
    }

    func testAllThreeMacrosInRangeShowsABalancedDayNote() {
        let app = launch(extra: ["MACROS_FIXTURE_RING_MULTIPLES": "0.7,0.7,0.8", "MACROS_FIXTURE_COLOR_SCHEME": "dark"])
        XCTAssertTrue(ringButton(app).waitForExistence(timeout: 10))
        logChickenBowl(in: app)
        XCTAssertTrue(app.staticTexts["A balanced day."].waitForExistence(timeout: 10), "Balanced note missing")
        sleep(3)
        XCTAssertFalse(app.staticTexts["Protein goal reached."].exists, "Protein note repeated after balanced day")
        attach(app, "balanced-day-dark")
    }

    func testGoalAlreadyMetAtLaunchIsNotCelebrated() {
        let app = launch(extra: ["MACROS_FIXTURE_RING_MULTIPLES": "1.0,1.0,1.0"])
        XCTAssertTrue(ringButton(app).waitForExistence(timeout: 10))
        sleep(3)
        XCTAssertFalse(app.buttons["today-moment-dismiss"].exists)
    }

    func testPlainTodayShowsNoMoment() {
        let app = launch()
        XCTAssertTrue(ringButton(app).waitForExistence(timeout: 10))
        sleep(3)
        XCTAssertFalse(app.buttons["today-moment-dismiss"].exists)
        attach(app, "today-no-moment-light")
    }

    // MARK: Helpers

    private func logChickenBowl(in app: XCUIApplication) {
        app.buttons["Add Food"].tap()
        let search = app.searchFields["Search foods"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Chicken and rice")
        let row = app.staticTexts["Chicken and rice bowl"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        app.buttons["Log Food"].tap()
    }

    /// Drags from the right edge so the gesture never starts on a button inside a card.
    private func scrollUp(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.7))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.25)))
    }

    private func ringButton(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'nutrition details'")).firstMatch
    }

    private func launch(extra: [String: String] = [:], contentSize: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        for (key, value) in extra { app.launchEnvironment[key] = value }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launch()
        XCTAssertTrue(ringButton(app).waitForExistence(timeout: 30), "Today did not load")
        return app
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
