import XCTest
import UIKit

/// Meal photo scanning against the DEBUG mock (no network): result card, editing, and logging.
final class MealPhotoUITests: XCTestCase {
    private var evidenceDirectory: URL? {
        if let path = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"]
            ?? ProcessInfo.processInfo.environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"]
        {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "build/evidence/2026-12-01-camera-meal-inline", directoryHint: .isDirectory)
    }

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 90 }
        set { super.executionTimeAllowance = newValue }
    }

    func testLoadingOverlayCoversFrozenPhotoThenResultCardAppears() {
        let app = launch(mock: "typical-plate", pro: true, delayMilliseconds: 6000)
        chooseLibraryPhoto(app)

        XCTAssertTrue(estimatingOverlay(app).waitForExistence(timeout: 10), "Loading overlay missing")
        XCTAssertTrue(viewportButton(app, "Cancel").exists, "Cancel must stay available while estimating")
        XCTAssertFalse(app.staticTexts["Scan a Meal"].exists, "The camera stays in front; no full-screen page replaces it")
        XCTAssertFalse(app.staticTexts["Estimating your meal…"].exists, "The overlay is the only loading message")
        save(app, "meal-loading")

        let summary = app.buttons["meal-photo-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 20), "Meal result card missing")
        XCTAssertFalse(loadingOverlay(app).exists, "Overlay must leave with the result")
        XCTAssertTrue(viewportButton(app, "Retake").exists)
        save(app, "meal-card")
    }

    func testCancelWhileEstimatingReturnsToCamera() {
        let app = launch(mock: "typical-plate", pro: true, delayMilliseconds: 6000)
        chooseLibraryPhoto(app)
        XCTAssertTrue(viewportButton(app, "Cancel").waitForExistence(timeout: 10))
        viewportButton(app, "Cancel").tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["meal-photo-summary"].waitForExistence(timeout: 3), "A cancelled scan must not show a result")
    }

    func testMealExpandsInCardEditsAmountCollapsesAndLogs() throws {
        let app = launch(mock: "typical-plate", pro: true, delayMilliseconds: 2500)
        save(app, "today-before-log")
        chooseLibraryPhoto(app)

        let summary = app.buttons["meal-photo-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 20), "Result card missing")
        XCTAssertTrue(summary.label.contains("Grilled salmon"), summary.label)
        XCTAssertTrue(summary.label.contains("Brown rice"), summary.label)
        let before = summary.label

        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10), "Card did not expand")
        XCTAssertTrue(app.staticTexts["Grilled salmon"].exists)
        XCTAssertTrue(app.staticTexts["Brown rice"].exists)
        save(app, "meal-expanded")

        let grams = app.textFields["Brown rice grams"]
        XCTAssertTrue(scrollInCard(to: grams, in: app), "Brown rice amount missing")
        // The amount is right-aligned, so tap its trailing edge to put the cursor after the digits.
        grams.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        save(app, "meal-tapped-amount")
        // Once focused, the field is reported as "Grams", so type into the focused element.
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "150")
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5), "Done belongs in the card header while typing")
        save(app, "meal-keyboard")
        app.buttons["Done"].tap()

        let collapse = app.buttons["Show less"]
        XCTAssertTrue(collapse.waitForExistence(timeout: 5))
        collapse.tap()
        XCTAssertTrue(summary.waitForExistence(timeout: 10), "Card did not collapse")
        XCTAssertNotEqual(summary.label, before, "The edited amount must change the summary total")

        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "a tablespoon of olive oil", in: app)
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10), "Yes should open the editor")
        let oilAmount = app.textFields.matching(NSPredicate(format: "label CONTAINS[c] %@", "oil teaspoons")).firstMatch
        XCTAssertTrue(oilAmount.waitForExistence(timeout: 5), "Oil item missing")
        XCTAssertEqual(amountValue(oilAmount), "3")
        XCTAssertTrue(scrollInCard(to: nutritionRow(app, startingWith: "126"), in: app), "3 tsp must keep 1.5.1's 14 g")
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20), "Add Food did not close after logging")
        XCTAssertEqual(app.alerts.count, 0)
        let ring = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " calories")).firstMatch
        XCTAssertTrue(ring.waitForExistence(timeout: 10), "Today ring accessibility summary missing")
        XCTAssertNil(
            ring.label.range(of: #"\d+\.\d"#, options: .regularExpression), "Calories should be announced as a whole number: \(ring.label)")
        for macro in ["Protein", "Carbs", "Fat"] {
            let label = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label BEGINSWITH %@", "\(macro),")).firstMatch
            XCTAssertTrue(label.waitForExistence(timeout: 10), "Today \(macro.lowercased()) accessibility summary missing")
            XCTAssertNil(
                label.label.range(of: #"\d+\.\d"#, options: .regularExpression),
                "\(macro) should be announced as a whole number: \(label.label)"
            )
        }
        save(app, "today-after-log")
        let mealRow = app.staticTexts.matching(
            NSPredicate(
                format: "label CONTAINS %@ AND label CONTAINS %@ AND label CONTAINS %@",
                "Grilled salmon",
                "Brown rice",
                "Mixed salad"
            )
        ).firstMatch
        XCTAssertTrue(scrollTo(mealRow, in: app), "The foods should appear together in one meal row")
    }

    func testSpaghettiLogsAsOneNamedMealWithEditableEstimatedOil() {
        let app = launch(mock: "spaghetti-meatballs", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        let summary = app.buttons["meal-photo-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 20))
        XCTAssertTrue(summary.label.contains("Spaghetti and meatballs"))
        XCTAssertFalse(summary.label.contains("Includes about"), summary.label)
        XCTAssertFalse(summary.label.localizedCaseInsensitiveContains("olive oil"), summary.label)
        // 180 g spaghetti, 100 g meatballs and 100 g sauce, with no oil.
        XCTAssertTrue(summary.label.contains("574 kilocalories"), summary.label)
        XCTAssertTrue(app.switches.matching(identifier: "Save to Meals").firstMatch.exists)
        save(app, "oil-after-scan")

        let estimateNote = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "estimated. Cooking fat")).firstMatch
        let total = app.descendants(matching: .any)["meal-photo-total"]
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.textFields["Meal name"].waitForExistence(timeout: 10))
        XCTAssertTrue(scrollInCard(to: total, in: app))
        let beforeAnswer = total.label
        XCTAssertTrue(beforeAnswer.contains("574 kilocalories"), beforeAnswer)
        XCTAssertFalse(estimateNote.exists)
        XCTAssertFalse(oilLabel(app).exists)

        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "about 2 tsp olive oil", in: app, screenshot: "oil-question")
        XCTAssertTrue(app.buttons["Show less"].exists, "Yes must not log yet")
        assertFatRowOnScreen(app, teaspoons: "2")
        save(app, "oil-after-yes")
        app.buttons["Show less"].tap()
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        XCTAssertTrue(summary.label.contains("Includes about 2 tsp olive oil (estimate)"), summary.label)
        save(app, "oil-after-yes-compact")
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(scrollInCard(to: total, in: app))
        XCTAssertNotEqual(total.label, beforeAnswer)
        XCTAssertTrue(scrollInCard(to: estimateNote, in: app, reverse: true))
        save(app, "oil-estimate-row")
        app.buttons["Log Meal"].tap()
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 3), "The question must not repeat")
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20))
    }

    func testYesFromCompactCardShowsTheAddedFatAndItsStepper() throws {
        let app = launch(mock: "spaghetti-meatballs", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "about 2 tsp olive oil", in: app)
        let amount = assertFatRowOnScreen(app, teaspoons: "2")
        save(app, "fat-row-after-yes")

        stepper(app, "Increment").tap()
        XCTAssertEqual(amountValue(amount), "2.5")
        save(app, "fat-row-after-step")
        let total = app.descendants(matching: .any)["meal-photo-total"]
        XCTAssertTrue(scrollInCard(to: total, in: app))
        // 574 kcal before the question, plus 2.5 tsp of oil.
        XCTAssertEqual(try kilocalories(total), 679)

        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20))
        let logged = MealUITestSupport.loggedMealRow("Spaghetti and meatballs", occurrence: 0, in: app)
        XCTAssertEqual(MealUITestSupport.calories(in: logged), "679 calories", logged.label)
    }

    func testEstimatedOilAmountCanBeEditedAndCleared() throws {
        let app = launch(mock: "spaghetti-meatballs", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "about 2 tsp olive oil", in: app)
        let amount = assertFatRowOnScreen(app, teaspoons: "2")

        replaceAmount(amount, with: "1", in: app)
        app.buttons["Done"].tap()
        XCTAssertFalse(estimateNote(app).exists)
        let total = app.descendants(matching: .any)["meal-photo-total"]
        XCTAssertTrue(scrollInCard(to: total, in: app))
        XCTAssertEqual(try kilocalories(total), 616)

        XCTAssertTrue(scrollInCard(to: amount, in: app, reverse: true))
        replaceAmount(amount, with: "", in: app)
        app.buttons["Done"].tap()
        XCTAssertFalse(app.buttons["Log Meal"].isEnabled, "A cleared amount must not log")

        XCTAssertTrue(scrollInCard(to: amount, in: app, reverse: true))
        replaceAmount(amount, with: "1.75", in: app)
        app.buttons["Done"].tap()
        XCTAssertEqual(amountValue(amount), "1.75")
        app.buttons["Log Meal"].tap()
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 3), "The question must not repeat")
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20))
    }

    func testChangingTheAddedFatsFoodLeavesTeaspoons() throws {
        let app = launch(mock: "spaghetti-meatballs", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "about 2 tsp olive oil", in: app)
        let amount = assertFatRowOnScreen(app, teaspoons: "2")
        replaceAmount(amount, with: "0.25", in: app)
        app.buttons["Done"].tap()
        XCTAssertEqual(amountValue(amount), "0.25")

        let change = app.buttons["Olive Oil matched to Olive Oil"]
        XCTAssertTrue(scrollInCard(to: change, in: app, reverse: true))
        change.tap()
        XCTAssertTrue(app.navigationBars["Choose Foods"].waitForExistence(timeout: 10))
        // Add Food behind the sheet lists the same food.
        let rows = app.buttons.matching(identifier: "food-row-Almonds").allElementsBoundByIndex
        try XCTUnwrap(rows.first(where: \.isHittable)).tap()
        app.navigationBars.buttons["Add"].firstMatch.tap()

        let grams = app.textFields["Almonds grams"]
        XCTAssertTrue(scrollInCard(to: grams, in: app), "The changed food edits in grams")
        XCTAssertEqual(amountValue(grams), "1.2")
        XCTAssertFalse(app.textFields["Almonds teaspoons"].exists)
        XCTAssertEqual(app.steppers.count, 0)
    }

    func testAddedFatRowAtLargestAccessibilityTextSize() {
        let app = launch(
            mock: "spaghetti-meatballs", pro: true,
            extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"],
            foodSearchFixture: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "about 2 tsp olive oil", in: app)
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10))
        XCTAssertTrue(estimateNote(app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Log Meal"].isHittable)
        save(app, "fat-row-after-yes-ax5")

        let amount = app.textFields["Olive Oil teaspoons"]
        XCTAssertTrue(scrollInCard(to: amount, in: app), "Amount missing")
        let increment = stepper(app, "Increment")
        XCTAssertTrue(scrollInCard(to: increment, in: app))
        increment.tap()
        XCTAssertEqual(amountValue(amount), "2.5")
        save(app, "fat-row-after-step-ax5")
    }

    func testSpaghettiCanBeSavedForNextTime() {
        let app = launch(mock: "spaghetti-meatballs", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        app.buttons["Edit foods"].tap()
        let name = app.textFields["Meal name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Spaghetti supper")
        app.typeText("\n")
        let editorSaveToggle = app.switches.matching(identifier: "Save to Meals").firstMatch
        XCTAssertTrue(scrollInCard(to: editorSaveToggle, in: app))
        XCTAssertTrue(editorSaveToggle.exists)
        // A tap on the row's centre does not flip a SwiftUI switch.
        editorSaveToggle.switches.firstMatch.tap()
        XCTAssertEqual(editorSaveToggle.value as? String, "1", "Save to Meals did not turn on")
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "about 2 tsp olive oil", in: app)
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20))
        let supper = MealUITestSupport.loggedMealRow("Spaghetti supper", occurrence: 0, in: app)
        XCTAssertEqual(MealUITestSupport.loggedMealRows("Spaghetti supper", in: app).count, 1)
        supper.tap()
        XCTAssertTrue(app.navigationBars["Meal Details"].waitForExistence(timeout: 10))
        for ingredient in ["Spaghetti, cooked", "Meatballs, beef, cooked", "Tomato sauce, canned", "Olive Oil"] {
            XCTAssertTrue(app.staticTexts[ingredient].waitForExistence(timeout: 10), "Missing meal snapshot: \(ingredient)")
        }
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.buttons["food-row-Spaghetti supper"].waitForExistence(timeout: 10))
        let search = app.searchFields["Search foods and meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Spaghetti supper")
        XCTAssertTrue(app.buttons["food-row-Spaghetti supper"].waitForExistence(timeout: 10))
    }

    func testPhotoMealCanBeSavedFromDetailsAndLoggedAgain() {
        let app = launch(mock: "spaghetti-meatballs", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        let saveToMeals = app.switches.matching(identifier: "Save to Meals").firstMatch
        XCTAssertTrue(saveToMeals.exists)
        XCTAssertEqual(saveToMeals.value as? String, "0")
        app.buttons["Log Meal"].tap()
        answerOilPrompt("No", adding: "about 2 tsp olive oil", in: app)

        let mealName = "Spaghetti and meatballs"
        let original = MealUITestSupport.loggedMealRow(mealName, occurrence: 0, in: app)
        let originalCalories = MealUITestSupport.calories(in: original)
        XCTAssertNotNil(originalCalories, original.label)
        original.tap()
        XCTAssertTrue(app.navigationBars["Meal Details"].waitForExistence(timeout: 10))
        for ingredient in ["Spaghetti, cooked", "Meatballs, beef, cooked", "Tomato sauce, canned"] {
            XCTAssertTrue(app.staticTexts[ingredient].waitForExistence(timeout: 10), "Missing meal snapshot: \(ingredient)")
        }
        XCTAssertFalse(oilLabel(app).exists, "No must log the meal without oil")
        let saveMeal = app.buttons["Save Meal"]
        XCTAssertTrue(saveMeal.waitForExistence(timeout: 10))
        saveMeal.tap()
        XCTAssertTrue(app.buttons["Edit Meal"].waitForExistence(timeout: 10))

        app.navigationBars.buttons.firstMatch.tap()
        let logAgain = app.buttons["Log Again"].firstMatch
        for _ in 0..<3 where !logAgain.exists {
            MealUITestSupport.revealLeadingSwipeAction(on: original)
            _ = logAgain.waitForExistence(timeout: 5)
        }
        XCTAssertTrue(logAgain.exists, "Log Again action did not appear")
        logAgain.tap()

        let rows = MealUITestSupport.loggedMealRows(mealName, in: app)
        _ = MealUITestSupport.loggedMealRow(mealName, occurrence: 1, in: app)
        XCTAssertEqual(rows.count, 2, "Log Again should add exactly one photo-meal row")
        XCTAssertEqual(MealUITestSupport.calories(in: rows.element(boundBy: 0)), originalCalories)
        XCTAssertEqual(MealUITestSupport.calories(in: rows.element(boundBy: 1)), originalCalories)

        app.buttons["Add Food"].tap()
        XCTAssertTrue(app.buttons["food-row-\(mealName)"].waitForExistence(timeout: 10))
    }

    func testSingleFoodAsksAboutOilAndLogsAsFood() {
        let app = launch(mock: "chain-caffe-latte", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.switches["Save to Meals"].exists)
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Skip", adding: "a tablespoon of olive oil", in: app)
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20))
        MealUITestSupport.loggedMealRow("Starbucks Caffè Latte", occurrence: 0, in: app).tap()
        XCTAssertFalse(app.navigationBars["Meal Details"].waitForExistence(timeout: 3))
    }

    func testDefaultMealNameTracksFoodRemoval() {
        let app = launch(mock: "typical-plate", pro: true)
        chooseLibraryPhoto(app)
        let summary = app.buttons["meal-photo-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 20))
        XCTAssertTrue(summary.label.contains("Grilled salmon"))
        XCTAssertTrue(summary.label.contains("Mixed salad"))
        app.buttons["Edit foods"].tap()
        let removedFood = app.staticTexts["Mixed salad"]
        XCTAssertTrue(scrollInCard(to: removedFood, in: app))
        removedFood.swipeLeft()
        app.buttons["Remove"].firstMatch.tap()
        app.buttons["Show less"].tap()
        XCTAssertFalse(summary.label.contains("Mixed salad"))
        XCTAssertTrue(summary.label.contains("Grilled salmon"))
        XCTAssertTrue(summary.label.contains("Brown rice"))
    }

    func testRetakeReturnsToCameraHint() {
        let app = launch(mock: "typical-plate", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        viewportButton(app, "Retake").tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["meal-photo-summary"].exists)
    }

    func testMealCardAtLargestAccessibilityTextSize() {
        let app = launch(
            mock: "typical-plate", pro: true,
            extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        save(app, "meal-card-ax5")
        XCTAssertTrue(app.buttons["Log Meal"].isHittable, "Log Meal must stay reachable in the compact card")
        let compactSaveToggle = app.switches.matching(identifier: "Save to Meals").firstMatch
        XCTAssertTrue(compactSaveToggle.exists)
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.staticTexts["Grilled salmon"].waitForExistence(timeout: 10))
        save(app, "meal-expanded-ax5")
        XCTAssertTrue(app.buttons["Log Meal"].isHittable)
        let editorSaveToggle = app.switches.matching(identifier: "Save to Meals").firstMatch
        XCTAssertTrue(scrollInCard(to: editorSaveToggle, in: app))
        XCTAssertTrue(editorSaveToggle.exists)
        save(app, "meal-save-toggle-ax5")
        app.buttons["Log Meal"].tap()
        answerOilPrompt("Yes", adding: "a tablespoon of olive oil", in: app, screenshot: "oil-question-ax5")
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10), "Yes should keep the editor open")
        save(app, "oil-after-yes-ax5")
        let oil = app.textFields.matching(NSPredicate(format: "label CONTAINS[c] %@", "oil teaspoons")).firstMatch
        XCTAssertTrue(scrollInCard(to: oil, in: app), "Oil amount missing")
        XCTAssertEqual(amountValue(oil), "3")
    }

    func testMealCardInDarkMode() {
        let app = launch(mock: "typical-plate", pro: true, extraArguments: ["-uiUserInterfaceStyle", "dark"])
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        save(app, "meal-card-dark")
        app.buttons["Edit foods"].tap()
        sleep(1)
        save(app, "meal-expanded-dark")
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10))
    }

    func testVolumeOnlyDrinkRequiresQuantity() {
        let app = launch(mock: "volume-only-drink", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Log Meal"].isEnabled, "Log must wait for a confirmed quantity")
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.staticTexts["About 250 ml. Enter how much you had."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Log Meal"].isEnabled)
    }

    // MARK: Fixes: prepared foods, household portions, chain items

    /// Opens the in-card editor for a mocked meal and waits until it is expanded.
    private func openEditor(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20), "Result card missing")
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10), "Card did not expand")
    }

    private func nutritionRow(_ app: XCUIApplication, startingWith calories: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "\(calories) kilocalories")).firstMatch
    }

    private func amountValue(_ field: XCUIElement) -> String {
        field.value as? String ?? ""
    }

    func testChainItemShowsOfficialEntryFirstWithGenericPartsBehindChangeFood() {
        let app = launch(mock: "chain-egg-white-grill", pro: true)
        chooseLibraryPhoto(app)
        openEditor(app)

        XCTAssertTrue(app.staticTexts["Chick-fil-A Egg White Grill"].exists, "The chain entry is the only item")
        XCTAssertFalse(app.staticTexts["English muffin"].exists, "Generic parts must not be separate rows")
        XCTAssertTrue(nutritionRow(app, startingWith: "300").waitForExistence(timeout: 5), "Official 300 kcal missing")
        let amount = app.textFields["Chick-fil-A Egg White Grill servings"]
        XCTAssertTrue(scrollInCard(to: amount, in: app), "Servings field missing")
        XCTAssertEqual(amountValue(amount), "1")
        XCTAssertTrue(app.buttons["Log Meal"].isEnabled)
        save(app, "mealphoto-chain-cfa")

        let change = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Chick-fil-A Egg White Grill matched to")).firstMatch
        XCTAssertTrue(scrollInCard(to: change, in: app))
        change.tap()
        XCTAssertTrue(app.navigationBars["Change food"].waitForExistence(timeout: 10), "Change food did not open")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "Parts of this item")).firstMatch.exists)
        XCTAssertTrue(app.buttons["Muffin, English"].exists, "Generic alternate missing behind Change food")
        XCTAssertTrue(app.buttons["Chicken breast, grilled without sauce, skin eaten"].exists)
        XCTAssertTrue(app.buttons["Search all foods"].exists, "The full search must stay reachable")
        save(app, "mealphoto-chain-cfa-alternates")
        app.buttons["Muffin, English"].tap()
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10))
        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Chick-fil-A Egg White Grill matched to Muffin, English")).firstMatch
                .waitForExistence(timeout: 10),
            "Choosing an alternate must replace the chain entry")
    }

    func testChainDrinkLogsOneServingWithoutAGramClaim() {
        let app = launch(mock: "chain-caffe-latte", pro: true)
        chooseLibraryPhoto(app)
        openEditor(app)

        XCTAssertTrue(app.staticTexts["Starbucks Caffè Latte"].exists)
        XCTAssertTrue(nutritionRow(app, startingWith: "190").waitForExistence(timeout: 5), "Official 190 kcal missing")
        let amount = app.textFields["Starbucks Caffè Latte servings"]
        XCTAssertTrue(scrollInCard(to: amount, in: app))
        XCTAssertEqual(amountValue(amount), "1")
        XCTAssertFalse(app.textFields["Starbucks Caffè Latte grams"].exists, "A volume serving must not offer grams")
        XCTAssertTrue(app.buttons["Log Meal"].isEnabled, "One official serving is ready to log")
        save(app, "mealphoto-chain-starbucks")
    }

    func testPreparedPancakesCountServingsOfOneHouseholdPancake() {
        let app = launch(mock: "pancakes-prepared", pro: true)
        chooseLibraryPhoto(app)
        openEditor(app)

        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label == %@", "Pancakes matched to Pancakes, plain")).firstMatch.exists,
            "Prepared pancakes, not the frozen row")
        let amount = app.textFields["Pancakes servings"]
        XCTAssertTrue(scrollInCard(to: amount, in: app), "Counted servings missing")
        XCTAssertEqual(amountValue(amount), "3")
        // FNDDS: 1 medium pancake is 50 g of a 282 kcal per 100 g food, so 141 kcal each and 423 for three.
        XCTAssertTrue(nutritionRow(app, startingWith: "423").waitForExistence(timeout: 5))
        save(app, "mealphoto-pancakes")
    }

    func testCreamerCountsTablespoons() {
        let app = launch(mock: "creamer-tbsp", pro: true)
        chooseLibraryPhoto(app)
        openEditor(app)

        let amount = app.textFields["Coffee creamer servings"]
        XCTAssertTrue(scrollInCard(to: amount, in: app))
        XCTAssertEqual(amountValue(amount), "1")
        XCTAssertTrue(nutritionRow(app, startingWith: "38").waitForExistence(timeout: 5), "1 tbsp (15 g) of 251 kcal per 100 g is 38 kcal")
        save(app, "mealphoto-creamer")
    }

    func testGenericLatteWithoutACountStillAsksForAnAmount() {
        let app = launch(mock: "generic-latte", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Log Meal"].isEnabled, "No count and no grams: the user must confirm a quantity")
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.staticTexts["About 350 ml. Enter how much you had."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Log Meal"].isEnabled)
    }

    func testEverydayFoodsKeepGramAmounts() {
        let app = launch(mock: "everyday-foods", pro: true)
        chooseLibraryPhoto(app)
        openEditor(app)

        let expected = [
            ("Dried cranberries", "40"),
            ("Banana", "118"),
            ("Saltine crackers", "15"),
            ("Greek yogurt", "170"),
            ("Cinnamon roll", "90")
        ]
        for (food, grams) in expected {
            let field = app.textFields["\(food) grams"]
            XCTAssertTrue(scrollInCard(to: field, in: app), "\(food) must stay a gram amount")
            XCTAssertEqual(amountValue(field), grams)
        }
        XCTAssertTrue(app.buttons["Log Meal"].isEnabled)
    }

    func testNotFoodFallsBackToManualLogging() {
        let app = launch(mock: "not-food", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["No meal found. Enter food manually or try another photo."].waitForExistence(timeout: 10),
            app.debugDescription
        )
        save(app, "meal-message-not-food")
        XCTAssertTrue(viewportButton(app, "Retake").exists, "Retake stays available")
        XCTAssertTrue(app.buttons["Enter manually"].exists, "Manual logging remains available")
        app.buttons["Enter manually"].tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 10), "Manual entry remains available")
        let createMeal = app.buttons["create-meal-row"]
        XCTAssertTrue(createMeal.waitForExistence(timeout: 10), "Manual opened from the camera lacks Create Meal")
        let name = app.textFields["Name"]
        name.tap()
        name.typeText("Camera soup")
        createMeal.tap()
        XCTAssertTrue(app.textFields["Meal name"].waitForExistence(timeout: 10))
        app.navigationBars.buttons["BackButton"].tap()
        XCTAssertTrue(createMeal.waitForExistence(timeout: 10))
        XCTAssertEqual(name.value as? String, "Camera soup")
    }

    func testErrorKeepsManualLoggingAvailable() {
        let app = launch(mock: "error", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["Meal photo scan didn't work. Enter foods manually or try another photo."].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Enter manually"].exists)
    }

    func testOfflineScanKeepsManualLoggingAvailable() {
        assertScanFailureKeepsManualLogging(
            mock: "error-offline",
            message: "You're offline. Enter foods manually, or try the photo again when you're connected.")
    }

    func testDailyLimitScanKeepsManualLoggingAvailable() {
        assertScanFailureKeepsManualLogging(
            mock: "error-daily-limit",
            message: "You've reached today's meal photo limit. Enter foods manually or try again tomorrow.")
    }

    func testRateLimitedScanKeepsManualLoggingAvailable() {
        assertScanFailureKeepsManualLogging(
            mock: "error-rate-limited",
            message: "Too many scans right now. Wait a minute and try again, or enter foods manually.")
    }

    func testTimeoutScanKeepsManualLoggingAvailable() {
        assertScanFailureKeepsManualLogging(
            mock: "error-timeout",
            message: "The scan took too long. Try again or enter foods manually.")
    }

    func testPackagedFoodSuggestsExactCameraScan() {
        let app = launch(mock: "packaged", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["This looks packaged. Scan its barcode or nutrition label with the camera."]
                .waitForExistence(timeout: 30)
        )
        XCTAssertTrue(app.buttons["Enter manually"].exists)
    }

    func testPackagedProductSearchExpandsInCameraAndLogs() {
        let app = launch(
            mock: "packaged-with-product",
            pro: true,
            extraArguments: [],
            foodSearchFixture: true
        )
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts["Looks like High Noon Peach Vodka Seltzer"].waitForExistence(timeout: 20))
        let secondResult = app.buttons["packaged-search-result-nature-valley-granola-bar"]
        XCTAssertTrue(secondResult.waitForExistence(timeout: 10), "Second result should be visible")
        let rows = [
            ("high-noon-peach", ["Vodka Seltzer Peach", "High Noon", "100 kcal"]),
            ("nature-valley-granola-bar", ["Oats 'n Honey Crunchy Granola Bars", "Nature Valley", "190 kcal"]),
            ("chobani-greek-yogurt", ["Greek Yogurt Strawberry", "Chobani", "140 kcal"])
        ]
        for (id, parts) in rows {
            let row = app.buttons["packaged-search-result-\(id)"]
            XCTAssertTrue(row.exists, id)
            for part in parts { XCTAssertTrue(row.label.contains(part), "\(id): \(row.label)") }
        }
        let card = app.descendants(matching: .any)["camera-result-card"].firstMatch.frame
        for element in [
            app.buttons["Scan barcode or label"], app.buttons["Enter manually"],
            app.buttons["packaged-search-result-chobani-greek-yogurt"]
        ] {
            XCTAssertTrue(card.contains(element.frame), "\(element.label) must show fully without scrolling: \(element.frame) in \(card)")
        }
        save(app, "packaged-search-light")

        secondResult.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Oats 'n Honey Crunchy Granola Bars"].exists)
        XCTAssertTrue(app.buttons["Details"].exists)
        let detailCard = app.descendants(matching: .any)["camera-result-card"].firstMatch.frame
        XCTAssertTrue(
            detailCard.contains(app.staticTexts["Servings"].frame), "The Servings section must sit inside the card, not be clipped")
        let cameraLog = app.buttons["Log"]
        XCTAssertTrue(cameraLog.waitForExistence(timeout: 10), "Selected result should expose camera Log action")
        XCTAssertTrue(cameraLog.isEnabled, "The selected result should be ready to log")
        save(app, "packaged-search-expanded-light")
        sleep(1)
        app.buttons["packaged-search-back"].tap()
        XCTAssertTrue(secondResult.waitForExistence(timeout: 10), "Results should return to the full list")
        sleep(1)
        secondResult.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        cameraLog.tap()
        XCTAssertTrue(app.staticTexts["Logged"].waitForExistence(timeout: 10))
        app.buttons["Close camera"].tap()
        // Add Food is still open over Today, and swipes would only scroll its list.
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 20))
        cancel.tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 20))
        XCTAssertTrue(scrollTo(app.staticTexts["Oats 'n Honey Crunchy Granola Bars"], in: app))

        app.terminate()
        let dark = launch(
            mock: "packaged-with-product",
            pro: true,
            extraArguments: ["-uiUserInterfaceStyle", "dark"],
            foodSearchFixture: true
        )
        chooseLibraryPhoto(dark)
        XCTAssertTrue(dark.buttons["packaged-search-result-nature-valley-granola-bar"].waitForExistence(timeout: 20))
        save(dark, "packaged-search-dark")
        dark.buttons["packaged-search-result-nature-valley-granola-bar"].tap()
        XCTAssertTrue(dark.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        save(dark, "packaged-search-expanded-dark")

        dark.terminate()
        let ax5 = launch(
            mock: "packaged-with-product",
            pro: true,
            extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"],
            foodSearchFixture: true
        )
        chooseLibraryPhoto(ax5)
        let ax5SecondResult = ax5.buttons["packaged-search-result-nature-valley-granola-bar"]
        XCTAssertTrue(ax5SecondResult.waitForExistence(timeout: 20))
        save(ax5, "packaged-search-ax5")
        ax5SecondResult.tap()
        XCTAssertTrue(ax5.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        save(ax5, "packaged-search-expanded-ax5")
    }

    func testPackagedRowsMorphToDetailAndBack() {
        let app = launch(mock: "packaged-with-product", pro: true, foodSearchFixture: true)
        chooseLibraryPhoto(app)
        let rows = ["high-noon-peach", "nature-valley-granola-bar", "chobani-greek-yogurt"]
        let second = app.buttons["packaged-search-result-nature-valley-granola-bar"]
        XCTAssertTrue(second.waitForExistence(timeout: 20))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'packaged-search-result-'")).count, rows.count)
        sleep(1)
        second.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        sleep(2)
        app.buttons["packaged-search-back"].tap()
        XCTAssertTrue(second.waitForExistence(timeout: 10), "Results should return to the full list")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'packaged-search-result-'")).count, rows.count)
        sleep(2)
    }

    func testPackagedStoreBrandFallsBackToGenericMatchesRankedWithNutritionFirst() {
        let app = launch(
            mock: "packaged-store-brand", pro: true, foodSearchFixture: true,
            searchPage: "packaged-fallback-page.json", exactSearch: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["Closest matches for Central Market Unsalted All-Natural Crunchy Peanut Butter"]
                .waitForExistence(timeout: 20),
            "A store brand with no branded match must still show the closest generic matches: \(app.debugDescription)")
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'packaged-search-result-'"))
        XCTAssertEqual(rows.count, 3, "The exact duplicate must collapse")
        XCTAssertFalse(app.buttons["packaged-search-result-usda-crunchy-duplicate"].exists)
        let withNutrition = app.buttons["packaged-search-result-usda-crunchy"]
        let withoutNutrition = app.buttons["packaged-search-result-central-market-no-nutrition"]
        XCTAssertTrue(withNutrition.label.contains("190 kcal"), withNutrition.label)
        XCTAssertTrue(withNutrition.label.contains("Generic"), withNutrition.label)
        XCTAssertTrue(withNutrition.label.contains("2 Tbsp (32 g)"), "Serving separates look-alike rows: \(withNutrition.label)")
        XCTAssertTrue(withoutNutrition.label.contains("Add nutrition"), withoutNutrition.label)
        XCTAssertFalse(withoutNutrition.label.contains("0 kcal"), withoutNutrition.label)
        XCTAssertLessThan(withNutrition.frame.minY, withoutNutrition.frame.minY, "Rows without nutrition rank last")
        save(app, "packaged-rows-light")

        app.terminate()
        let dark = launch(
            mock: "packaged-store-brand", pro: true, extraArguments: ["-uiUserInterfaceStyle", "dark"],
            foodSearchFixture: true, searchPage: "packaged-fallback-page.json", exactSearch: true)
        chooseLibraryPhoto(dark)
        XCTAssertTrue(dark.buttons["packaged-search-result-usda-crunchy"].waitForExistence(timeout: 20))
        sleep(1)
        save(dark, "packaged-rows-dark")
    }

    func testMissingNutritionDetailFitsInsideOneCard() {
        let app = launch(
            mock: "packaged-with-product", pro: true, foodSearchFixture: true,
            searchPage: "packaged-no-nutrition-page.json")
        chooseLibraryPhoto(app)
        let row = app.buttons["packaged-search-result-del-monte-corn"]
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        XCTAssertTrue(row.label.contains("Add nutrition"), row.label)
        XCTAssertFalse(row.label.contains("0 kcal"), "Missing nutrition must never read as 0 kcal: \(row.label)")
        save(app, "packaged-missing-nutrition-list")

        row.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        let card = app.descendants(matching: .any)["camera-result-card"].firstMatch
        let servings = app.staticTexts["Servings"]
        let total = app.staticTexts["105 g total"]
        let footer = app.buttons["Add nutrition"]
        _ = footer.waitForExistence(timeout: 10)
        save(app, "packaged-detail-light")
        for element in [servings, total, footer] {
            XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) missing")
            XCTAssertTrue(card.frame.contains(element.frame), "Detail must sit fully inside the card: \(element.frame) in \(card.frame)")
        }
        XCTAssertLessThanOrEqual(total.frame.maxY, footer.frame.minY, "The footer action must not cover the Servings content")
        XCTAssertEqual(footer.label, "Add nutrition")
        XCTAssertFalse(app.staticTexts["0 kcal"].exists)

        app.terminate()
        let dark = launch(
            mock: "packaged-with-product", pro: true, extraArguments: ["-uiUserInterfaceStyle", "dark"],
            foodSearchFixture: true, searchPage: "packaged-no-nutrition-page.json")
        chooseLibraryPhoto(dark)
        dark.buttons["packaged-search-result-del-monte-corn"].tap()
        XCTAssertTrue(dark.staticTexts["105 g total"].waitForExistence(timeout: 10))
        sleep(1)
        save(dark, "packaged-detail-dark")
    }

    func testShutterAfterFailedMealPhotoCapturesWithOwnCamera() {
        let app = launch(mock: "not-food", pro: true, delayMilliseconds: 3000, captureStill: true)
        chooseLibraryPhoto(app)
        let failure = app.staticTexts["No meal found. Enter food manually or try another photo."]
        XCTAssertTrue(failure.waitForExistence(timeout: 15))
        save(app, "failure-before-shutter")

        app.buttons["Photograph nutrition label"].tap()
        XCTAssertTrue(loadingOverlay(app).waitForExistence(timeout: 10), "The shutter must run our own capture and read the new photo")
        XCTAssertFalse(app.staticTexts["Camera capture is unavailable. Choose a photo from your library."].exists)
        XCTAssertFalse(app.staticTexts["Reading label…"].exists, "The card must not stay on a stale status")
        XCTAssertTrue(failure.waitForExistence(timeout: 15), "The new photo fails the same way and returns to the failure card")
        XCTAssertTrue(viewportButton(app, "Retake").exists)
        save(app, "failure-after-shutter")
    }

    func testRetakeAfterFailedMealPhotoReturnsToLiveHint() {
        let app = launch(mock: "not-food", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts["No meal found. Enter food manually or try another photo."].waitForExistence(timeout: 15))
        viewportButton(app, "Retake").tap()
        let hint = app.staticTexts["Scan a barcode or label, or snap your meal."]
        let simulatorHint = app.staticTexts["Camera unavailable. Choose a photo of a barcode or label, or a meal."]
        XCTAssertTrue(hint.waitForExistence(timeout: 10) || simulatorHint.waitForExistence(timeout: 3), "Retake must restore the live hint")
        XCTAssertFalse(app.staticTexts["No meal found. Enter food manually or try another photo."].exists)
        XCTAssertFalse(app.staticTexts["Reading label…"].exists)
        XCTAssertTrue(app.buttons["Photograph nutrition label"].isEnabled, "The shutter is ready for a new photo")
    }
    func testUnclearMealFallsBackToManualEntry() {
        let app = launch(mock: "unclear", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["Couldn't identify the meal. Enter foods manually or try another photo."]
                .waitForExistence(timeout: 30)
        )
        XCTAssertTrue(app.buttons["Enter manually"].exists)
    }

    func testExhaustedTrialShowsPaywall() {
        let app = launch(mock: "typical-plate", pro: false, trialUsed: 5)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(
            app.staticTexts["Meal photo estimates need Pro or an available free scan. You can still enter foods manually."]
                .waitForExistence(timeout: 30))
        app.buttons["Meal Photo with Pro"].tap()
        XCTAssertTrue(app.staticTexts["MACROS Pro"].waitForExistence(timeout: 10), "Paywall missing")
        save(app, "trial-paywall")
    }

    func testAvailableTrialCanEstimateFromCameraPhoto() {
        let app = launch(mock: "typical-plate", pro: false, trialUsed: 2)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "Free trial should permit an estimate")
    }

    func testContinueSendsThePhotoAndNeverAsksAgain() {
        let app = launch(mock: "typical-plate", pro: true, askConsent: true)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Permission sheet missing")
        XCTAssertFalse(loadingOverlay(app).exists, "Nothing is being sent while the question is open")
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "Continue must send the same photo")

        viewportButton(app, "Retake").tap()
        choosePhotoFromCamera(app)
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "Second photo should estimate directly")
        XCTAssertFalse(consentTitle(app).exists, "Continue is asked once")
    }

    func testNotNowSendsNothingKeepsTheFreeScanAndAsksAgain() {
        let app = launch(mock: "typical-plate", pro: false, trialUsed: 4, askConsent: true)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Permission sheet missing")
        app.buttons["Not Now"].tap()
        assertPhotoNotSent(app)
        save(app, "meal-consent-not-now")

        // With one free scan left, a paywall here would mean Not Now used it.
        viewportButton(app, "Retake").tap()
        choosePhotoFromCamera(app)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Not Now must ask again")
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "The last free scan should still work")
    }

    func testSwipingAwayThePermissionSheetActsLikeNotNow() {
        let app = launch(mock: "typical-plate", pro: true, askConsent: true)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Permission sheet missing")
        // A swipe on the one-line title travels too little to dismiss, so drag from it to the bottom of the screen.
        consentTitle(app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(
                forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)),
                withVelocity: .fast, thenHoldForDuration: 0)
        assertPhotoNotSent(app)

        viewportButton(app, "Retake").tap()
        choosePhotoFromCamera(app)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "A swipe must not count as permission")
    }

    func testExhaustedTrialShowsPaywallWithoutAskingPermission() {
        let app = launch(mock: "typical-plate", pro: false, trialUsed: 5, askConsent: true)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(app.buttons["Meal Photo with Pro"].waitForExistence(timeout: 30), "Paywall offer missing")
        XCTAssertFalse(consentTitle(app).exists, "Someone who cannot scan is not asked")
    }

    func testTurningMealPhotoEstimatesOffAsksAgain() {
        let app = launch(mock: "typical-plate", pro: true)
        app.buttons["Open settings"].firstMatch.tap()
        let toggle = app.switches["Meal photo estimates"]
        for _ in 0..<12 where !(toggle.exists && toggle.isHittable) { app.swipeUp() }
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "0")
        save(app, "meal-consent-settings-off")
        app.navigationBars.buttons.firstMatch.tap()

        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Off must ask before the next photo")
    }

    func testPermissionSheetAtDefaultTextSize() {
        assertPermissionSheetIsUsable(named: "meal-consent", extraArguments: [])
    }

    func testPermissionSheetScrollsAtLargestAccessibilityTextSize() {
        assertPermissionSheetIsUsable(
            named: "meal-consent-ax5",
            extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    /// The other tests skip the system picker, so only this one shows the sheet can follow the picker's dismissal.
    func testPermissionSheetAppearsAfterTheRealPhotosPickerCloses() {
        let app = launch(mock: "typical-plate", pro: true, askConsent: true, usesPhotosPicker: true)
        chooseLibraryPhoto(app, expectEstimation: false)
        // The picker's grid cells; the simulator's own sample photos have no barcode or label.
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20), app.debugDescription)
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 30), "Permission sheet missing after the picker")
        XCTAssertTrue(app.buttons["Continue"].isHittable)
        save(app, "meal-consent-after-picker")
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "Continue must send the picked photo")
    }

    func testPermissionSheetStaysAfterLeavingForTheHomeScreen() {
        let app = launch(mock: "typical-plate", pro: false, trialUsed: 4, askConsent: true)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Permission sheet missing")

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "The app did not leave the screen")
        app.activate()

        // A send without permission stops a debug build, so a running app with the question still open sent nothing.
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 10), "The question must still be open")
        XCTAssertFalse(loadingOverlay(app).exists)
        XCTAssertFalse(app.buttons["meal-photo-summary"].exists)
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "The last free scan should still work")
    }

    func testPermissionSheetInDarkMode() {
        assertPermissionSheetIsUsable(named: "meal-consent-dark", extraArguments: [], colorScheme: "dark")
    }

    // MARK: Helpers

    private func assertPermissionSheetIsUsable(named name: String, extraArguments: [String], colorScheme: String? = nil) {
        let app = launch(
            mock: "typical-plate", pro: true, extraArguments: extraArguments, askConsent: true, colorScheme: colorScheme)
        chooseLibraryPhoto(app, expectEstimation: false)
        XCTAssertTrue(consentTitle(app).waitForExistence(timeout: 20), "Permission sheet missing")
        XCTAssertTrue(app.buttons["Continue"].isHittable)
        XCTAssertTrue(app.buttons["Not Now"].isHittable)
        save(app, name)
        let link = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Privacy Policy'")).firstMatch
        let continueTop = app.buttons["Continue"].frame.minY
        for _ in 0..<8 where !(link.isHittable && link.frame.maxY <= continueTop) { app.swipeUp() }
        XCTAssertTrue(link.isHittable, "The text must scroll to the Privacy Policy link")
        XCTAssertLessThanOrEqual(link.frame.maxY, continueTop, "The buttons must not cover the text")
        save(app, "\(name)-end")
    }

    private func consentTitle(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts["Send meal photos to Google?"]
    }

    private func assertPhotoNotSent(_ app: XCUIApplication) {
        XCTAssertTrue(
            app.staticTexts["Photo not sent. You can enter foods manually, or scan a barcode or label."]
                .waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertFalse(consentTitle(app).exists)
        XCTAssertFalse(loadingOverlay(app).exists)
        XCTAssertFalse(app.buttons["meal-photo-summary"].exists)
        XCTAssertFalse(app.buttons["Meal Photo with Pro"].exists)
        XCTAssertTrue(app.buttons["Search"].exists)
        XCTAssertTrue(app.buttons["Enter manually"].exists)
        XCTAssertTrue(viewportButton(app, "Retake").exists)
    }

    private func answerOilPrompt(
        _ answer: String, adding addition: String, in app: XCUIApplication, screenshot: String? = nil
    ) {
        let prompt = app.alerts["Did you add oil, butter or dressing?"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 5), "Oil prompt missing")
        XCTAssertTrue(
            prompt.staticTexts["Cooking fat is hard to see in a photo. Yes adds \(addition) you can edit."].exists,
            prompt.debugDescription)
        if let screenshot { save(app, screenshot) }
        prompt.buttons[answer].tap()
    }

    private func estimateNote(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "estimated. Cooking fat")).firstMatch
    }

    private func stepper(_ app: XCUIApplication, _ direction: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", direction)).firstMatch
    }

    /// Checks the row without scrolling to it: its name, note and amount must already sit between the header and Log Meal.
    @discardableResult
    private func assertFatRowOnScreen(_ app: XCUIApplication, teaspoons: String) -> XCUIElement {
        let note = estimateNote(app)
        let amount = app.textFields["Olive Oil teaspoons"]
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Added fat row missing")
        let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: amount)
        XCTAssertEqual(XCTWaiter().wait(for: [shown], timeout: 5), .completed, "Added fat row is off screen")
        XCTAssertGreaterThanOrEqual(note.frame.minY, app.buttons["Show less"].frame.maxY, "Name is under the header")
        XCTAssertLessThanOrEqual(amount.frame.maxY, app.buttons["Log Meal"].frame.minY, "Amount is under Log Meal")
        XCTAssertEqual(amountValue(amount), teaspoons)
        XCTAssertEqual(app.keyboards.count, 0, "Yes must not open the keyboard")
        return amount
    }

    private func kilocalories(_ element: XCUIElement) throws -> Int {
        let number = try XCTUnwrap(element.label.split(separator: " ").first, element.label)
        return try XCTUnwrap(Int(number.filter(\.isNumber)), element.label)
    }

    private func launch(
        mock: String,
        pro: Bool,
        trialUsed: Int = 0,
        delayMilliseconds: Int = 800,
        extraArguments: [String] = [],
        foodSearchFixture: Bool = false,
        searchPage: String = "packaged-search-page.json",
        exactSearch: Bool = false,
        captureStill: Bool = false,
        askConsent: Bool = false,
        usesPhotosPicker: Bool = false,
        colorScheme: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments +=
            [
                "-MealPhotoMockResponse", mock,
                "-MealPhotoMockDelayMilliseconds", String(delayMilliseconds)
            ] + extraArguments
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = pro ? "1" : "0"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = String(trialUsed)
        if !usesPhotosPicker {
            app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = photoPath(packaged: foodSearchFixture)
        }
        if askConsent {
            app.launchEnvironment["MACROS_FIXTURE_MEAL_PHOTO_CONSENT"] = "ask"
        }
        if let colorScheme {
            app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = colorScheme
        }
        if extraArguments.contains("dark") {
            app.launchEnvironment["MACROS_FIXTURE_CAMERA_COLOR_SCHEME"] = "dark"
        }
        if foodSearchFixture {
            let fixtureDirectory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtureDirectory.path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] =
                fixtureDirectory.appending(path: "Fixtures/\(searchPage)").path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = exactSearch ? "1" : "0"
        }
        if captureStill {
            app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = photoPath(packaged: false)
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    /// Each failure keeps manual logging and Retake. The evidence file is named after the fixture.
    private func assertScanFailureKeepsManualLogging(mock: String, message: String) {
        let app = launch(mock: mock, pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts[message].waitForExistence(timeout: 30), app.debugDescription)
        XCTAssertTrue(app.buttons["Enter manually"].exists, "Manual logging remains available")
        XCTAssertTrue(viewportButton(app, "Retake").exists, "Retake stays available")
        save(app, "meal-\(mock)")
    }

    private func chooseLibraryPhoto(_ app: XCUIApplication, expectEstimation: Bool = true) {
        app.buttons["Add Food"].tap()
        XCTAssertFalse(app.staticTexts["Scan a meal"].exists, "The separate meal scan row must be gone")
        save(app, "add-food-no-meal-row")
        app.buttons["add-food-camera"].tap()
        let hint = app.staticTexts["Scan a barcode or label, or snap your meal."]
        let simulatorHint = app.staticTexts["Camera unavailable. Choose a photo of a barcode or label, or a meal."]
        XCTAssertTrue(
            hint.waitForExistence(timeout: 3) || simulatorHint.waitForExistence(timeout: 3),
            "Camera hint missing"
        )
        save(app, "camera-hint")
        choosePhotoFromCamera(app)
        if expectEstimation {
            save(app, "estimating-meal")
        }
    }

    private func choosePhotoFromCamera(_ app: XCUIApplication) {
        let more = app.buttons["More camera options"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "Camera options missing")
        more.tap()
        let photo = app.buttons["Choose a Photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "Camera library option missing")
        photo.tap()
    }

    /// Either message: the photo being checked on the phone, or the estimate running.
    private func loadingOverlay(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label IN {'Reading photo', 'Finding foods in your photo'}")).firstMatch
    }

    private func estimatingOverlay(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Finding foods in your photo'")).firstMatch
    }

    /// Camera-strip buttons share the strip's identifier, so they are found by label there; "Cancel" alone also matches the page behind.
    private func viewportButton(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == 'camera-viewport' AND label == %@", label)).firstMatch
    }

    /// A catalog match is titled "Olive Oil"; the built-in fallback is "Olive oil".
    private func oilLabel(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "olive oil")).firstMatch
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        // What Today shows depends on the hour, so the row can sit deeper than six swipes. The last row can rest under
        // the bottom bar and never become hittable, so existence is the condition, not hittability.
        for _ in 0..<12 where !element.exists { app.swipeUp() }
        return element.exists
    }

    private func replaceAmount(_ field: XCUIElement, with text: String, in app: XCUIApplication) {
        // A row scrolled under the card header still counts as hittable, and a tap there lands on Less.
        let headerBottom = app.buttons["Show less"].frame.maxY
        for _ in 0..<4 where field.frame.minY < headerBottom {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.425))
                .press(
                    forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)),
                    withVelocity: .default, thenHoldForDuration: 0.2)
        }
        // Focusing scrolls the row, so a second tap on the settled field puts the cursor after the digits.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5), "Amount field did not focus")
        sleep(1)
        app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            .coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + text)
    }

    /// The expanded card covers the top of the screen, so a plain screen swipe would start on the camera strip below it.
    private func scrollInCard(to element: XCUIElement, in app: XCUIApplication, reverse: Bool = false) -> Bool {
        // The list coasts about 135 pt after each drag, so a step plus the coast must stay shorter than the visible list
        // (about 416 pt on iPhone 17e), or a row clipped at one edge lands past the other.
        let lower = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        let upper = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.425))
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            let isAboveList = element.exists ? element.frame.midY < app.frame.midY : reverse
            let (start, end) = isAboveList ? (upper, lower) : (lower, upper)
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.2)
        }
        return element.exists && element.isHittable
    }

    /// The simulator app reads the host filesystem, so a temp copy of the bundled still is enough. Barcode scanning and OCR find nothing in these photos, so the DEBUG estimate fixture runs.
    private func photoPath(packaged: Bool) -> String {
        let name = packaged ? "seltzer-can" : "meal-plate"
        let source = Bundle(for: Self.self).url(forResource: name, withExtension: "jpg")!
        let destination = FileManager.default.temporaryDirectory.appending(path: "meal-photo-\(name).jpg")
        try? FileManager.default.removeItem(at: destination)
        try! FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        guard let evidenceDirectory else { return }
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "\(name).png"))
    }
}
