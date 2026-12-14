import XCTest

/// The Today ring legend (Protein / Carbs / Fat "left of" readout) is one row of three columns at normal text
/// sizes and one macro per row at accessibility sizes, in light and dark.
final class TodayLegendReflowUITests: XCTestCase {
    private struct Size {
        let name: String
        let category: String?
        let isStacked: Bool
    }

    private static let sizes = [
        Size(name: "default", category: nil, isStacked: false),
        Size(name: "ax3", category: "UICTContentSizeCategoryAccessibilityL", isStacked: true),
        Size(name: "ax5", category: "UICTContentSizeCategoryAccessibilityXXXL", isStacked: true)
    ]

    override func setUp() {
        continueAfterFailure = false
    }

    func testDefaultLight() { checkLegend(size: Self.sizes[0], scheme: "light") }
    func testDefaultDark() { checkLegend(size: Self.sizes[0], scheme: "dark") }
    func testAX3Light() { checkLegend(size: Self.sizes[1], scheme: "light") }
    func testAX3Dark() { checkLegend(size: Self.sizes[1], scheme: "dark") }
    func testAX5Light() { checkLegend(size: Self.sizes[2], scheme: "light") }
    func testAX5Dark() { checkLegend(size: Self.sizes[2], scheme: "dark") }

    private func checkLegend(size: Size, scheme: String) {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = scheme
        if let category = size.category {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", category]
        }
        app.launch()
        defer { app.terminate() }

        let toggle = app.buttons["ring-center-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 30), "Today did not load")
        toggle.tap()
        XCTAssertTrue(app.buttons["Show calories eaten"].waitForExistence(timeout: 3))

        let protein = legend(app, "Protein")
        let carbs = legend(app, "Carbs")
        let fat = legend(app, "Fat")
        for _ in 0..<6 where protein.exists == false || fat.exists == false {
            scroll(app)
        }
        XCTAssertTrue(protein.exists && carbs.exists && fat.exists, "Legend missing at \(size.name)")

        attach(app, "legend-\(size.name)-\(scheme)")

        let window = app.windows.firstMatch.frame
        let frames = [protein, carbs, fat].map(\.frame)
        for frame in frames {
            XCTAssertGreaterThanOrEqual(frame.minX, window.minX - 1)
            XCTAssertLessThanOrEqual(frame.maxX, window.maxX + 1)
        }
        if size.isStacked {
            XCTAssertLessThan(frames[0].maxY, frames[1].minY + 1, "Protein is not above Carbs")
            XCTAssertLessThan(frames[1].maxY, frames[2].minY + 1, "Carbs is not above Fat")
            XCTAssertEqual(frames[0].minX, frames[2].minX, accuracy: 1, "Rows are not aligned")
            XCTAssertGreaterThan(frames[0].width, window.width * 0.8, "Row is not full width")
        } else {
            XCTAssertEqual(frames[0].minY, frames[1].minY, accuracy: 1, "Default size lost its single row")
            XCTAssertEqual(frames[1].minY, frames[2].minY, accuracy: 1, "Default size lost its single row")
            XCTAssertLessThan(frames[0].minX, frames[1].minX)
            XCTAssertLessThan(frames[1].minX, frames[2].minX)
        }


        carbs.tap()
        XCTAssertTrue(
            app.descendants(matching: .any).matching(
                NSPredicate(format: "label BEGINSWITH 'Carbs, ' AND value == 'Selected'")
            ).firstMatch.waitForExistence(timeout: 3), "Tapping a legend row did not select it")
    }

    private func legend(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS 'grams left'", "\(title), ")
        ).firstMatch
    }

    private func scroll(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.7))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.25)))
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
