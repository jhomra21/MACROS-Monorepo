import UIKit
import XCTest

/// Marketing captures (TikTok). Each test reads the JSON spec named by TEST_RUNNER_MACROS_CAPTURE_SPEC and writes
/// full-resolution PNGs into TEST_RUNNER_MACROS_CAPTURE_OUT. Run via tools/captures/run.sh; see captures/2026-12-20/README.md.
final class TikTokCaptureUITests: XCTestCase {
    private lazy var spec: [String: Any] = {
        let path = ProcessInfo.processInfo.environment["MACROS_CAPTURE_SPEC"] ?? ""
        let data = FileManager.default.contents(atPath: path) ?? Data()
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }()

    override func setUp() { continueAfterFailure = false }

    override var executionTimeAllowance: TimeInterval {
        get { 120 }
        set { super.executionTimeAllowance = newValue }
    }

    func testSavedMeal() throws {
        let meal = try XCTUnwrap(spec["savedMeal"] as? [String: Any], "spec.savedMeal missing")
        let name = try XCTUnwrap(meal["name"] as? String)
        let app = launch()
        app.buttons["Add Food"].tap()
        let row = app.buttons["food-row-\(name)"]
        // On Device lists recents alphabetically and lazily; scroll to the saved meal, no typing.
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp() }
        XCTAssertTrue(row.exists && row.isHittable, "Saved meal row missing in Add Food")
        row.tap()
        XCTAssertTrue(app.buttons["Log Meal"].waitForExistence(timeout: 10))
        save(app, "saved-meal-detail")
        app.buttons["Log Meal"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 10), "Logged meal missing on Today")
        dismissFirstFoodCard(app)
        save(app, "saved-meal-today")
    }

    func testMealPhoto() throws {
        let app = launch(
            extraArguments: ["-MealPhotoMockResponse", "capture-spec", "-MealPhotoMockDelayMilliseconds", "500"],
            cameraImage: try imagePath(key: "mealPhotoImage", fallback: "meal-plate.jpg"))
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        let more = app.buttons["More camera options"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        app.buttons["Choose a Photo"].tap()
        XCTAssertTrue(app.buttons["meal-photo-summary"].waitForExistence(timeout: 30), "Estimate card missing")
        sleep(1)
        save(app, "meal-photo-result")
        app.buttons["Edit foods"].tap()
        XCTAssertTrue(app.buttons["Show less"].waitForExistence(timeout: 10))
        // spec.mealPhotoEdits ([{name, grams}]) sets the post's amount through the card's own amount field.
        for edit in spec["mealPhotoEdits"] as? [[String: Any]] ?? [] {
            let name = try XCTUnwrap(edit["name"] as? String)
            let grams = try XCTUnwrap((edit["grams"] as? NSNumber)?.stringValue)
            let field = app.textFields["\(name) grams"]
            for _ in 0..<6 where !(field.exists && field.isHittable) {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
            }
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + grams)
            app.buttons["Done"].tap()
        }
        sleep(1)
        save(app, "meal-photo-result-expanded")
    }

    func testLabelScan() throws {
        let label = try labelImagePath()
        let app = launch(captureImage: label)
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        app.buttons["Photograph nutrition label"].tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 25), "Label result missing")
        sleep(1)
        save(app, "label-scan-result")
    }

    func testTodayRings() throws {
        let app = launch()
        sleep(2)
        dismissFirstFoodCard(app)
        save(app, "today-rings")
    }

    // MARK: Helpers

    private func launch(extraArguments: [String] = [], cameraImage: String? = nil, captureImage: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += extraArguments
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = "0"
        // One-day history: no streak row or demo-history badges beside the specified foods.
        app.launchEnvironment["MACROS_FIXTURE_STREAK_DAYS"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_CAPTURE_SPEC"] = ProcessInfo.processInfo.environment["MACROS_CAPTURE_SPEC"]
        if let cameraImage { app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = cameraImage }
        if let captureImage { app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = captureImage }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    /// `spec[key]` is an absolute path to a photo; without it the bundled fixture is copied to a temp file.
    private func imagePath(key: String, fallback: String) throws -> String {
        if let path = spec[key] as? String { return path }
        let source = try XCTUnwrap(Bundle(for: Self.self).url(forResource: fallback, withExtension: nil))
        let destination = FileManager.default.temporaryDirectory.appending(path: "capture-\(fallback)")
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }

    /// `spec.label.image` is a label photo; otherwise `spec.label.render` draws a plain Nutrition Facts panel from the numbers.
    private func labelImagePath() throws -> String {
        let label = try XCTUnwrap(spec["label"] as? [String: Any], "spec.label missing")
        if let path = label["image"] as? String { return path }
        let render = try XCTUnwrap(label["render"] as? [String: Any], "spec.label.image or spec.label.render required")
        func number(_ key: String) -> String { "\((render[key] as? NSNumber)?.doubleValue.formatted() ?? "0")" }
        let serving = render["serving"] as? String ?? "1 serving"
        let lines: [(String, CGFloat)] = [
            (render["name"] as? String ?? "Product", 56), ("Nutrition Facts", 64), ("Serving size \(serving)", 44),
            ("Calories \(number("calories"))", 64),
            ("Total Fat \(number("fat"))g", 44), ("Total Carbohydrate \(number("carbs"))g", 44),
            ("Protein \(number("protein"))g", 44)
        ]
        let size = CGSize(width: 1000, height: 1100)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            for (index, line) in lines.enumerated() {
                (line.0 as NSString).draw(
                    at: CGPoint(x: 150, y: 60 + CGFloat(index) * 150),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: line.1), .foregroundColor: UIColor.black])
            }
        }
        let destination = FileManager.default.temporaryDirectory.appending(path: "capture-label.png")
        try image.pngData()!.write(to: destination)
        return destination.path
    }

    /// The one-day-history fixture shows a "first food" and goal cards on Today; close them before a Today shot.
    private func dismissFirstFoodCard(_ app: XCUIApplication) {
        let close = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'dismiss' OR label CONTAINS[c] 'close'")).firstMatch
        for _ in 0..<3 where close.waitForExistence(timeout: 3) {
            close.tap()
            sleep(1)
        }
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        let directory = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["MACROS_CAPTURE_OUT"] ?? NSTemporaryDirectory(), isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: directory.appending(path: "\(name).png"))
    }
}
