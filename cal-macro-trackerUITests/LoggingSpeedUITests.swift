import XCTest

/// Faster logging: swipe and context-menu repeat from Add Food with Undo, typed servings and grams, and search dead ends that offer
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

    func testSwipeRightRevealsLogAgainAndTheLogStays() {
        let app = launch()
        let before = todayItemCount(in: app)
        app.buttons["Add Food"].tap()
        let row = foodRow(chicken, in: app)
        revealLeadingSwipeAction(on: row)
        let action = app.buttons["Log Again"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5), "Log Again swipe action missing")
        attach(app, name: "add-food-swipe-action")
        action.tap()
        let banner = app.staticTexts["repeat-log-banner"]
        XCTAssertTrue(banner.waitForExistence(timeout: 5), "Undo banner missing")
        XCTAssertEqual(banner.label, "Logged \(chicken), 1 serving")
        attach(app, name: "banner")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(todayItemCount(in: app), before + 1, "The repeat should land on Today")
    }

    func testFullSwipeLogsAndUndoRemovesTheEntry() {
        let app = launch()
        let before = todayItemCount(in: app)
        app.buttons["Add Food"].tap()
        fullSwipe(foodRow(chicken, in: app))
        XCTAssertTrue(app.buttons["repeat-log-undo"].waitForExistence(timeout: 5), "Full swipe did not log")
        app.buttons["repeat-log-undo"].tap()
        XCTAssertTrue(app.buttons["repeat-log-undo"].waitForNonExistence(timeout: 5), "Banner should leave after Undo")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(todayItemCount(in: app), before, "Undo should remove the entry")
    }

    func testBannerLeavesAfterFiveSecondsAndKeepsTheEntry() {
        let app = launch()
        let before = todayItemCount(in: app)
        app.buttons["Add Food"].tap()
        fullSwipe(foodRow(chicken, in: app))
        XCTAssertTrue(app.staticTexts["repeat-log-banner"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["repeat-log-banner"].waitForNonExistence(timeout: 9), "Banner should fade by itself")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(todayItemCount(in: app), before + 1)
    }

    func testContextMenuOnRowLogsLastAmount() {
        let app = launch()
        app.buttons["Add Food"].tap()
        foodRow(chicken, in: app).press(forDuration: 1.0)
        let item = app.buttons["Log Again (1 serving)"]
        XCTAssertTrue(item.waitForExistence(timeout: 5), "Row context menu has no Log Again item")
        attach(app, name: "add-food-context-menu-row")
        item.tap()
        XCTAssertEqual(app.staticTexts["repeat-log-banner"].label, "Logged \(chicken), 1 serving")
        XCTAssertFalse(app.buttons["Log Food"].exists, "The menu should not also open the editor")
    }

    func testContextMenuOnPillLogsLastAmount() {
        let app = launch(longNames: true)
        app.buttons["Add Food"].tap()
        let pill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'suggestion-pill-'")).firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 10), "No suggestion pill")
        let name = String(pill.identifier.dropFirst("suggestion-pill-".count))
        pill.press(forDuration: 1.0)
        let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log Again ('")).firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "Pill context menu has no Log Again item")
        attach(app, name: "add-food-context-menu-pill")
        item.tap()
        let banner = app.staticTexts["repeat-log-banner"]
        XCTAssertTrue(banner.waitForExistence(timeout: 5))
        XCTAssertTrue(banner.label.hasPrefix("Logged \(name), "), banner.label)
    }

    func testTapOnRowOpensLogFood() {
        let app = launch()
        app.buttons["Add Food"].tap()
        foodRow(chicken, in: app).tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["repeat-log-banner"].exists)
    }

    func testTapOnPillOpensLogFood() {
        let app = launch(longNames: true)
        app.buttons["Add Food"].tap()
        let pill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'suggestion-pill-'")).firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 10), "No suggestion pill")
        pill.tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["repeat-log-banner"].exists)
    }

    func testNoInlinePlusRemains() {
        let app = launch()
        app.buttons["Add Food"].tap()
        XCTAssertTrue(foodRow(chicken, in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Log \(chicken) again, 1 serving"].exists)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == '+' OR identifier BEGINSWITH 'repeat-log-chicken'")).count, 0)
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
        let logged = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Chicken and rice bowl' AND label CONTAINS '300 calories'")
        ).firstMatch
        _ = app.buttons["Add Food"].waitForExistence(timeout: 15)
        for _ in 0..<4 where !logged.exists { app.swipeUp() }
        XCTAssertTrue(logged.exists, "Today should show the 300 calorie entry")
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
            XCTAssertTrue(foodRow("Almonds", in: app).waitForExistence(timeout: 10), "Row missing (\(suffix))")
            attach(app, name: "add-food-list-\(suffix)")
            fullSwipe(foodRow("Almonds", in: app))
            XCTAssertTrue(
                app.descendants(matching: .any)["repeat-log-banner"].waitForExistence(timeout: 5), "Banner missing (\(suffix))")
            attach(app, name: "add-food-banner-\(suffix)")
            app.buttons["repeat-log-undo"].tap()
            foodRow("Almonds", in: app).tap()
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

    /// Writes Add Food captures with long and all-caps names to `MACROS_EVIDENCE_DIR` when it is set.
    func testCaptureSearchPolishEvidenceLight() throws { try captureSearchPolish("light", scheme: "light", size: nil) }

    func testCaptureSearchPolishEvidenceDark() throws { try captureSearchPolish("dark", scheme: "dark", size: nil) }

    func testCaptureSearchPolishEvidenceAX5() throws {
        try captureSearchPolish("ax5", scheme: "light", size: "UICTContentSizeCategoryAccessibilityXXXL")
    }

    private func captureSearchPolish(_ suffix: String, scheme: String, size: String?) throws {
        let evidence = try XCTUnwrap(
            ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"], "Set TEST_RUNNER_MACROS_EVIDENCE_DIR")
        var app = launch(colorScheme: scheme, contentSize: size, longNames: true)
        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.staticTexts["On Device"].waitForExistence(timeout: 10))
        save(app, "list-\(suffix)", to: evidence)
        for _ in 0..<25 { app.swipeUp(velocity: .fast) }
        save(app, "bottom-\(suffix)", to: evidence)
        app.terminate()
        app = launch(colorScheme: scheme, contentSize: size, longNames: true)
        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.staticTexts["On Device"].waitForExistence(timeout: 10))
        guard suffix != "ax5" else { app.terminate(); return }
        let row = foodRow("Barebells Protein Bar Cookies & Cream", in: app)
        revealLeadingSwipeAction(on: row)
        _ = app.buttons["Log Again"].firstMatch.waitForExistence(timeout: 5)
        save(app, "swipe-\(suffix)", to: evidence)
        app.buttons["Log Again"].firstMatch.tap()
        app.buttons["repeat-log-undo"].tap()
        app.buttons["food-row-Barebells Protein Bar Cookies & Cream"].firstMatch.press(forDuration: 1.0)
        _ = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log Again ('")).firstMatch.waitForExistence(timeout: 5)
        save(app, "menu-\(suffix)", to: evidence)
        app.terminate()
    }

    // MARK: Equal row heights

    private let spanakopita =
        "Spanakopita Spinach & Feta Cheese a Blend of Spinach, Feta and Cream Cheese Wrapped in Flaky Fillo Dough, "
        + "Spanakopita Spinach & Feta Cheese"

    func testSearchResultRowsHaveEqualHeights() {
        let app = launchSpinachSearch()
        let heights = spinachRowHeights(in: app)
        print("ROW-HEIGHTS", heights)
        XCTAssertEqual(heights.count, 4)
        XCTAssertEqual(Set(heights.map { $0.rounded() }).count, 1, "Rows differ in height: \(heights)")
    }

    func testRecentRowsHaveEqualHeights() {
        let app = launch(longNames: true)
        app.buttons["Add Food"].tap()
        let names = ["Almonds", "Barebells Protein Bar Cookies & Cream", chicken]
        let heights = names.map { foodRow($0, in: app).frame.height }
        print("ROW-HEIGHTS", heights)
        XCTAssertEqual(Set(heights.map { $0.rounded() }).count, 1, "Rows differ in height: \(heights)")
    }

    private func launchSpinachSearch(colorScheme: String? = nil, contentSize: String? = nil) -> XCUIApplication {
        let app = launch(
            emptySearch: true, colorScheme: colorScheme, contentSize: contentSize, searchPage: "spinach-feta-wrap-page.json")
        app.buttons["Add Food"].tap()
        search(app, "spinach feta wrap")
        XCTAssertTrue(
            app.buttons["food-row-Spinach, Feta & Egg White Wrap"].waitForExistence(timeout: 20), "Fixture results missing")
        return app
    }

    private func spinachRowHeights(in app: XCUIApplication) -> [CGFloat] {
        ["Spinach, Feta & Egg White Wrap", spanakopita, "SPINACH AND FETA CHEESE WRAP, SPINACH AND FETA CHEESE WRAP", "Greek Wrap"]
            .map { id in
                let row = app.buttons.matching(NSPredicate(format: "identifier == %@", "food-row-\(id)")).firstMatch
                for _ in 0..<10 where !row.exists { app.swipeUp() }
                XCTAssertTrue(row.exists, "\(id) missing")
                // A row cut off by the viewport reports a clipped frame, so scroll until the whole row is on screen.
                for _ in 0..<10 where row.frame.maxY > app.frame.height - 120 { app.swipeUp() }
                return row.frame.height
            }
    }

    func testCaptureSpinachFetaWrapLight() throws { try captureSpinach("light", scheme: "light", size: nil) }

    func testCaptureSpinachFetaWrapDark() throws { try captureSpinach("dark", scheme: "dark", size: nil) }

    func testCaptureSpinachFetaWrapAX5() throws {
        try captureSpinach("ax5", scheme: "light", size: "UICTContentSizeCategoryAccessibilityXXXL")
    }

    private func captureSpinach(_ suffix: String, scheme: String, size: String?) throws {
        let evidence = try XCTUnwrap(
            ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"], "Set TEST_RUNNER_MACROS_EVIDENCE_DIR")
        let app = launchSpinachSearch(colorScheme: scheme, contentSize: size)
        save(app, "spinach-\(suffix)", to: evidence)
        let heights = spinachRowHeights(in: app)
        print("ROW-HEIGHTS-\(suffix)", heights)
        XCTAssertEqual(Set(heights.map { $0.rounded() }).count, 1, "Rows differ in height at \(suffix): \(heights)")
        app.terminate()
    }

    // MARK: Helpers

    private func save(_ app: XCUIApplication, _ name: String, to directory: String) {
        let url = URL(fileURLWithPath: directory).appending(path: "\(name).png")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: url)
    }

    private func launch(
        emptySearch: Bool = false, colorScheme: String? = nil, contentSize: String? = nil, longNames: Bool = false,
        searchPage: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        if let colorScheme { app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme }
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        if longNames { app.launchEnvironment["MACROS_FIXTURE_LONG_NAMES"] = "1" }
        if emptySearch {
            // Only the word "spread" matches the scripted route, so any other search finds nothing.
            let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = searchPage == nil ? "1" : "0"
            if let searchPage { app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = fixtures.appending(path: searchPage).path }
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] = "/tmp/macros-logging-speed-ui/\(UUID().uuidString)"
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func search(_ app: XCUIApplication, _ query: String) {
        let field = app.searchFields["Search foods and meals"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Search field missing")
        field.tap()
        field.typeText(query + "\n")
    }

    private func openLogFood(for food: String, in app: XCUIApplication) {
        app.buttons["Add Food"].tap()
        foodRow(food, in: app).tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
    }

    /// Today's list sits under the sheet with the same labels, so rows are found by their own identifier.
    private func foodRow(_ food: String, in app: XCUIApplication) -> XCUIElement {
        let row = app.buttons["food-row-\(food)"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "\(food) missing in Add Food")
        return row
    }

    /// A long drag across the row runs the leading action at once, like a fast flick.
    private func fullSwipe(_ row: XCUIElement) {
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    }

    /// A slow drag shows the swipe action without triggering the full swipe.
    private func revealLeadingSwipeAction(on row: XCUIElement) {
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end)
    }

    private func amountField(in app: XCUIApplication) -> XCUIElement {
        app.textFields["quantity-amount-field"]
    }

    /// The decimal pad has no return key, so quantity fields add a Done button above the keyboard. Tapping the first
    /// navigation bar instead hits the Today bar under the sheet (hit point -1,-1) and the commit never happens.
    private func dismissKeyboard(_ app: XCUIApplication) {
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 5) {
            done.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 10), "The keyboard did not close")
            return
        }
        let title = app.navigationBars.firstMatch
        if title.exists { title.tap() }
    }

    /// Today shows "N items" over its list; rows below the fold are not in the accessibility tree, so count from that header.
    private func todayItemCount(in app: XCUIApplication) -> Int {
        let header = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ items?")).firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 10), "Today's item count is missing")
        return Int(header.label.split(separator: " ").first ?? "") ?? -1
    }

    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
