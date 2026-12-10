import UIKit
import XCTest

/// Prototype capture for the glass ring options. Run once per `TEST_RUNNER_MACROS_RING_STYLE` value (none, a, b).
final class RingStyleScreenshotUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 400 }
        set { super.executionTimeAllowance = newValue }
    }

    private var styleName: String {
        ProcessInfo.processInfo.environment["MACROS_RING_STYLE"].flatMap { $0.isEmpty ? nil : $0 } ?? "now"
    }

    func testCaptureRings() throws {
        for scheme in ["light", "dark"] {
            var app = launch(scheme: scheme, overGoal: false)
            let ring = ringButton(app)
            XCTAssertTrue(ring.waitForExistence(timeout: 30))
            settle()
            save(app, ring: ring, named: "today-\(scheme)")
            ring.tap()
            settle()
            save(app, ring: ringButton(app), named: "expanded-\(scheme)")
            app.terminate()

            app = launch(scheme: scheme, overGoal: true)
            XCTAssertTrue(ringButton(app).waitForExistence(timeout: 30))
            settle()
            save(app, ring: ringButton(app), named: "over-\(scheme)")
            app.terminate()
        }

        let camera = XCUIApplication()
        camera.launchArguments += ["-uiUserInterfaceStyle", "dark"]
        configure(camera)
        camera.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = try fixturePath("oat-crunch-nutrition-label.png")
        camera.launch()
        XCTAssertTrue(camera.buttons["Add Food"].waitForExistence(timeout: 30))
        camera.buttons["Add Food"].tap()
        camera.buttons["add-food-camera"].tap()
        XCTAssertTrue(camera.buttons["More camera options"].waitForExistence(timeout: 10))
        camera.buttons["Photograph nutrition label"].tap()
        XCTAssertTrue(camera.buttons["Edit details"].waitForExistence(timeout: 25))
        settle()
        save(camera, ring: nil, named: "camera-dark")
    }

    /// Repeatable animation for screen recording: collapse and expand the ring a few times.
    func testAnimateRing() throws {
        let app = launch(scheme: ProcessInfo.processInfo.environment["MACROS_RING_SCHEME"] ?? "dark", overGoal: false)
        let ring = ringButton(app)
        XCTAssertTrue(ring.waitForExistence(timeout: 30))
        settle()
        for _ in 0..<3 {
            ring.tap()
            Thread.sleep(forTimeInterval: 1.2)
        }
    }

    private func ringButton(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'nutrition details'")).firstMatch
    }

    private func settle() { Thread.sleep(forTimeInterval: 1.5) }

    private func configure(_ app: XCUIApplication) {
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "off"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        if let style = ProcessInfo.processInfo.environment["MACROS_RING_STYLE"] {
            app.launchEnvironment["MACROS_RING_STYLE"] = style
        }
    }

    private func launch(scheme: String, overGoal: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        configure(app)
        app.launchEnvironment["MACROS_FIXTURE_COLOR_SCHEME"] = scheme
        if overGoal { app.launchEnvironment["MACROS_FIXTURE_OVER_GOAL"] = "1" }
        app.launch()
        return app
    }

    private func save(_ app: XCUIApplication, ring: XCUIElement?, named name: String) {
        let screenshot = app.screenshot()
        write(screenshot.pngRepresentation, "\(styleName)-\(name)-full.png")
        guard let ring, let image = screenshot.image.cgImage else { return }
        let scale = CGFloat(image.width) / app.frame.width
        let frame = ring.frame.insetBy(dx: -10, dy: -10)
        let rect = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
        if let cropped = image.cropping(to: rect), let data = UIImage(cgImage: cropped).pngData() {
            write(data, "\(styleName)-\(name).png")
        }
    }

    private func write(_ data: Data, _ name: String) {
        guard let directory = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] else { return }
        try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        try? data.write(to: URL(fileURLWithPath: directory).appending(path: name))
    }

    private func fixturePath(_ name: String) throws -> String {
        let source = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: nil))
        let destination = FileManager.default.temporaryDirectory.appending(path: "ring-\(name)")
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }
}
