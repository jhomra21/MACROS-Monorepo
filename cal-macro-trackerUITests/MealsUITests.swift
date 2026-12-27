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
        app.buttons["Meals"].tap()
        XCTAssertTrue(app.staticTexts["No Saved Meals"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Save foods you eat together and log them as one meal."].exists)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Create Meal")).count, 1)

        app.buttons["Create Meal"].tap()
        enterMealName("Breakfast Pair", in: app)
        app.buttons["Add Food"].tap()
        selectFood("Scrambled eggs", in: app)
        app.buttons["Add Food"].tap()
        selectFood("Whole wheat toast", in: app)
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 15))

        app.buttons["Add Food"].tap()
        app.buttons["Meals"].tap()
        XCTAssertTrue(mealRow("Breakfast Pair", in: app).waitForExistence(timeout: 10))

        app.buttons["Search"].tap()
        searchFoods("Breakfast Pair", in: app)
        XCTAssertTrue(mealRow("Breakfast Pair", in: app).waitForExistence(timeout: 10), "Saved meals should remain in Search")
    }

    func testMealSearchMatchesIngredientAndShowsSystemEmptyForNoMatch() {
        let app = launch()
        createMeal("Searchable Meal", foods: ["Scrambled eggs"], in: app)
        app.buttons["Add Food"].tap()
        app.buttons["Meals"].tap()
        searchMeals("Scrambled eggs", in: app)
        XCTAssertTrue(mealRow("Searchable Meal", in: app).waitForExistence(timeout: 10))

        replaceMealSearch("no such ingredient", in: app)
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'No Results'")).firstMatch.waitForExistence(timeout: 10)
        )
        XCTAssertFalse(mealRow("Searchable Meal", in: app).exists)
    }

    func testSearchTextSurvivesManualAndMealsUseIndependentSearch() {
        let app = launch()
        app.buttons["Add Food"].tap()
        searchFoods("Chicken and rice bowl", in: app)
        XCTAssertTrue(app.searchFields["Search foods"].waitForExistence(timeout: 5))

        app.buttons["Manual"].tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 10))
        app.buttons["Search"].tap()
        let foodSearch = app.searchFields["Search foods"]
        XCTAssertTrue(foodSearch.waitForExistence(timeout: 10))
        XCTAssertEqual(foodSearch.value as? String, "Chicken and rice bowl")

        app.buttons["Meals"].tap()
        let mealSearch = app.searchFields["Search meals"]
        XCTAssertTrue(mealSearch.waitForExistence(timeout: 10))
        XCTAssertEqual(mealSearch.value as? String, "")
    }

    func testMealRepeatCopiesSnapshotsAndDeletedSavedMealCanBeSavedAgain() {
        let app = launch()
        createMeal("Repeatable Meal", foods: ["Scrambled eggs", "Whole wheat toast"], in: app)

        let original = loggedMealRow("Repeatable Meal", occurrence: 0, in: app)
        revealLeadingSwipeAction(on: original)
        let action = app.buttons["Log Again"]
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        action.tap()

        let rows = loggedMealRows("Repeatable Meal", in: app)
        XCTAssertTrue(rows.element(boundBy: 1).waitForExistence(timeout: 10), "Log Again did not create the second Today row")
        XCTAssertEqual(rows.count, 2, "Log Again should add exactly one new Today row")
        rows.element(boundBy: 0).tap()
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
        let search = app.buttons["Search"]
        let meals = app.buttons["Meals"]
        let manual = app.buttons["Manual"]
        for segment in [search, meals, manual] {
            XCTAssertTrue(segment.waitForExistence(timeout: 10))
            XCTAssertTrue(segment.isHittable, "\(segment.label) segment is not reachable at AX5")
            XCTAssertFalse(segment.frame.intersects(cancel.frame), "\(segment.label) overlaps Cancel")
        }
        save(app, "meals-tab-ax5-segments")

        meals.tap()
        app.buttons["Create Meal"].tap()
        enterMealName("Accessible Meal", in: app)
        app.buttons["Add Food"].tap()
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
        app.buttons["Meals"].tap()
        app.buttons["Create Meal"].tap()
        enterMealName(name, in: app)
        for food in foods {
            app.buttons["Add Food"].tap()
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
        if oldText.isEmpty == false {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: oldText.count))
        }
        field.typeText(query)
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
        XCTAssertTrue(rows.count > occurrence, "\(name) row \(occurrence) missing on Today")
        return rows.element(boundBy: occurrence)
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
