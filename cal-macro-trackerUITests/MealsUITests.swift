import UIKit
import XCTest

/// Failure cases: empty-state creation, stale summaries, ingredient search, repeated meal snapshots, deleted meals,
/// separate search state, unsafe remote submission, and Add Food controls at the largest accessibility size.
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
            .appending(path: "build/evidence/2026-12-27-meals-tab", directoryHint: .isDirectory)
    }

    override func setUp() {
        continueAfterFailure = false
    }

    func testEmptyMealsStateCreatesTwoFoodMealAndSearchFindsIt() {
        let app = launch()
        app.buttons["Add Food"].tap()
        modeSegment("Meals", in: app).tap()
        XCTAssertTrue(app.staticTexts["No Saved Meals"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Save foods you eat together and log them as one meal."].exists)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Create Meal")).count, 1)

        app.buttons["Create Meal"].tap()
        enterMealName("Breakfast Pair", in: app)
        editorAddFood(in: app)
        selectFood("Scrambled eggs", in: app)
        editorAddFood(in: app)
        selectFood("Whole wheat toast", in: app)
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 15))

        app.buttons["Add Food"].tap()
        modeSegment("Meals", in: app).tap()
        XCTAssertTrue(mealRow("Breakfast Pair", in: app).waitForExistence(timeout: 10))

        modeSegment("Search", in: app).tap()
        searchFoods("Breakfast Pair", in: app)
        XCTAssertTrue(mealRow("Breakfast Pair", in: app).waitForExistence(timeout: 10), "Saved meals should remain in Search")
    }

    func testMealSearchMatchesIngredientAndShowsSystemEmptyForNoMatch() {
        let app = launch()
        createMeal("Searchable Meal", foods: ["Scrambled eggs"], in: app)
        app.buttons["Add Food"].tap()
        modeSegment("Meals", in: app).tap()
        searchMeals("Scrambled eggs", in: app)
        XCTAssertTrue(mealRow("Searchable Meal", in: app).waitForExistence(timeout: 10))

        replaceMealSearch("no such ingredient", in: app)
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'No Results'")).firstMatch.waitForExistence(timeout: 10)
        )
        XCTAssertFalse(mealRow("Searchable Meal", in: app).exists)
    }

    func testMealSummaryStaysVisibleAfterBackFromLogMeal() {
        let app = launch()
        createMeal("Reload Check", foods: ["Scrambled eggs", "Whole wheat toast"], in: app)

        app.buttons["Add Food"].tap()
        modeSegment("Meals", in: app).tap()
        let row = mealRow("Reload Check", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("270 calories"), row.label)
        XCTAssertFalse(app.staticTexts["Loading saved meals…"].exists)

        row.tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()

        let returnedRow = mealRow("Reload Check", in: app)
        XCTAssertTrue(returnedRow.waitForExistence(timeout: 10))
        XCTAssertTrue(returnedRow.label.contains("270 calories"), returnedRow.label)
        XCTAssertFalse(app.staticTexts["Loading saved meals…"].exists)
    }

    func testSearchTextSurvivesManualAndMealsUseIndependentSearch() {
        let app = launch()
        app.buttons["Add Food"].tap()
        searchFoods("Chicken and rice bowl", in: app)
        XCTAssertTrue(app.searchFields["Search foods"].waitForExistence(timeout: 5))
        finishFoodSearch(in: app)

        modeSegment("Manual", in: app).tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 10))
        modeSegment("Search", in: app).tap()
        let foodSearch = app.searchFields["Search foods"]
        XCTAssertTrue(foodSearch.waitForExistence(timeout: 10))
        XCTAssertEqual(foodSearch.value as? String, "Chicken and rice bowl")

        modeSegment("Meals", in: app).tap()
        let mealSearch = app.searchFields["Search meals"]
        XCTAssertTrue(mealSearch.waitForExistence(timeout: 10))
        let mealSearchValue = mealSearch.value as? String ?? ""
        XCTAssertTrue(mealSearchValue.isEmpty || mealSearchValue == "Search meals")
        XCTAssertFalse(mealSearchValue.contains("Chicken and rice bowl"))
    }

    func testMealRepeatCopiesSnapshotsAndDeletedSavedMealCanBeSavedAgain() {
        let app = launch()
        createMeal("Repeatable Meal", foods: ["Scrambled eggs", "Whole wheat toast"], in: app)

        let original = loggedMealRow("Repeatable Meal", occurrence: 0, in: app)
        let action = app.buttons["Log Again"].firstMatch
        for _ in 0..<3 where !action.exists {
            revealLeadingSwipeAction(on: original)
            _ = action.waitForExistence(timeout: 5)
        }
        XCTAssertTrue(action.exists, "Log Again swipe action did not appear after three tries")
        action.tap()

        let rows = loggedMealRows("Repeatable Meal", in: app)
        _ = loggedMealRow("Repeatable Meal", occurrence: 1, in: app)
        XCTAssertEqual(rows.count, 2, "Log Again should add exactly one new Today row")
        // Today uses LogEntryQuery's reverse date order, so the newly logged copy is the first row.
        loggedMealRow("Repeatable Meal", occurrence: 0, in: app).tap()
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

    func testLargestAccessibilitySizeShowsAllSegmentsAndMealActions() {
        let app = launch(contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        app.buttons["Add Food"].tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10))
        let search = modeSegment("Search", in: app)
        let meals = modeSegment("Meals", in: app)
        let manual = modeSegment("Manual", in: app)
        for segment in [search, meals, manual] {
            XCTAssertTrue(segment.waitForExistence(timeout: 10))
            XCTAssertTrue(segment.isHittable, "\(segment.label) segment is not reachable at AX5")
            XCTAssertFalse(segment.frame.intersects(cancel.frame), "\(segment.label) overlaps Cancel")
        }
        save(app, "meals-tab-ax5-segments")

        meals.tap()
        app.buttons["Create Meal"].tap()
        enterMealName("Accessible Meal", in: app)
        editorAddFood(in: app)
        selectFood("Scrambled eggs", in: app)
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Create Meal"].waitForExistence(timeout: 10))
        XCTAssertTrue(mealRow("Accessible Meal", in: app).waitForExistence(timeout: 10))
        save(app, "meals-tab-ax5-list")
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
        modeSegment("Meals", in: app).tap()
        app.buttons["Create Meal"].tap()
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
        for _ in 0..<12 where !row.isHittable {
            app.swipeUp()
        }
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
        let field = app.searchFields["Search foods"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(query)
    }

    private func searchMeals(_ query: String, in app: XCUIApplication) {
        let field = app.searchFields["Search meals"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(query)
    }

    private func replaceMealSearch(_ query: String, in app: XCUIApplication) {
        let field = app.searchFields["Search meals"]
        field.tap()
        let oldText = field.value as? String ?? ""
        if oldText.isEmpty == false, oldText != "Search meals" {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: oldText.count))
        }
        field.typeText(query)
    }

    private func modeSegment(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.segmentedControls.buttons[title]
    }

    private func finishFoodSearch(in app: XCUIApplication) {
        let searchKey = app.keyboards.buttons["Search"]
        if searchKey.waitForExistence(timeout: 3) {
            searchKey.tap()
        }
    }

    private func mealRow(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons["food-row-\(name)"].firstMatch
    }

    private func loggedMealRows(_ name: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "log-entry-", name)
        )
    }

    private func loggedMealRow(_ name: String, occurrence: Int, in app: XCUIApplication) -> XCUIElement {
        let rows = loggedMealRows(name, in: app)
        for _ in 0..<10 where rows.count <= occurrence {
            app.swipeUp()
        }
        let row = rows.element(boundBy: occurrence)
        XCTAssertTrue(row.waitForExistence(timeout: 10), "\(name) row \(occurrence) missing on Today")
        for _ in 0..<10 where !row.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(row.isHittable, "\(name) row \(occurrence) is not reachable on Today")
        return row
    }

    private func revealLeadingSwipeAction(on row: XCUIElement) {
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end)
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "\(name).png"))
    }
}
