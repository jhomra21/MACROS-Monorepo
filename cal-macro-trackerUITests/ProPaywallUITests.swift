import XCTest
import UIKit

/// The paywall must show every plan, the CTA and the required legal links without scrolling at default text size.
final class ProPaywallUITests: XCTestCase {
    private var evidenceDirectory: URL? {
        ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 90 }
        set { super.executionTimeAllowance = newValue }
    }

    func testPaywallFitsWithoutScrolling() {
        let app = launchPaywall()
        for plan in ["yearly", "monthly", "lifetime"] {
            XCTAssertTrue(app.buttons["pro.plan.\(plan)"].isHittable, "\(plan) row not hittable")
        }
        XCTAssertTrue(ctaIsHittable(app), "CTA not hittable")
        XCTAssertTrue(app.links["Terms of Use"].isHittable, "Terms not hittable")
        XCTAssertTrue(app.links["Privacy Policy"].isHittable, "Privacy not hittable")
        save(app, "paywall")
    }

    func testSettingsPaywallScreenshot() {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "0"
        app.launch()
        XCTAssertTrue(app.buttons["Open settings"].waitForExistence(timeout: 30))
        app.buttons["Open settings"].tap()
        let proRow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'MACROS Pro'")).firstMatch
        XCTAssertTrue(proRow.waitForExistence(timeout: 10))
        proRow.tap()
        XCTAssertTrue(app.staticTexts["MACROS Pro"].waitForExistence(timeout: 10))
        for plan in ["yearly", "monthly", "lifetime"] {
            XCTAssertTrue(app.buttons["pro.plan.\(plan)"].isHittable)
        }
        XCTAssertTrue(ctaIsHittable(app))
        XCTAssertTrue(app.links["Terms of Use"].isHittable)
        XCTAssertTrue(app.links["Privacy Policy"].isHittable)
        save(app, "settings-paywall")
    }

    func testPaywallAtLargestAccessibilityTextSizeStillScrollsToLegalLinks() {
        let app = launchPaywall(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        XCTAssertTrue(app.buttons["pro.plan.yearly"].exists)
        save(app, "paywall-ax5")
        for _ in 0..<6 where !app.links["Privacy Policy"].isHittable { app.swipeUp() }
        XCTAssertTrue(app.links["Privacy Policy"].isHittable, "Privacy not reachable by scrolling")
    }

    private func ctaIsHittable(_ app: XCUIApplication) -> Bool {
        app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Subscribe for' OR label BEGINSWITH 'Buy lifetime' OR label == 'Start Free Trial'")
        )
        .firstMatch.isHittable
    }

    private func launchPaywall(arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += arguments
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "0"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = "5"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_IMAGE"] = blankPhotoPath()
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        let more = app.buttons["More camera options"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "Camera options missing")
        more.tap()
        let photo = app.buttons["Choose a Photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "Camera library option missing")
        photo.tap()
        let offer = app.buttons["Meal Photo with Pro"]
        XCTAssertTrue(offer.waitForExistence(timeout: 15), "Meal photo paywall offer missing")
        // At accessibility text sizes the result card is capped at a share of the screen and scrolls. The offer
        // exists and reports hittable while its centre is clipped away and covered by the camera strip, so a blind
        // tap lands on "Scan again". Scroll with short drags (a swipe flings it past the card) until the whole
        // button is inside the card.
        let card = app.scrollViews["camera-result-card"]
        for _ in 0..<6 where !card.frame.contains(offer.frame) {
            let from = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: offer.frame.minY < card.frame.minY ? 0.3 : 0.7))
            let to = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: offer.frame.minY < card.frame.minY ? 0.7 : 0.3))
            from.press(forDuration: 0.1, thenDragTo: to)
        }
        XCTAssertTrue(card.frame.contains(offer.frame), "Meal photo paywall offer not reachable by scrolling the result card")
        offer.tap()
        XCTAssertTrue(app.staticTexts["MACROS Pro"].waitForExistence(timeout: 10), "Paywall missing")
        XCTAssertTrue(app.buttons["pro.plan.lifetime"].waitForExistence(timeout: 15), "Plans missing")
        return app
    }

    private func blankPhotoPath() -> String {
        let destination = FileManager.default.temporaryDirectory.appending(path: "paywall-meal-photo.png")
        let image = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
        }
        try! image.pngData()!.write(to: destination)
        return destination.path
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        guard let evidenceDirectory else { return }
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "\(name).png"))
    }
}
