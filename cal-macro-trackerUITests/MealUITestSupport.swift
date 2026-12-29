import XCTest

enum MealUITestSupport {
    static func loggedMealRows(_ name: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "log-entry-", name)
        )
    }

    static func loggedMealRow(
        _ name: String,
        occurrence: Int,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let row = loggedMealRows(name, in: app).element(boundBy: occurrence)
        for _ in 0..<10 where !row.waitForExistence(timeout: 2) {
            scrollUpOneStep(in: app)
        }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "\(name) row \(occurrence) missing on Today", file: file, line: line)
        // A row can count as hittable while its centre, where taps and swipes land, is still below the bottom buttons.
        let bottomBar = app.buttons["Add Food"]
        for _ in 0..<10 where !(row.isHittable && row.frame.midY < bottomBar.frame.minY) {
            scrollUpOneStep(in: app)
        }
        XCTAssertTrue(row.isHittable, "\(name) row \(occurrence) is not reachable on Today", file: file, line: line)
        return row
    }

    static func scrollUpUntilHittable(_ element: XCUIElement, in app: XCUIApplication, attempts: Int = 12) -> Bool {
        for _ in 0..<attempts where !(element.exists && element.isHittable) {
            scrollUpOneStep(in: app)
        }
        return element.exists && element.isHittable
    }

    static func revealLeadingSwipeAction(on row: XCUIElement) {
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end)
    }

    /// Starts above the keyboard, which covers roughly the bottom 40% of the screen and would swallow the drag.
    private static func scrollUpOneStep(in app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.2)
    }

    static func calories(in row: XCUIElement) -> String? {
        guard let range = row.label.range(of: #"\d+(?:\.\d+)? calories"#, options: .regularExpression) else { return nil }
        return String(row.label[range])
    }
}
