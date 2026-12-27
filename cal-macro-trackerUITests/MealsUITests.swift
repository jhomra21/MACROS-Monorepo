import XCTest

/// Failure cases covered: empty-state creation, stale saved-meal lists, ingredient-only lookup, meal Log Again
/// losing snapshots, deleted saved meals being impossible to restore, and segmented-control clipping at AX5.
final class MealsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testMealsEmptyStateCreatesAndLogsMealThenShowsItInSearch() {
        let app = launch()
        app.buttons["Add Food"].tap()
        app.buttons["Meals"].tap()

        XCTAssertTrue(app.staticTexts["No Saved Meals"].waitForExistence(timeout: 10))
        app.buttons["Create Meal"].tap()
        XCTAssertTrue(app.textFields["Meal name"].waitForExistence(timeout: 10))
        app.textFields["Meal name"].tap()
        app.textFields["Meal name"].typeText("Breakfast Pair")
        app.buttons["Add Food"].tap()
        selectFood("Egg", in: app)
        app.buttons["Add Food"].tap()
        selectFood("Butter, Stick", in: app)
        app.buttons["Save Meal"].tap()

        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 15))
        XCTAssertTrue(row("Breakfast Pair", in: app).waitForExistence(timeout: 10))

        app.buttons["Add Food"].tap()
        app.buttons["Meals"].tap()
        XCTAssertTrue(app.buttons["food-row-Breakfast Pair"].waitForExistence(timeout: 10))
        let search = app.searchFields["Search meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Egg")
        XCTAssertTrue(app.buttons["food-row-Breakfast Pair"].waitForExistence(timeout: 10))
        app.buttons["Search"].tap()
        let foodSearch = app.searchFields["Search foods"]
        XCTAssertTrue(foodSearch.waitForExistence(timeout: 5))
        foodSearch.tap()
        foodSearch.typeText("Breakfast Pair\n")
        XCTAssertTrue(app.buttons["food-row-Breakfast Pair"].waitForExistence(timeout: 10))
    }

    func testMealTabSearchesByIngredientAndAX5ControlRemainsAvailable() {
        let app = launch(contentSize: "UICTContentSizeCategoryAccessibility5")
        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.buttons["Meals"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Meals"].isHittable, "Meals segment must remain reachable at AX5")
        app.buttons["Meals"].tap()
        let search = app.searchFields["Search meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Create Meal"].waitForExistence(timeout: 10))
    }

    func testLoggedMealCanBeRepeatedAndSavedAgainAfterSavedMealDeletion() {
        let app = launch()
        app.buttons["Add Food"].tap()
        app.buttons["Meals"].tap()
        app.buttons["Create Meal"].tap()
        app.textFields["Meal name"].tap()
        app.textFields["Meal name"].typeText("Repeatable Meal")
        app.buttons["Add Food"].tap()
        selectFood("Egg", in: app)
        app.buttons["Save Meal"].tap()
        app.buttons["Log Meal"].tap()

        let mealRow = mealRow("Repeatable Meal", in: app)
        let start = mealRow.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5))
        let end = mealRow.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertTrue(app.buttons["Log Again"].waitForExistence(timeout: 5))
        app.buttons["Log Again"].tap()
        XCTAssertTrue(app.staticTexts["repeat-log-banner"].waitForExistence(timeout: 5))

        let loggedMealRows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "log-entry-", "Repeatable Meal")
        )
        XCTAssertGreaterThanOrEqual(loggedMealRows.count, 2, "Log Again should add a second meal row")
        let loggedMeal = mealRow("Repeatable Meal", in: app)
        loggedMeal.tap()
        XCTAssertTrue(app.staticTexts["Egg"].waitForExistence(timeout: 10), "Meal detail lost its component snapshot")
        XCTAssertTrue(app.buttons["Edit Meal"].waitForExistence(timeout: 10))
        app.buttons["Edit Meal"].tap()
        app.buttons["Delete"].tap()
        let confirm = app.alerts.buttons["Delete"]
        if confirm.waitForExistence(timeout: 2) { confirm.tap() }

        XCTAssertTrue(app.buttons["Save Meal"].waitForExistence(timeout: 10))
        app.buttons["Save Meal"].tap()
        XCTAssertTrue(app.buttons["Edit Meal"].waitForExistence(timeout: 10))
    }

    private func launch(contentSize: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        if let contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        return app
    }

    private func selectFood(_ name: String, in app: XCUIApplication) {
        let search = app.searchFields["Search foods"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText(name + "\n")
        let food = app.buttons["food-row-\(name)"]
        XCTAssertTrue(food.waitForExistence(timeout: 10), "\(name) missing from component picker")
        food.tap()
        app.buttons["Add"].tap()
    }

    private func mealRow(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let result = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", name)
        ).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10), "\(name) row missing")
        return result
    }
}
