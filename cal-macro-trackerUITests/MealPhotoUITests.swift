import XCTest
import UIKit

/// Meal photo scanning against the DEBUG mock (no network): scan, review, edit, oil prompt, log.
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
            .appending(path: "build/evidence/2026-12-01-packaged-search", directoryHint: .isDirectory)
    }

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 90 }
        set { super.executionTimeAllowance = newValue }
    }

    func testScanEditOilPromptLogsToToday() throws {
        let app = launch(mock: "typical-plate", pro: true)
        chooseLibraryPhoto(app)

        XCTAssertTrue(app.staticTexts["Grilled salmon"].waitForExistence(timeout: 20), "Review screen missing")
        XCTAssertTrue(app.staticTexts["Brown rice"].exists)
        save(app, "review")

        let grams = app.textFields["Brown rice grams"]
        // The amount is right-aligned, so tap its trailing edge to put the cursor after the digits.
        grams.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        grams.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "150")
        save(app, "review-keyboard")
        app.buttons["Done"].tap()

        let salad = app.textFields["Mixed salad grams"]
        if !salad.isHittable { app.swipeUp() }
        salad.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        save(app, "review-keyboard-third")
        app.buttons["Done"].tap()

        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.alerts["Did you add oil, butter or dressing?"].waitForExistence(timeout: 5), "Oil prompt missing")
        save(app, "oil-prompt")
        app.alerts.buttons["Yes"].tap()
        save(app, "oil-after-yes")
        XCTAssertTrue(scrollTo(oilLabel(app), in: app), "Oil item missing")
        save(app, "oil-item")

        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["add-food-camera"].waitForNonExistence(timeout: 20), "Add Food did not close after logging")
        XCTAssertTrue(scrollTo(oilLabel(app), in: app), "Logged oil is missing from Today")
        XCTAssertTrue(
            scrollTo(app.staticTexts["Rice, brown, long-grain, cooked"], in: app),
            "Logged matched rice is missing from Today"
        )
    }

    func testReviewAtLargestAccessibilityTextSize() {
        let app = launch(
            mock: "typical-plate", pro: true,
            extraArguments: [
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
            ])
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts["Grilled salmon"].waitForExistence(timeout: 20))
        let logButton = app.buttons["Log Meal"]
        XCTAssertTrue(logButton.exists)
        XCTAssertTrue(app.textFields["Grilled salmon grams"].exists)
        save(app, "review-ax5")
        app.swipeUp()
        save(app, "review-ax5-amount")
        XCTAssertTrue(app.buttons["Log Meal"].isHittable)
    }

    func testReviewInDarkMode() {
        XCUIDevice.shared.appearance = .dark
        addTeardownBlock { XCUIDevice.shared.appearance = .light }
        let app = launch(mock: "typical-plate", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts["Grilled salmon"].waitForExistence(timeout: 20))
        save(app, "review-dark")
        app.swipeUp()
        save(app, "review-dark-total")
    }

    func testVolumeOnlyDrinkRequiresQuantity() {
        let app = launch(mock: "volume-only-drink", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts["Orange juice"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["About 250 ml. Enter how much you had."].exists)
        XCTAssertFalse(app.buttons["Log Meal"].isEnabled, "Log must wait for a confirmed quantity")
    }

    func testNotFoodFallsBackToManualLogging() {
        let app = launch(mock: "not-food", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["No meal found. Enter food manually or try another photo."].waitForExistence(timeout: 5),
            app.debugDescription
        )
        save(app, "fallback")
        XCTAssertTrue(app.buttons["Enter manually"].exists, "Manual logging remains available")
        app.buttons["Enter manually"].tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 10), "Manual entry remains available")
    }

    func testErrorKeepsManualLoggingAvailable() {
        let app = launch(mock: "error", pro: true)
        chooseLibraryPhoto(app)
        XCTAssertTrue(
            app.staticTexts["Meal photo scan didn't work. Enter foods manually or try another photo."].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Enter manually"].exists)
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
        XCTAssertTrue(app.staticTexts["Vodka Seltzer Peach"].exists)
        XCTAssertTrue(app.staticTexts["High Noon"].exists)
        XCTAssertTrue(app.staticTexts["100 kcal"].exists)
        XCTAssertTrue(app.staticTexts["Oats 'n Honey Crunchy Granola Bars"].exists)
        XCTAssertTrue(app.staticTexts["Nature Valley"].exists)
        XCTAssertTrue(app.staticTexts["190 kcal"].exists)
        XCTAssertTrue(app.staticTexts["Greek Yogurt Strawberry"].exists)
        XCTAssertTrue(app.staticTexts["Chobani"].exists)
        XCTAssertTrue(app.staticTexts["140 kcal"].exists)
        save(app, "packaged-search-light")

        secondResult.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Oats 'n Honey Crunchy Granola Bars"].exists)
        XCTAssertTrue(app.buttons["Details"].exists)
        let cameraLog = app.buttons["Log"]
        XCTAssertTrue(cameraLog.waitForExistence(timeout: 10), "Selected result should expose camera Log action")
        XCTAssertTrue(cameraLog.isEnabled, "The selected result should be ready to log")
        save(app, "packaged-search-expanded-light")
        app.buttons["packaged-search-back"].tap()
        XCTAssertTrue(secondResult.waitForExistence(timeout: 10), "Results should return to the full list")
        secondResult.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        cameraLog.tap()
        XCTAssertTrue(app.staticTexts["Logged"].waitForExistence(timeout: 10))
        app.buttons["Close camera"].tap()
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
        XCTAssertTrue(app.staticTexts["Grilled salmon"].waitForExistence(timeout: 30), "Free trial should permit an estimate")
    }

    // MARK: Helpers

    private func launch(
        mock: String,
        pro: Bool,
        trialUsed: Int = 0,
        extraArguments: [String] = [],
        foodSearchFixture: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments +=
            [
                "-MealPhotoMockResponse", mock,
                "-MealPhotoMockDelayMilliseconds", "800"
            ] + extraArguments
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = pro ? "1" : "0"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = String(trialUsed)
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = platePhotoPath()
        if extraArguments.contains("dark") {
            app.launchEnvironment["MACROS_FIXTURE_CAMERA_COLOR_SCHEME"] = "dark"
        }
        if foodSearchFixture {
            let fixtureDirectory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtureDirectory.path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] =
                fixtureDirectory.appending(path: "Fixtures/packaged-search-page.json").path
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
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
        let more = app.buttons["More camera options"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "Camera options missing")
        more.tap()
        let photo = app.buttons["Choose a Photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "Camera library option missing")
        photo.tap()
        if expectEstimation {
            save(app, "estimating-meal")
        }
    }

    /// A catalog match is titled "Olive Oil"; the built-in fallback is "Olive oil".
    private func oilLabel(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "olive oil")).firstMatch
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        for _ in 0..<6 where !element.exists { app.swipeUp() }
        return element.exists
    }

    /// A blank still ensures barcode scanning and OCR fail before the DEBUG estimate fixture runs.
    private func platePhotoPath() -> String {
        let destination = FileManager.default.temporaryDirectory.appending(path: "meal-photo-plate.png")
        let image = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
        }
        try! image.pngData()!.write(to: destination)
        return destination.path
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        guard name.hasPrefix("packaged-search") else { return }
        guard let evidenceDirectory else { return }
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "\(name).png"))
    }
}
