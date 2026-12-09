import UIKit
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
        let label = launchLabelResult(appearance: "dark")
        attachScreenshot(label, named: "label-result-dark")
        let labelGap = footnoteToFooterGap(label, button: "Edit details")

        let details = label.buttons["Edit details"]
        XCTAssertTrue(details.waitForExistence(timeout: 10))
        details.tap()
        XCTAssertTrue(label.buttons["Show less"].waitForExistence(timeout: 10))
        attachScreenshot(label, named: "expanded-details-dark")

        let packaged = launchPackagedResult(appearance: "dark")
        XCTAssertTrue(packaged.buttons["packaged-search-result-nature-valley-granola-bar"].waitForExistence(timeout: 20))
        packaged.buttons["packaged-search-result-nature-valley-granola-bar"].tap()
        XCTAssertTrue(packaged.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        attachScreenshot(packaged, named: "selected-packaged-result-dark")
        let packagedGap = footnoteToFooterGap(packaged, button: "Details")
        print("FOOTNOTE_GAPS label \(labelGap) packaged \(packagedGap)")
        XCTAssertEqual(labelGap, packagedGap, accuracy: 2, "The servings footnote sits the same distance above the footer in every state")

        let accessibility = launchLabelResult(appearance: "dark", accessibilitySize: true)
        attachScreenshot(accessibility, named: "label-result-accessibility")
        let kcal = accessibility.staticTexts.matching(NSPredicate(format: "label CONTAINS '190 kcal'")).firstMatch
        XCTAssertLessThanOrEqual(
            kcal.frame.maxY, accessibility.buttons["Edit details"].frame.minY, "The footer must not cover the kcal line")
    }

    func testCaptureMissingNutrientsLabel() throws {
        let label = launchLabelResult(appearance: "dark", image: missingNutrientsLabelPath())
        XCTAssertFalse(label.buttons["Log"].exists, "A label with missing nutrients offers only Edit details")
        attachScreenshot(label, named: "label-missing-nutrients-dark")
    }

    private func launchLabelResult(appearance: String, accessibilitySize: Bool = false, image: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if accessibilitySize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments += ["-uiUserInterfaceStyle", appearance]
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = image ?? fixturePath("oat-crunch-nutrition-label.png")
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

    /// A label that lists calories, fat and carbohydrate but no protein, so the card asks for review.
    private func missingNutrientsLabelPath() -> String {
        let size = CGSize(width: 900, height: 1100)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let lines = [
                ("Nutrition Facts", 64), ("Serving size 1 cup (40g)", 44), ("Calories 190", 64),
                ("Total Fat 3g", 44), ("Sodium 150mg", 44), ("Total Carbohydrate 36g", 44), ("Total Sugars 8g", 44)
            ]
            for (index, line) in lines.enumerated() {
                (line.0 as NSString).draw(
                    at: CGPoint(x: 60, y: 60 + index * 130),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: CGFloat(line.1)), .foregroundColor: UIColor.black]
                )
            }
        }
        let destination = FileManager.default.temporaryDirectory.appending(path: "camera-card-missing-nutrients.png")
        try! image.pngData()!.write(to: destination)
        return destination.path
    }

    private func footnoteToFooterGap(_ app: XCUIApplication, button title: String) -> CGFloat {
        let footnote = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'total'")).firstMatch
        let button = app.buttons[title]
        XCTAssertTrue(footnote.exists && button.exists)
        return button.frame.minY - footnote.frame.maxY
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
