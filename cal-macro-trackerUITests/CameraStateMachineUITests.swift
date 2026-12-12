import XCTest

/// End-to-end checks for the camera state machine (docs/architecture/camera-state-machine.md). The simulator has no
/// live scanner, so these cover the paths a user reaches there; scanner-only failures are covered by FoodCameraFlowTests.
final class CameraStateMachineUITests: XCTestCase {
    private static let notFoodMessage = "No meal found. Enter food manually or try another photo."
    private static let hint = "Scan a barcode or label, or snap your meal."
    private static let simulatorHint = "Camera unavailable. Choose a photo of a barcode or label, or a meal."

    private var evidenceDirectory: URL? {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["MACROS_EVIDENCE_DIR"] ?? environment["TEST_RUNNER_MACROS_EVIDENCE_DIR"] else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 90 }
        set { super.executionTimeAllowance = newValue }
    }

    func testShutterAfterFailedMealPhotoReadsTheNewPhoto() {
        let app = launch(mock: "not-food", captureLabel: true)
        openCameraAndChooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts[Self.notFoodMessage].waitForExistence(timeout: 15))
        save(app, "failure-before-shutter")

        shutter(app).tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 20), "The shutter photo must produce a label result")
        XCTAssertFalse(app.staticTexts[Self.notFoodMessage].exists, "The old failure must be gone")
        XCTAssertFalse(app.staticTexts["Reading label…"].exists)
        XCTAssertTrue(viewportButton(app, "Retake").exists)
        save(app, "shutter-new-result")
    }

    func testRetakeAfterFailureThenShutterReadsTheNewPhoto() {
        let app = launch(mock: "not-food", captureLabel: true)
        openCameraAndChooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts[Self.notFoodMessage].waitForExistence(timeout: 15))

        let retake = viewportButton(app, "Retake")
        XCTAssertTrue(retake.waitForExistence(timeout: 10))
        sleep(1)
        retake.tap()
        XCTAssertTrue(hintExists(app), "Retake must restore the live hint")
        XCTAssertFalse(app.staticTexts[Self.notFoodMessage].exists)
        XCTAssertTrue(shutter(app).isEnabled)
        save(app, "retake-hint")

        shutter(app).tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.staticTexts[Self.notFoodMessage].exists)
    }

    func testPackagedListBackToCameraThenShutter() {
        let app = launch(mock: "packaged-with-product", captureLabel: true, foodSearch: true)
        openCameraAndChooseLibraryPhoto(app)
        let second = app.buttons["packaged-search-result-nature-valley-granola-bar"]
        XCTAssertTrue(second.waitForExistence(timeout: 20))
        second.tap()
        XCTAssertTrue(app.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        sleep(1)
        app.buttons["packaged-search-back"].tap()
        XCTAssertTrue(second.waitForExistence(timeout: 10), "Results should return to the list")
        sleep(1)

        app.buttons["Scan barcode or label"].tap()
        XCTAssertTrue(hintExists(app), "Scan barcode or label must return to the live camera")
        XCTAssertFalse(second.exists, "The packaged list must be gone")
        shutter(app).tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 20))
        XCTAssertFalse(second.exists)
        save(app, "packaged-back-shutter")
    }

    func testMealResultDetailsClosedThenRetakeThenShutter() {
        let app = launch(mock: "typical-plate", captureLabel: true)
        openCameraAndChooseLibraryPhoto(app)
        let summary = app.buttons["meal-photo-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 20))

        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10))
        app.buttons["Show less"].tap()
        XCTAssertTrue(summary.waitForExistence(timeout: 10))

        viewportButton(app, "Retake").tap()
        XCTAssertTrue(hintExists(app))
        XCTAssertFalse(summary.exists)
        shutter(app).tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 20), "The shutter works after details were opened and closed")
        XCTAssertFalse(summary.exists)
    }

    func testDoubleTapOnShutterCapturesOnce() {
        let app = launch(mock: "not-food", captureLabel: true)
        openCameraAndChooseLibraryPhoto(app)
        XCTAssertTrue(app.staticTexts[Self.notFoodMessage].waitForExistence(timeout: 15))

        let button = shutter(app)
        button.tap()
        if button.isHittable { button.tap() }
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 20))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == 'Edit details'")).count, 1)
        XCTAssertFalse(app.staticTexts["Couldn’t capture that photo. Try again or choose a photo from your library."].exists)
    }

    func testClosingDuringAnalysisThenReopeningStartsClean() {
        let app = launch(mock: "typical-plate", delayMilliseconds: 4000)
        openCameraAndChooseLibraryPhoto(app)
        XCTAssertTrue(viewportButton(app, "Cancel").waitForExistence(timeout: 10), "The analysis is running")

        app.buttons["Close camera"].tap()
        XCTAssertFalse(app.buttons["meal-photo-summary"].waitForExistence(timeout: 6), "A closed camera must not deliver a result")

        openCamera(app)
        XCTAssertTrue(hintExists(app), "A reopened camera starts at the live hint")
        XCTAssertFalse(app.buttons["meal-photo-summary"].exists)
        XCTAssertTrue(shutter(app).isEnabled)
        save(app, "reopened-clean")
    }

    /// A typed amount drives the visible result, and text that is not a usable amount blocks Log instead of saving the last good one.
    func testPackagedTypedServingsUpdateResultAndInvalidTextDisablesLog() {
        let app = launch(mock: "packaged-with-product", captureLabel: true, foodSearch: true)
        openCameraAndChooseLibraryPhoto(app)
        let result = app.buttons["packaged-search-result-nature-valley-granola-bar"]
        XCTAssertTrue(result.waitForExistence(timeout: 20))
        result.tap()
        let field = app.textFields["quantity-amount-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        let log = app.buttons["Log"]
        XCTAssertTrue(log.isEnabled)
        XCTAssertTrue(app.staticTexts["190 kcal"].exists)

        field.tap()
        field.typeText("2")
        XCTAssertTrue(app.staticTexts["380 kcal"].waitForExistence(timeout: 5), "The result must read the typed amount")
        XCTAssertTrue(log.isEnabled)

        field.typeText("001")
        XCTAssertFalse(log.isEnabled, "2001 servings is over the limit, so Log must not save an earlier amount")
        field.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(log.isEnabled, "200 servings is valid again")
        save(app, "packaged-typed-servings")
    }

    // MARK: Helpers

    private func launch(
        mock: String,
        delayMilliseconds: Int = 800,
        captureLabel: Bool = false,
        foodSearch: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-MealPhotoMockResponse", mock, "-MealPhotoMockDelayMilliseconds", String(delayMilliseconds)]
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = "0"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = fixturePath(foodSearch ? "seltzer-can.jpg" : "meal-plate.jpg")
        if captureLabel {
            app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = fixturePath("oat-crunch-nutrition-label.png")
        }
        if foodSearch {
            let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = directory.path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = directory.appending(path: "Fixtures/packaged-search-page.json").path
            app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = "0"
        }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func openCamera(_ app: XCUIApplication) {
        if app.buttons["add-food-camera"].waitForExistence(timeout: 5) == false { app.buttons["Add Food"].tap() }
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(hintExists(app), "Camera hint missing")
    }

    private func openCameraAndChooseLibraryPhoto(_ app: XCUIApplication) {
        openCamera(app)
        app.buttons["More camera options"].tap()
        let photo = app.buttons["Choose a Photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "Library option missing")
        photo.tap()
    }

    private func hintExists(_ app: XCUIApplication) -> Bool {
        app.staticTexts[Self.hint].waitForExistence(timeout: 10) || app.staticTexts[Self.simulatorHint].waitForExistence(timeout: 3)
    }

    private func shutter(_ app: XCUIApplication) -> XCUIElement {
        app.buttons["Photograph nutrition label"]
    }

    /// Camera-strip buttons share the strip's identifier, so they are found by label there.
    private func viewportButton(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == 'camera-viewport' AND label == %@", label)).firstMatch
    }

    /// The simulator app reads the host filesystem, so a temp copy of the bundled fixture is enough.
    private func fixturePath(_ name: String) -> String {
        let url = URL(fileURLWithPath: name)
        let source = Bundle(for: Self.self).url(forResource: url.deletingPathExtension().lastPathComponent, withExtension: url.pathExtension)!
        let destination = FileManager.default.temporaryDirectory.appending(path: "camera-state-\(name)")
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
