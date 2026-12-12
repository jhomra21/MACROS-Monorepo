import UIKit
import XCTest

final class GlassRingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Today's rings must still render and expand when two macros are past 100%. The over-goal fixture adds
    /// two chicken bowls, so the ring's calories must rise. Crops are saved for review in light and dark.
    func testTodayRingsRenderAndExpandOverGoal() throws {
        for scheme in ["light", "dark"] {
            let plain = launch(scheme: scheme, overGoal: false)
            let baseline = try calories(in: plain)
            plain.terminate()
            let app = launch(scheme: scheme, overGoal: true)
            let ring = ringButton(app)
            XCTAssertTrue(ring.waitForExistence(timeout: 30), "Ring missing in \(scheme)")
            let overGoal = try calories(in: app)
            XCTAssertGreaterThan(overGoal, baseline, "Over-goal fixture did not add calories in \(scheme)")

            try save(ring.screenshot().image, named: "today-over-\(scheme).png")
            // The ring's center toggles calories eaten and left, so tap its upper arc to expand.
            ring.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
            let expanded = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Collapse nutrition details'")).firstMatch
            XCTAssertTrue(expanded.waitForExistence(timeout: 5), "Ring did not expand in \(scheme)")
            try save(expanded.screenshot().image, named: "expanded-over-\(scheme).png")
            app.terminate()
        }
    }

    private func ringButton(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'nutrition details'")).firstMatch
    }

    private func calories(in app: XCUIApplication) throws -> Int {
        let ring = ringButton(app)
        XCTAssertTrue(ring.waitForExistence(timeout: 30), "Ring missing")
        let label = ring.label
        let match = try XCTUnwrap(label.firstMatch(of: /(\d+) calories/), "No calories in \(label)")
        return try XCTUnwrap(Int(match.1))
    }

    private func launch(scheme: String, overGoal: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = scheme
        if overGoal { app.launchEnvironment["MACROS_FIXTURE_OVER_GOAL"] = "1" }
        app.launch()
        return app
    }

    private func save(_ image: UIImage, named name: String) throws {
        let root = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] ?? NSTemporaryDirectory()
        let directory = URL(fileURLWithPath: root, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try XCTUnwrap(image.pngData()).write(to: directory.appending(path: name))
    }
}
