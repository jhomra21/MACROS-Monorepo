import UIKit
import Vision
import XCTest

final class WholeNumberRowsUITests: XCTestCase {
    private static let rowName = "Fractional test bowl"

    override func setUp() {
        continueAfterFailure = false
    }

    /// The fixture logs 247.2 kcal, 26.5 g protein, 0 g carbs and 14.9 g fat. Today's row must show whole numbers
    /// on screen, and its accessibility label must say the same numbers.
    func testTodayRowShowsWholeNumbersForFractionalFood() throws {
        let app = launchHome()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", Self.rowName)).firstMatch
        for _ in 0..<8 where !row.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Fractional row missing from Today")
        let image = row.screenshot().image
        // Saved before the assertions, so a failing run still leaves the image for review.
        try saveScreenshot(image, named: "today-fractional-row.png")

        let visibleText = try recognizedText(in: XCTUnwrap(image.cgImage)).lowercased()
        XCTAssertTrue(visibleText.contains("247 kcal"), "Visible row should show whole kcal: \(visibleText)")
        XCTAssertFalse(visibleText.contains("247.2"), "Visible row still shows decimal kcal: \(visibleText)")
        XCTAssertFalse(visibleText.contains("26.5") || visibleText.contains("14.9"), "Visible row shows decimal grams: \(visibleText)")
        XCTAssertTrue(
            row.label.contains("247 calories, 27 grams protein, 0 grams carbs, 15 grams fat"),
            "Row label should use whole numbers: \(row.label)"
        )
    }

    private func launchHome() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "0"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launchEnvironment["MACROS_FIXTURE_FRACTIONAL_FOOD"] = "1"
        app.launch()
        XCTAssertTrue(app.buttons["Share daily summary"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func saveScreenshot(_ image: UIImage, named name: String) throws {
        let root = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] ?? NSTemporaryDirectory()
        let directory = URL(fileURLWithPath: root, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try XCTUnwrap(image.pngData()).write(to: directory.appending(path: name))
    }

    private func recognizedText(in image: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
