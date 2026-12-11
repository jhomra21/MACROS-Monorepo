import XCTest

/// Faster logging: one-tap repeat from Add Food with Undo, typed servings and grams, and search dead ends that offer
/// a manual entry or the camera. Every test runs on the in-memory demo dataset and a scripted search route.
final class LoggingSpeedUITests: XCTestCase {
    private let chicken = "Chicken and rice bowl"

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 120 }
        set { super.executionTimeAllowance = newValue }
    }

    // MARK: One-tap repeat

    func testPlusLogsLastAmountAndTheLogStays() {
        let app = launch()
        let before = todayCount(of: chicken, in: app)
        app.buttons["Add Food"].tap()
        let plus = app.buttons["repeat-log-\(chicken)"].firstMatch
        XCTAssertTrue(plus.waitForExistence(timeout: 10), "Plus missing on a recent row")
        attach(app, name: "add-food-plus")
        plus.tap()
        let banner = app.staticTexts["repeat-log-banner"]
        XCTAssertTrue(banner.waitForExistence(timeout: 5), "Undo banner missing")
        XCTAssertEqual(banner.label, "Logged \(chicken), 1 serving")
        attach(app, name: "banner")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(todayCount(of: chicken, in: app), before + 1, "The repeat should land on Today")
    }

    func testUndoRemovesTheLoggedEntry() {
        let app = launch()
        let before = todayCount(of: chicken, in: app)
        app.buttons["Add Food"].tap()
        app.buttons["repeat-log-\(chicken)"].firstMatch.tap()
        XCTAssertTrue(app.buttons["repeat-log-undo"].waitForExistence(timeout: 5))
        app.buttons["repeat-log-undo"].tap()
        XCTAssertTrue(app.buttons["repeat-log-undo"].waitForNonExistence(timeout: 5), "Banner should leave after Undo")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(todayCount(of: chicken, in: app), before, "Undo should remove the entry")
    }

    func testBannerLeavesAfterFiveSecondsAndKeepsTheEntry() {
        let app = launch()
        let before = todayCount(of: chicken, in: app)
        app.buttons["Add Food"].tap()
        app.buttons["repeat-log-\(chicken)"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["repeat-log-banner"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["repeat-log-banner"].waitForNonExistence(timeout: 9), "Banner should fade by itself")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(todayCount(of: chicken, in: app), before + 1)
    }

    func testLongPressOnRowLogsLastAmount() {
        let app = launch()
        app.buttons["Add Food"].tap()
        rowPoint(of: chicken, in: app).press(forDuration: 1.0)
        XCTAssertTrue(app.staticTexts["repeat-log-banner"].waitForExistence(timeout: 5), "Long press did not log")
        XCTAssertFalse(app.buttons["Log Food"].exists, "Long press should not also open the editor")
    }

    func testTapStillOpensLogFood() {
        let app = launch()
        app.buttons["Add Food"].tap()
        rowPoint(of: chicken, in: app).tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["repeat-log-banner"].exists)
    }

    // MARK: Typed quantity

    func testTypedServingsThenStepperThenGramsKeepsMath() {
        let app = launch()
        openLogFood(for: chicken, in: app)
        let field = amountField(in: app)
        field.tap()
        field.typeText("2.5")
        XCTAssertTrue(app.buttons["Log Food"].isEnabled)
        attach(app, name: "typing-servings")
        dismissKeyboard(app)
        XCTAssertEqual(field.value as? String, "2.5")

        app.steppers.firstMatch.buttons.element(boundBy: 1).tap()
        XCTAssertEqual(field.value as? String, "2.75", "Stepping continues from the typed amount")

        app.buttons["Grams"].tap()
        XCTAssertEqual(field.value as? String, "1100", "2.75 servings of 400 g")
        field.tap()
        field.typeText("200")
        dismissKeyboard(app)
        XCTAssertEqual(field.value as? String, "200")
        attach(app, name: "typed-grams")

        app.buttons["Servings"].tap()
        XCTAssertEqual(field.value as? String, "0.5", "200 g of a 400 g serving is half a serving")

        // The log itself carries the typed amount: 200 g of a 600 kcal, 400 g bowl.
        app.buttons["Log Food"].tap()
        let logged = app.buttons.matching(
            NSPredicate(format: "label CONTAINS 'Chicken and rice bowl' AND label CONTAINS '300 calories'")
        ).firstMatch
        XCTAssertTrue(logged.waitForExistence(timeout: 15), "Today should show the 300 calorie entry")
    }

    func testInvalidAmountIsRefusedAndExplained() {
        let app = launch()
        openLogFood(for: chicken, in: app)
        let field = amountField(in: app)
        field.tap()
        field.typeText("0")
        XCTAssertFalse(app.buttons["Log Food"].isEnabled, "Log must wait for a valid amount")
        dismissKeyboard(app)
        XCTAssertEqual(field.value as? String, "1", "An invalid amount gives the last good one back")
        let error = app.staticTexts["quantity-amount-error"]
        XCTAssertTrue(error.waitForExistence(timeout: 3))
        XCTAssertEqual(error.label, "Enter at least 0.01 servings.")
        XCTAssertTrue(app.buttons["Log Food"].isEnabled)
        attach(app, name: "invalid-amount")

        field.tap()
        field.typeText("5000")
        dismissKeyboard(app)
        XCTAssertEqual(error.label, "Enter 1,000 servings or less.")
        XCTAssertEqual(field.value as? String, "1")

        field.tap()
        XCTAssertFalse(error.exists, "The message goes when typing starts again")
        dismissKeyboard(app)
        XCTAssertEqual(field.value as? String, "1", "Tapping in and out changes nothing")
    }

    func testCameraCardAcceptsTypedServings() {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] =
            URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/oat-crunch-nutrition-label.png").path
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        app.buttons["Photograph nutrition label"].tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 25), "Label result did not appear")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '190 kcal'")).firstMatch.exists)
        attach(app, name: "camera-card-one-serving")

        let field = amountField(in: app)
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Servings value on the camera card is not editable")
        field.tap()
        field.typeText("3")
        attach(app, name: "camera-card-typing")
        app.staticTexts["Servings"].firstMatch.tap()
        XCTAssertEqual(field.value as? String, "3")
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS '570 kcal'")).firstMatch.waitForExistence(timeout: 5),
            "Three servings of 190 kcal is 570 kcal")
        attach(app, name: "camera-card-typed")

        app.steppers.firstMatch.buttons.element(boundBy: 1).tap()
        XCTAssertEqual(field.value as? String, "3.25", "Stepping continues from the typed amount")
    }

    // MARK: Search dead ends

    func testNoResultsOffersManualEntryPrefilledAndVolumeOnlyNeedsGramsFirst() {
        let app = launch(emptySearch: true)
        app.buttons["Add Food"].tap()
        search(app, "zzq blorp")
        XCTAssertTrue(app.staticTexts["No results found."].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["search-scan-instead"].exists)
        attach(app, name: "no-results")
        app.buttons["search-enter-manually"].tap()

        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5), "Manual entry did not open")
        XCTAssertEqual(name.value as? String, "zzq blorp", "The search words carry over as the name")
        attach(app, name: "manual-prefilled")

        let calories = app.textFields["Calories"]
        if calories.exists {
            calories.tap()
            calories.typeText("120")
        }
        dismissKeyboard(app)
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))

        // A volume-only serving has no grams to scale, so Grams stays closed until the user supplies them.
        app.swipeUp()
        XCTAssertTrue(
            app.staticTexts["Add grams per serving to enable gram-based logging."].waitForExistence(timeout: 5))
        app.buttons["Grams"].tap()
        XCTAssertTrue(app.buttons["Servings"].isSelected, "Grams must stay closed without grams per serving")
        let field = amountField(in: app)
        field.tap()
        field.typeText("1.5")
        dismissKeyboard(app)
        XCTAssertEqual(field.value as? String, "1.5")
        attach(app, name: "volume-only-servings")
    }

    func testScanInsteadOpensTheCamera() {
        let app = launch(emptySearch: true)
        app.buttons["Add Food"].tap()
        search(app, "zzq blorp")
        XCTAssertTrue(app.buttons["search-scan-instead"].waitForExistence(timeout: 15))
        app.buttons["search-scan-instead"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10), "Camera did not open")
    }

    // MARK: Screenshots

    func testCaptureScreenshots() {
        for (suffix, scheme, size) in [
            ("light", "light", nil), ("dark", "dark", nil),
            ("accessibility", "dark", "UICTContentSizeCategoryAccessibilityXXXL")
        ] as [(String, String, String?)] {
            let app = launch(colorScheme: scheme, contentSize: size)
            app.buttons["Add Food"].tap()
            let plus = app.buttons.matching(
                NSPredicate(format: "identifier BEGINSWITH 'repeat-log-' AND identifier != 'repeat-log-undo'")
            ).firstMatch
            XCTAssertTrue(plus.waitForExistence(timeout: 10), "Plus missing (\(suffix))")
            plus.tap()
            XCTAssertTrue(
                app.descendants(matching: .any)["repeat-log-banner"].waitForExistence(timeout: 5), "Banner missing (\(suffix))")
            attach(app, name: "add-food-banner-\(suffix)")
            app.buttons["repeat-log-undo"].tap()
            app.staticTexts["Almonds"].firstMatch.tap()
            let field = amountField(in: app)
            XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
            // The Form builds rows lazily, so at the largest text size the quantity rows exist only once scrolled to.
            let logButton = app.buttons["Log Food"]
            for _ in 0..<6 where !field.exists || field.frame.maxY > logButton.frame.minY - 8 { app.swipeUp() }
            XCTAssertTrue(field.exists, "Amount field missing (\(suffix))")
            attach(app, name: "log-food-quantity-\(suffix)")
            field.tap()
            field.typeText("0")
            dismissKeyboard(app)
            attach(app, name: "log-food-invalid-\(suffix)")
            app.terminate()
        }
    }

    // MARK: Helpers

    private func launch(
        emptySearch: Bool = false, colorScheme: String? = nil, contentSize: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        if emptySearch {
            // Only the word "spread" matches the scripted route, so any other search finds nothing.
            let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = "1"
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] = "/tmp/macros-logging-speed-ui/\(UUID().uuidString)"
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func search(_ app: XCUIApplication, _ query: String) {
        let field = app.searchFields["Search foods"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Search field missing")
        field.tap()
        field.typeText(query + "\n")
    }

    private func openLogFood(for food: String, in app: XCUIApplication) {
        app.buttons["Add Food"].tap()
        rowPoint(of: food, in: app).tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
    }

    /// Today's list sits under the sheet with the same labels, so a row in the sheet is found by its plus button's height.
    private func rowPoint(of food: String, in app: XCUIApplication) -> XCUICoordinate {
        let plus = app.buttons["repeat-log-\(food)"].firstMatch
        XCTAssertTrue(plus.waitForExistence(timeout: 10), "\(food) missing in Add Food")
        return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 120, dy: plus.frame.midY))
    }

    private func amountField(in app: XCUIApplication) -> XCUIElement {
        app.textFields["quantity-amount-field"]
    }

    private func dismissKeyboard(_ app: XCUIApplication) {
        let title = app.navigationBars.firstMatch
        if title.exists { title.tap() }
    }

    private func todayCount(of name: String, in app: XCUIApplication) -> Int {
        _ = app.staticTexts[name].firstMatch.waitForExistence(timeout: 10)
        return app.staticTexts.matching(identifier: name).count
    }

    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
