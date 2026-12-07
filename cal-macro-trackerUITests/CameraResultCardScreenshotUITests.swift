import XCTest

/// Keeps before/after snapshots of camera food cards for visual review.
final class CameraResultCardScreenshotUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 300 }
        set { super.executionTimeAllowance = newValue }
    }

    func testCaptureCameraResultCardAppearances() throws {
        for appearance in ["light", "dark"] {
            let label = launchLabelResult(appearance: appearance)
            attachScreenshot(label, named: "label-result-\(appearance)")

            let details = label.buttons["Edit details"]
            XCTAssertTrue(details.waitForExistence(timeout: 10))
            details.tap()
            XCTAssertTrue(label.buttons["Show less"].waitForExistence(timeout: 10))
            attachScreenshot(label, named: "expanded-details-\(appearance)")

            let packaged = launchPackagedResult(appearance: appearance)
            XCTAssertTrue(packaged.buttons["packaged-search-result-nature-valley-granola-bar"].waitForExistence(timeout: 20))
            packaged.buttons["packaged-search-result-nature-valley-granola-bar"].tap()
            XCTAssertTrue(packaged.buttons["packaged-search-back"].waitForExistence(timeout: 10))
            attachScreenshot(packaged, named: "selected-packaged-result-\(appearance)")
        }

        let accessibility = launchLabelResult(appearance: "light", accessibilitySize: true)
        attachScreenshot(accessibility, named: "label-result-accessibility")
    }

    private func launchLabelResult(appearance: String, accessibilitySize: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        if accessibilitySize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments += ["-uiUserInterfaceStyle", appearance]
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_COLOR_SCHEME"] = appearance
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = fixturePath("oat-crunch-nutrition-label.png")
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        app.buttons["Photograph nutrition label"].tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 25), "Label result did not appear")
        return app
    }

    private func launchPackagedResult(appearance: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += [
            "-uiUserInterfaceStyle", appearance,
            "-MealPhotoMockResponse", "packaged-with-product",
            "-MealPhotoMockDelayMilliseconds", "800"
        ]
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = "0"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_COLOR_SCHEME"] = appearance
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = fixturePath("seltzer-can.jpg")
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = fixtures.appending(path: "packaged-search-page.json").path
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        app.buttons["More camera options"].tap()
        app.buttons["Choose a Photo"].tap()
        XCTAssertTrue(app.staticTexts["Looks like High Noon Peach Vodka Seltzer"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["packaged-search-result-nature-valley-granola-bar"].waitForExistence(timeout: 15))
        return app
    }

    private func fixturePath(_ name: String) -> String {
        let source = Bundle(for: Self.self).url(forResource: name, withExtension: nil)!
        let destination = FileManager.default.temporaryDirectory.appending(path: "camera-card-\(name)")
        try? FileManager.default.removeItem(at: destination)
        try! FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }

    private func attachScreenshot(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
