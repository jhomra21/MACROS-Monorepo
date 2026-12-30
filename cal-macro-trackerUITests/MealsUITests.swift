import UIKit
import XCTest

/// Failure cases: a leftover Meals segment, lost Manual or search text, a meal created from Manual that cannot be logged
/// or searched by name or ingredient, a non-matching query that still shows it, stale summaries, repeated meal
/// snapshots, deleted meals, and Add Food controls at the largest accessibility size.
final class MealsUITests: XCTestCase {
    private var evidenceDirectory: URL {
        if let path = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"]
            ?? ProcessInfo.processInfo.environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"]
        {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "build/evidence/2026-12-30-unified-search", directoryHint: .isDirectory)
    }

    override var executionTimeAllowance: TimeInterval {
        get { 180 }
        set { super.executionTimeAllowance = newValue }
    }

    override func setUp() {
        continueAfterFailure = false
    }

    func testAddFoodHasOnlySearchAndManualTabs() {
        let app = launch()
        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.searchFields["Search foods and meals"].waitForExistence(timeout: 10))
        let segments = app.segmentedControls.buttons
        XCTAssertEqual(segments.allElementsBoundByIndex.map(\.label), ["Search", "Manual"])
        save(app, "add-food-two-tabs")
    }

    func testMealCreatedFromManualIsLoggedAndFoundByNameAndIngredient() {
        let app = launch()
        createMeal("Morning Plate", foods: ["Scrambled eggs", "Whole wheat toast"], in: app)
        _ = MealUITestSupport.loggedMealRow("Morning Plate", occurrence: 0, in: app)
        XCTAssertEqual(MealUITestSupport.loggedMealRows("Morning Plate", in: app).count, 1)
        let itemsAfterCreate = todayItemCount(in: app)

        app.buttons["Add Food"].tap()
        let row = mealRow("Morning Plate", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10), "A new meal must be listed before typing")
        save(app, "search-recent-meal")

        searchFoods("Morning Plate", in: app)
        XCTAssertTrue(mealRow("Scrambled eggs", in: app).waitForNonExistence(timeout: 10), "Search never narrowed")
        XCTAssertTrue(row.exists, "Search by name must find the meal")

        replaceSearch("no such ingredient", in: app)
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "A non-matching query must not show the meal")

        replaceSearch("toast", in: app)
        XCTAssertTrue(mealRow("French Toast, Plain", in: app).waitForExistence(timeout: 10), "Search never refreshed")
        scrollResults(to: row, in: app)
        save(app, "search-ingredient")
        row.tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 15))
        _ = MealUITestSupport.loggedMealRow("Morning Plate", occurrence: 1, in: app)
        XCTAssertEqual(MealUITestSupport.loggedMealRows("Morning Plate", in: app).count, 2)
        XCTAssertEqual(todayItemCount(in: app), itemsAfterCreate + 1, "Logging the result must add exactly one row")
    }

    func testMealSummaryStaysVisibleAfterBackFromLogMeal() {
        let app = launch()
        createMeal("Reload Check", foods: ["Scrambled eggs", "Whole wheat toast"], in: app)

        app.buttons["Add Food"].tap()
        let row = mealRow("Reload Check", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("270 calories"), row.label)

        row.tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.navigationBars.buttons["BackButton"].tap()

        let returnedRow = mealRow("Reload Check", in: app)
        XCTAssertTrue(returnedRow.waitForExistence(timeout: 10))
        XCTAssertTrue(returnedRow.label.contains("270 calories"), returnedRow.label)
    }

    func testSearchTextAndManualTextSurviveTabAndCreateMealSwitches() {
        let app = launch()
        app.buttons["Add Food"].tap()
        searchFoods("Chicken and rice bowl", in: app)

        modeSegment("Manual", in: app).tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 10))
        modeSegment("Search", in: app).tap()
        let search = app.searchFields["Search foods and meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertEqual(search.value as? String, "Chicken and rice bowl")

        modeSegment("Manual", in: app).tap()
        assertManualTextSurvivesCreateMeal(in: app, name: "manual-create-meal")
    }

    func testManualEntryLinkShowsCreateMealAndKeepsTypedText() {
        let app = launch()
        app.open(URL(string: "calmacrotracker://add-food/manual-entry")!)
        assertManualTextSurvivesCreateMeal(in: app, name: "manual-link-create-meal")
    }

    func testMealRepeatCopiesSnapshotsAndDeletedSavedMealCanBeSavedAgain() {
        let app = launch()
        createMeal("Repeatable Meal", foods: ["Scrambled eggs", "Whole wheat toast"], in: app)

        let original = MealUITestSupport.loggedMealRow("Repeatable Meal", occurrence: 0, in: app)
        let action = app.buttons["Log Again"].firstMatch
        for _ in 0..<3 where !action.exists {
            MealUITestSupport.revealLeadingSwipeAction(on: original)
            _ = action.waitForExistence(timeout: 5)
        }
        XCTAssertTrue(action.exists, "Log Again swipe action did not appear after three tries")
        action.tap()

        let rows = MealUITestSupport.loggedMealRows("Repeatable Meal", in: app)
        _ = MealUITestSupport.loggedMealRow("Repeatable Meal", occurrence: 1, in: app)
        XCTAssertEqual(rows.count, 2, "Log Again should add exactly one new Today row")
        // Today uses LogEntryQuery's reverse date order, so the newly logged copy is the first row.
        MealUITestSupport.loggedMealRow("Repeatable Meal", occurrence: 0, in: app).tap()
        XCTAssertTrue(app.staticTexts["Scrambled eggs"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Whole wheat toast"].exists)
        XCTAssertTrue(app.buttons["Edit Meal"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Save Meal"].exists, "A saved meal must not briefly offer Save Meal")

        app.buttons["Edit Meal"].tap()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.buttons["Save Meal"].waitForExistence(timeout: 10))
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Edit Meal"].waitForExistence(timeout: 10))
    }

    func testLargestAccessibilitySizeShowsBothSegmentsAndCreateMeal() {
        let app = launch(contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        app.buttons["Add Food"].tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10))
        let search = modeSegment("Search", in: app)
        let manual = modeSegment("Manual", in: app)
        for segment in [search, manual] {
            XCTAssertTrue(segment.waitForExistence(timeout: 10))
            XCTAssertTrue(segment.isHittable, "\(segment.label) segment is not reachable at AX5")
            XCTAssertFalse(segment.frame.intersects(cancel.frame), "\(segment.label) overlaps Cancel")
        }
        XCTAssertFalse(search.frame.intersects(manual.frame))
        XCTAssertTrue(cancel.isHittable)

        manual.tap()
        let create = app.buttons["create-meal-row"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        XCTAssertTrue(create.isHittable, "Create Meal is not reachable at AX5")
        for control in [cancel, search, manual, app.buttons["Continue"]] {
            XCTAssertFalse(create.frame.intersects(control.frame), "Create Meal overlaps \(control.label)")
        }
        save(app, "manual-ax5")

        create.tap()
        enterMealName("Accessible Meal", in: app)
        editorAddFood(in: app)
        selectFood("Scrambled eggs", in: app)
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.navigationBars.buttons["BackButton"].tap()
        app.navigationBars.buttons["BackButton"].tap()
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        search.tap()
        XCTAssertTrue(mealRow("Accessible Meal", in: app).waitForExistence(timeout: 10))
    }

    private func launch(contentSize: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] = "/tmp/macros-meals-ui/\(UUID().uuidString)"
        if let contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        return app
    }

    private func createMeal(_ name: String, foods: [String], in app: XCUIApplication) {
        app.buttons["Add Food"].tap()
        modeSegment("Manual", in: app).tap()
        app.buttons["create-meal-row"].tap()
        enterMealName(name, in: app)
        for food in foods {
            editorAddFood(in: app)
            selectFood(food, in: app)
        }
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 15))
    }

    private func enterMealName(_ name: String, in app: XCUIApplication) {
        let field = app.textFields["Meal name"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(name)
        app.typeText(XCUIKeyboardKey.return.rawValue)
    }

    private func editorAddFood(in app: XCUIApplication) {
        let row = app.buttons["meal-editor-add-food"]
        _ = MealUITestSupport.scrollUpUntilHittable(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Meal editor Add Food row missing")
        row.tap()
    }

    private func selectFood(_ name: String, in app: XCUIApplication) {
        let search = app.searchFields["Search foods"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText(name)
        let food = app.buttons["food-row-\(name)"]
        XCTAssertTrue(food.waitForExistence(timeout: 10), "\(name) fixture food missing from component picker")
        food.tap()
        app.buttons["Add"].tap()
    }

    private func searchFoods(_ query: String, in app: XCUIApplication) {
        let field = app.searchFields["Search foods and meals"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(query)
    }

    private func replaceSearch(_ query: String, in app: XCUIApplication) {
        let field = app.searchFields["Search foods and meals"]
        let oldText = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: oldText.count))
        field.typeText(query)
    }

    /// Foods named after the query rank above a meal that only lists it as an ingredient, so the meal can start off screen.
    /// The drag stays between the search field and the floating Camera button.
    private func scrollResults(to row: XCUIElement, in app: XCUIApplication) {
        // XCTest reports a row behind the keyboard as hittable, so compare frames.
        let keyboard = app.keyboards.firstMatch
        func isAboveKeyboard() -> Bool { row.exists && keyboard.exists && row.frame.maxY < keyboard.frame.minY }
        var steps = 0
        while !isAboveKeyboard(), steps < 40 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.46))
                .press(
                    forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.26)),
                    withVelocity: .default, thenHoldForDuration: 0.2)
            steps += 1
        }
        print("Ingredient result reached after \(steps) scroll steps")
        XCTAssertTrue(isAboveKeyboard(), "Search by ingredient must find the meal")
    }

    private func assertManualTextSurvivesCreateMeal(in app: XCUIApplication, name: String) {
        let create = app.buttons["create-meal-row"]
        XCTAssertTrue(create.waitForExistence(timeout: 10), "Manual lacks Create Meal")
        let field = app.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Homemade soup")
        save(app, name)
        create.tap()
        XCTAssertTrue(app.textFields["Meal name"].waitForExistence(timeout: 10))
        app.navigationBars.buttons["BackButton"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertEqual(field.value as? String, "Homemade soup")
    }

    private func todayItemCount(in app: XCUIApplication) -> Int {
        let header = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ items?")).firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 10), "Today's item count is missing")
        return Int(header.label.split(separator: " ").first ?? "") ?? -1
    }

    private func modeSegment(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.segmentedControls.buttons[title]
    }

    private func mealRow(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons["food-row-\(name)"].firstMatch
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "\(name).png"))
    }
}
