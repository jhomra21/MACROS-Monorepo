import XCTest

/// Food photos against a scripted image route (no network): thumbnails and emoji tiles in search, the detail photo and
/// its credit, and logged photos surviving a relaunch with the network off. Rows hide their photo from accessibility,
/// so these tests read the store's files and keep screenshots for review.
final class FoodImagesUITests: XCTestCase {
    private static let hazelnutKeyFolder = "*****************************"
    private var root: URL!
    private var offlineFlag: URL!

    private var evidenceDirectory: URL? {
        ProcessInfo.processInfo.environment["MACROS_EVIDENCE_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    override func setUp() {
        continueAfterFailure = false
        root = URL(fileURLWithPath: "/tmp/macros-food-images-ui/\(UUID().uuidString)", isDirectory: true)
        offlineFlag = root.appending(path: "offline.flag")
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root)
    }

    override var executionTimeAllowance: TimeInterval {
        get { 90 }
        set { super.executionTimeAllowance = newValue }
    }

    func testSearchShowsPhotosAndPlaceholdersThenLoggedPhotoSurvivesOffline() throws {
        var app = launch()
        search(app, "zzq")
        XCTAssertTrue(app.buttons["food-row-Hazelnut spread"].waitForExistence(timeout: 15), "Photo result missing")
        XCTAssertTrue(rowLabel(app, contains: "Ferrero, Nutella"), "Tagged brands should be formatted in search rows")
        XCTAssertTrue(rowLabel(app, contains: "Chick-fil-A"), "Known restaurant brands should use official casing")
        XCTAssertTrue(app.buttons["food-row-Chicken breast, roasted"].exists, "Result without a photo key missing")
        // The seeded Today entries already pinned the hazelnut photo, so only the granola photo lands in the cache.
        XCTAssertTrue(waitForFiles("cache", named: "thumb.jpg", count: 1), "The unpinned photo result should fetch a thumbnail")
        XCTAssertEqual(
            files("cache", named: "thumb.jpg").count + files("pinned", named: "thumb.jpg").count, 2,
            "Results without a key must not request a photo")
        save(app, "search-results")

        let pinnedBefore = files("pinned", named: "thumb.jpg").count
        app.buttons["food-row-Granola bar"].tap()
        XCTAssertTrue(app.staticTexts.matching(creditPredicate).firstMatch.waitForExistence(timeout: 15), "Photo credit missing")
        XCTAssertTrue(waitForFiles("cache", named: "detail.jpg", count: 1), "Detail photo was not fetched")
        recordCutoutOutcome(app)
        save(app, "detail-photo")

        app.buttons["Log Food"].tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 20), "Did not return to Today")
        let loggedBrand = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Chick-fil-A")).firstMatch
        XCTAssertTrue(loggedBrand.waitForExistence(timeout: 10), "Logged food should display its formatted brand")
        XCTAssertTrue(
            waitForFiles("pinned", named: "thumb.jpg", count: pinnedBefore + 1), "Logging should keep the photo on the device")

        app.terminate()
        FileManager.default.createFile(atPath: offlineFlag.path, contents: Data())
        app = launch()
        XCTAssertTrue(scrollTo(app.staticTexts["Protein bar"], in: app), "Entry that shares the photo is missing")
        XCTAssertEqual(files("pinned", named: "thumb.jpg").count, pinnedBefore + 1, "Pinned photos must survive a relaunch")
        save(app, "today-offline")
    }

    func testResultWithoutPhotoHasNoCreditAndPhotoFallbackStillLogs() throws {
        let app = launch()
        search(app, "zzq")
        XCTAssertTrue(app.buttons["food-row-Zzyzx mystery dish"].waitForExistence(timeout: 15))
        app.buttons["food-row-Zzyzx mystery dish"].tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts.matching(creditPredicate).count, 0, "No photo, so no credit")
        XCTAssertEqual(files("cache", named: "detail.jpg").count, 0)
        save(app, "detail-placeholder")
    }

    func testOfflineSearchRowsKeepPlaceholders() throws {
        FileManager.default.createFile(atPath: offlineFlag.path, contents: Data())
        let app = launch()
        search(app, "zzq")
        XCTAssertTrue(app.buttons["food-row-Hazelnut spread"].waitForExistence(timeout: 15), "Rows must still list offline")
        XCTAssertEqual(files("cache", named: "thumb.jpg").count, 0)
        save(app, "search-offline")
        app.buttons["food-row-Hazelnut spread"].tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10), "Logging stays available without a photo")
        XCTAssertEqual(app.staticTexts.matching(creditPredicate).count, 0, "No photo shown, so no credit")
    }

    /// A food that was already opened shows its photo, credit and final layout on the first frame of the second open.
    /// The detail is a sheet, so going back returns to Today and the food is found again through search.
    func testReopeningAFoodShowsItsPhotoImmediatelyAndKeepsTheLayout() throws {
        let app = launch()
        search(app, "zzq")
        XCTAssertTrue(app.buttons["food-row-Granola bar"].waitForExistence(timeout: 15), "Photo result missing")
        app.buttons["food-row-Granola bar"].tap()

        let credit = app.staticTexts.matching(creditPredicate).firstMatch
        XCTAssertTrue(credit.waitForExistence(timeout: 15), "Photo credit missing on the first open")
        XCTAssertTrue(waitForCutoutOutcome(), "The cutout outcome was never stored")
        let stage = app.descendants(matching: .any).matching(identifier: "food-hero-stage").firstMatch
        XCTAssertTrue(stage.waitForExistence(timeout: 5), "Hero stage missing")
        let firstBelow = try XCTUnwrap(minYBelow(stage, in: app), "Nothing below the hero on the first open")
        let firstStageFrame = stage.frame
        recordCutoutOutcome(app)
        save(app, "hero-first-open")

        // With the files gone and the network off, only decoded images kept in memory can fill the reopened hero.
        // UI tests wait for the app to go idle, so a fast disk read would otherwise hide a first-frame placeholder.
        for folder in ["cache", "pinned"] { try? FileManager.default.removeItem(at: root.appending(path: folder)) }
        FileManager.default.createFile(atPath: offlineFlag.path, contents: Data())

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 10), "Did not return to Today")
        search(app, "zzq")
        XCTAssertTrue(app.buttons["food-row-Granola bar"].waitForExistence(timeout: 15), "Photo result missing on the second search")
        app.buttons["food-row-Granola bar"].tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10), "Detail did not reopen")

        XCTAssertTrue(
            app.staticTexts.matching(creditPredicate).firstMatch.exists,
            "The credit must be on screen on the first frame of the reopen")
        let reopenedStage = app.descendants(matching: .any).matching(identifier: "food-hero-stage").firstMatch
        XCTAssertTrue(reopenedStage.exists, "Hero stage missing on the first frame of the reopen")
        XCTAssertEqual(reopenedStage.frame, firstStageFrame, "The hero stage must not move on reopen")
        XCTAssertEqual(
            try XCTUnwrap(minYBelow(reopenedStage, in: app)), firstBelow, accuracy: 0.5,
            "Content below the hero must sit where it did once the first open had settled")
        save(app, "hero-reopen")
    }

    // MARK: Helpers

    /// The cutout is stored as `.heic`, or as a `.none` marker when it failed the quality gate.
    private func waitForCutoutOutcome(timeout: TimeInterval = 20) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let found = (FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? [])
                .contains { ["heic", "none"].contains($0.pathExtension) }
            if found { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return false
    }

    /// The top edge of the first text field under the hero, which is the first content that a layout shift would move.
    private func minYBelow(_ stage: XCUIElement, in app: XCUIApplication) -> CGFloat? {
        app.textFields.allElementsBoundByIndex.map(\.frame.minY).filter { $0 >= stage.frame.maxY }.min()
    }

    /// A search row is one accessibility element whose label holds the name, brand and nutrition.
    private func rowLabel(_ app: XCUIApplication, contains text: String) -> Bool {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'food-row-' AND label CONTAINS %@", text)).firstMatch.exists
    }

    private var creditPredicate: NSPredicate {
        NSPredicate(format: "label CONTAINS %@", "Open Food Facts contributors, CC BY-SA 4.0")
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        let fixtures = Bundle(for: Self.self).url(forResource: "search", withExtension: "json")!.deletingLastPathComponent()
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] = root.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_OFFLINE_FLAG"] = offlineFlag.path
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        return app
    }

    private func search(_ app: XCUIApplication, _ query: String) {
        app.buttons["Add Food"].tap()
        let field = app.searchFields["Search foods"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Search field missing")
        field.tap()
        field.typeText(query + "\n")
    }

    /// Cached photos live in `<size>/<stem>.jpg`; pinned ones in `<stem>/<size>.jpg`.
    private func files(_ folder: String, named name: String) -> [URL] {
        let size = (name as NSString).deletingPathExtension
        let base = root.appending(path: folder, directoryHint: .isDirectory)
        let enumerator = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil)
        return (enumerator?.allObjects as? [URL] ?? []).filter {
            $0.pathExtension == "jpg" && ($0.lastPathComponent == name || $0.deletingLastPathComponent().lastPathComponent == size)
        }
    }

    private func waitForFiles(_ folder: String, named name: String, count: Int, timeout: TimeInterval = 10) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if files(folder, named: name).count >= count { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return false
    }

    /// Vision subject lifting may be unavailable on a simulator, so the outcome is recorded rather than asserted.
    private func recordCutoutOutcome(_ app: XCUIApplication) {
        let adapted = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Background removed")).count > 0
        let note = adapted ? "cutout" : "original-photo"
        XCTContext.runActivity(named: "Detail photo outcome: \(note)") { _ in }
        guard let evidenceDirectory else { return }
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? Data(note.utf8).write(to: evidenceDirectory.appending(path: "detail-outcome.txt"))
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        for _ in 0..<6 {
            if element.exists && element.isHittable { return true }
            app.swipeUp()
        }
        return element.exists
    }

    private func save(_ app: XCUIApplication, _ name: String) {
        guard let evidenceDirectory else { return }
        try? FileManager.default.createDirectory(at: evidenceDirectory, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: evidenceDirectory.appending(path: "food-images-\(name).png"))
    }
}
