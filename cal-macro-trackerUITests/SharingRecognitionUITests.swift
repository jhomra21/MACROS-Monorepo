import XCTest

final class SharingRecognitionUITests: XCTestCase {
    private var exportDirectory: URL {
        let root = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] ?? "/tmp/macros-share-p2-exports"
        return URL(fileURLWithPath: root, isDirectory: true).appending(path: "share-exports")
    }

    override func setUp() {
        continueAfterFailure = false
    }

    func testRowsAndPersonScreenShowBadgeAndStreak() {
        let app = launch(badgeDays: 30)
        openDashboard(app)

        let alex = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "30-day badge, 34-day streak")).firstMatch
        XCTAssertTrue(alex.waitForExistence(timeout: 10), "Alex's badge and streak missing from the list row")
        let sam = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "7-day badge, 12-day streak as of")).firstMatch
        XCTAssertTrue(sam.exists, "Sam's stale streak must say when it was true")

        alex.tap()
        let line = app.descendants(matching: .any)["person-recognition"]
        XCTAssertTrue(line.waitForExistence(timeout: 10), "Person screen has no streak section")
        XCTAssertEqual(line.label, "30-day badge, 34-day streak")
        let protein = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Protein, 132 grams")).firstMatch
        XCTAssertTrue(protein.waitForExistence(timeout: 10), "Today's shared macros never loaded")
        save(app, "shared-person-today")
    }

    func testPersonScreenStaysReadableAtAccessibilitySize() {
        let app = launch(badgeDays: 30, contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        openDashboard(app)
        let alex = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "34-day streak")).firstMatch
        XCTAssertTrue(alex.waitForExistence(timeout: 10))
        alex.tap()
        let line = app.descendants(matching: .any)["person-recognition"]
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(line.frame.height, 40)
        XCTAssertLessThanOrEqual(line.frame.width, app.windows.firstMatch.frame.width)
    }

    func testSettingsPickerListsEarnedBadgesAndNone() {
        let app = launch(badgeDays: 30)
        openSettings(app)

        let picker = app.buttons["sharing-badge-picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Badge picker missing")
        picker.tap()
        for option in ["Highest earned", "7-day badge", "30-day badge", "None"] {
            XCTAssertTrue(app.buttons[option].waitForExistence(timeout: 5), "\(option) missing")
        }
        XCTAssertFalse(app.buttons["365-day badge"].exists, "Unearned badges must not be offered")
        app.buttons["7-day badge"].tap()
        XCTAssertTrue(app.switches["sharing-streak-toggle"].exists)
        XCTAssertEqual(app.switches["sharing-streak-toggle"].value as? String, "1", "Streak is shown by default")
    }

    func testShareCardExportsWithChosenBadge() throws {
        let app = launch(badgeDays: 30, opensShareFromHome: true)
        app.buttons["Share daily summary"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Post an image")).firstMatch.tap()
        let picker = app.buttons["share-badge-picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Badge picker missing on the share card")
        picker.tap()
        app.buttons["30-day badge"].tap()

        let file = exportDirectory.appending(path: "Story-Macros-badge.png")
        try? FileManager.default.removeItem(at: file)
        app.buttons["share-submit"].tap()
        let exported = NSPredicate { _, _ in FileManager.default.fileExists(atPath: file.path) }
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: exported, object: nil)], timeout: 20)
        XCTAssertEqual(result, .completed, "Badge export missing")
    }

    private func launch(badgeDays: Int, contentSize: String? = nil, opensShareFromHome: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_SHARING"] = "on"
        app.launchEnvironment["MACROS_FIXTURE_REMOTE"] = "online"
        app.launchEnvironment["MACROS_FIXTURE_BADGE_DAYS"] = String(badgeDays)
        app.launchEnvironment["MACROS_EXPORT_DIR"] = exportDirectory.path
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launch()
        XCTAssertTrue(app.buttons["Share daily summary"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func openDashboard(_ app: XCUIApplication) {
        // Let the scripted dashboard load before the menu is built.
        Thread.sleep(forTimeInterval: 2)
        app.buttons["Share daily summary"].tap()
        let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Live sharing")).firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
        XCTAssertTrue(app.navigationBars["Sharing"].waitForExistence(timeout: 10), "Dashboard did not open")
    }

    private func openSettings(_ app: XCUIApplication) {
        openDashboard(app)
        app.buttons["Open sharing settings"].tap()
        XCTAssertTrue(app.switches["Sharing"].waitForExistence(timeout: 10), "Sharing settings did not open")
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        guard let directory = ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"] else { return }
        let url = URL(fileURLWithPath: directory, isDirectory: true).appending(path: "\(name).png")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: url)
    }
}
