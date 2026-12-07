import OSLog
import XCTest

/// Photo-import path of the camera: result card, Details, focus a macro field, type, scroll.
final class CameraDetailsPerformanceUITests: XCTestCase {
    private let markers = Logger(subsystem: "perf.camera", category: "phase")

    override func setUp() {
        continueAfterFailure = false
    }

    /// Keep this UI path bounded; repeated measurements made five full edit-and-scroll cycles exceed the allowance.
    override var executionTimeAllowance: TimeInterval {
        get { 90 }
        set { super.executionTimeAllowance = newValue }
    }

    func testFocusTypeAndScrollInExpandedDetails() throws {
        let app = launchCameraWithLabelPhoto()
        let details = app.buttons["Edit details"]
        XCTAssertTrue(details.waitForExistence(timeout: 30), "Label result card never appeared")

        let editor = app.collectionViews["camera-result-card"]
        for _ in 0..<3 where editor.waitForExistence(timeout: 3) == false {
            details.tap()
        }
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "Inline editor missing")
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "Details form did not load")

        let focusStart = Date()
        name.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "Keyboard did not appear")
        let focusDuration = Date().timeIntervalSince(focusStart)
        mark("focused")

        let typeStart = Date()
        name.typeText(" Test")
        let typeDuration = Date().timeIntervalSince(typeStart)
        mark("typed")

        app.buttons["Done"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 10), "Keyboard did not dismiss")
        editor.swipeUp(velocity: .slow)
        editor.swipeDown(velocity: .slow)
        XCTAssertTrue(editor.exists, "Inline editor disappeared after scrolling")
        mark("scrolled")
        print("PERF_FOCUS \(String(format: "%.3f", focusDuration))s")
        print("PERF_TYPE \(String(format: "%.3f", typeDuration))s")
    }

    private func mark(_ name: String) {
        markers.notice("phase \(name, privacy: .public)")
    }

    private func launchCameraWithLabelPhoto() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = labelPhotoPath()
        app.launch()
        let camera = app.buttons["Camera"]
        XCTAssertTrue(camera.waitForExistence(timeout: 30), "Home did not load")
        camera.tap()
        let more = app.buttons["More camera options"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        let photo = app.buttons["Choose a Photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))
        photo.tap()
        return app
    }

    /// The simulator app reads the host filesystem, so a temp copy of the bundled still is enough.
    private func labelPhotoPath() -> String {
        let source = Bundle(for: Self.self).url(forResource: "oat-crunch-nutrition-label", withExtension: "png")!
        let destination = FileManager.default.temporaryDirectory.appending(path: "camera-perf-label.png")
        try? FileManager.default.removeItem(at: destination)
        try! FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }
}
