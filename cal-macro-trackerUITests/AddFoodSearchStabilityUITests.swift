import UIKit
import XCTest

/// Add Food's list while scrolling and typing. Failure list: build/evidence/2026-12-31-add-food-bugs/failure-modes.md.
/// `MACROS_FIXTURE_SEARCH_DELAY_MS` holds every search, so a state that normally lasts a frame or two can be checked.
final class AddFoodSearchStabilityUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 180 }
        set { super.executionTimeAllowance = newValue }
    }

    // MARK: Scrolling

    func testCameraButtonExpandsOnceWhileDraggingUp() {
        checkUpwardScroll { app in
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
                .press(
                    forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)),
                    withVelocity: .slow, thenHoldForDuration: 0.2)
        }
    }

    func testCameraButtonExpandsOnceWhileFlingingUp() {
        checkUpwardScroll { $0.swipeDown(velocity: .default) }
    }

    /// Scrolls far down, then up in steps: the button may go from compact to expanded once and must never shrink again.
    private func checkUpwardScroll(_ step: (XCUIApplication) -> Void) {
        let app = openAddFood()
        XCTAssertTrue(foodRow("Almonds", in: app).waitForExistence(timeout: 10))
        let camera = app.buttons["add-food-camera"]
        XCTAssertTrue(isExpanded(camera, in: app))

        for _ in 0..<5 { app.swipeUp(velocity: .fast) }
        XCTAssertFalse(isExpanded(camera, in: app), "Scrolling down must shrink the button")

        var states: [Bool] = []
        for _ in 0..<6 {
            step(app)
            states.append(isExpanded(camera, in: app))
        }
        XCTAssertEqual(states.last, true, "Sustained upward scrolling must expand the button: \(states)")
        XCTAssertEqual(states, states.sorted { !$0 && $1 }, "The button shrank while scrolling up: \(states)")

        app.swipeUp(velocity: .fast)
        XCTAssertFalse(isExpanded(camera, in: app), "Scrolling down again must shrink the button")
        app.segmentedControls.buttons["Manual"].tap()
        app.segmentedControls.buttons["Search"].tap()
        XCTAssertTrue(camera.waitForExistence(timeout: 5))
        XCTAssertTrue(isExpanded(camera, in: app), "Switching tabs must reset the button")
    }

    // MARK: Typing

    func testTypingKeepsTheRowsOnScreenUntilTheNextAnswer() {
        let app = openAddFood(searchDelay: 4_000)
        let loading = app.staticTexts["Searching on-device foods and meals…"]
        XCTAssertTrue(loading.exists, "The first search has nothing to keep, so it shows the loading row")
        XCTAssertTrue(foodRow("Almonds", in: app).waitForExistence(timeout: 15))

        let field = searchField(in: app)
        field.tap()
        let pill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'suggestion-pill-'")).firstMatch
        XCTAssertTrue(pill.exists)
        let rowTop = foodRow("Almonds", in: app).frame.minY
        for letter in "Meal" {
            field.typeText(String(letter))
            XCTAssertFalse(loading.exists, "The loading row replaced the rows after \(letter)")
            XCTAssertTrue(foodRow("Almonds", in: app).exists, "The previous rows left after \(letter)")
            XCTAssertEqual(foodRow("Almonds", in: app).frame.minY, rowTop, accuracy: 1, "The previous rows moved after \(letter)")
        }
        XCTAssertTrue(foodRow("Almonds", in: app).waitForNonExistence(timeout: 15), "The new answer never arrived")
        XCTAssertTrue(app.buttons.matching(anyFoodRow).firstMatch.exists)
        XCTAssertFalse(pill.exists, "The suggestions outlived the recent rows")
        XCTAssertFalse(loading.exists)
    }

    func testRowsForTheOldQueryDoNotRespond() {
        let app = openAddFood(searchDelay: 15_000)
        let row = foodRow("Almonds", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 30))
        let field = searchField(in: app)
        field.tap()
        field.typeText("alm")
        let decoy = foodRow("Apple", in: app)
        XCTAssertTrue(row.exists, "The previous rows left")
        XCTAssertLessThan(row.frame.maxY, app.keyboards.firstMatch.frame.minY, "The gestures below would hit the keyboard")

        center(of: row).tap()
        XCTAssertFalse(app.buttons["Log Food"].waitForExistence(timeout: 1), "An old row opened Log Food")
        drag(row, from: 0.15, to: 0.45)
        XCTAssertFalse(app.buttons["Log Again"].exists, "An old row offered Log Again by swipe")
        drag(row, from: 0.9, to: 0.4)
        XCTAssertFalse(app.buttons["Delete"].exists, "An old row offered Delete")
        center(of: row).press(forDuration: 1)
        XCTAssertFalse(app.buttons["Log Again (1 serving)"].exists, "An old row opened its context menu")
        XCTAssertTrue(decoy.exists, "The new answer arrived too early for this check to mean anything")
        XCTAssertEqual(field.value as? String, "alm")

        XCTAssertTrue(decoy.waitForNonExistence(timeout: 20), "The new answer never arrived")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        drag(row, from: 0.15, to: 0.45)
        XCTAssertTrue(app.buttons["Log Again"].firstMatch.waitForExistence(timeout: 5), "The new rows do not offer Log Again")
        drag(row, from: 0.6, to: 0.2)
        XCTAssertTrue(app.buttons["Log Again"].firstMatch.waitForNonExistence(timeout: 5))
        center(of: row).tap()
        XCTAssertTrue(app.buttons["Log Food"].waitForExistence(timeout: 10), "The new rows do not respond")
    }

    func testDeletingARowRemovesThatFoodForGoodAndUndoBringsItBack() {
        let app = openAddFood()
        let row = foodRow("Apple", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let top = row.frame.minY
        drag(row, from: 0.9, to: 0.4)
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
        XCTAssertTrue(foodRow("Almonds", in: app).exists)
        XCTAssertTrue(foodRow("Banana", in: app).waitForExistence(timeout: 5))
        XCTAssertEqual(foodRow("Banana", in: app).frame.minY, top, accuracy: 1, "The next row must move up")
        XCTAssertFalse(app.buttons["Delete"].exists, "The swipe action moved to the next food")

        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Undo must bring the food back")
        XCTAssertEqual(row.frame.minY, top, accuracy: 1)
    }

    func testAnOpenSwipeActionDoesNotMoveToAnotherFood() {
        let app = openAddFood()
        let row = foodRow("Almonds", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let field = searchField(in: app)
        field.tap()
        drag(row, from: 0.15, to: 0.45)
        XCTAssertTrue(app.buttons["Log Again"].firstMatch.waitForExistence(timeout: 5))
        field.typeText("ch")
        XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Log Again"].firstMatch.waitForNonExistence(timeout: 3), "The swipe action stayed open")
    }

    func testOnlineRowsStayInertUntilTheNextAnswer() throws {
        // "zzq" matches nothing on device, so the online section stays on screen. Only that exact query has online results.
        let app = openAddFood(searchDelay: 6_000, searchPage: try onlinePage(query: "zzq"))
        let field = searchField(in: app)
        field.tap()
        field.typeText("zzq")
        let row = foodRow("Greek Wrap", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 20), "Online results missing")

        field.typeText("b")
        XCTAssertTrue(row.exists, "The online rows left on the next letter")
        center(of: row).tap()
        XCTAssertFalse(app.buttons["Log Food"].waitForExistence(timeout: 1), "An old online row opened")
        XCTAssertTrue(row.exists)
        let noResults = app.staticTexts["No results found."]
        XCTAssertTrue(noResults.waitForExistence(timeout: 15))
        XCTAssertFalse(row.exists, "Old online rows outlived the new answer")

        field.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(noResults.exists, "The no-results message left on the next letter")
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        field.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(app.staticTexts["Type 3 or more characters to search online."].exists)
        XCTAssertFalse(row.exists, "Online rows must go once the query is too short")
    }

    func testTheNextAnswerStartsAtTheTopOfTheList() {
        var app = openAddFood()
        XCTAssertTrue(foodRow("Almonds", in: app).waitForExistence(timeout: 10))
        searchField(in: app).tap()
        searchField(in: app).typeText("c")
        XCTAssertTrue(foodRow("Almonds", in: app).waitForNonExistence(timeout: 10))
        let best = topRow(in: app)
        app.terminate()

        app = openAddFood()
        XCTAssertTrue(foodRow("Almonds", in: app).waitForExistence(timeout: 10))
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }
        searchField(in: app).tap()
        searchField(in: app).typeText("c")
        let top = foodRow(best, in: app)
        XCTAssertTrue(top.waitForExistence(timeout: 10), "\(best) is above the visible rows")
        XCTAssertTrue(top.isHittable)
        XCTAssertGreaterThan(top.frame.minY, searchField(in: app).frame.maxY)

        for _ in 0..<2 { app.swipeUp(velocity: .fast) }
        searchField(in: app).tap()
        searchField(in: app).typeText(XCUIKeyboardKey.delete.rawValue)
        let pill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'suggestion-pill-'")).firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 10), "Clearing the search must return to the suggestions")
        XCTAssertTrue(pill.isHittable)
    }

    // MARK: Helpers

    private let anyFoodRow = NSPredicate(format: "identifier BEGINSWITH 'food-row-'")

    private func openAddFood(searchDelay: Int? = nil, searchPage: URL? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_LONG_NAMES"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] = "/tmp/macros-search-stability-ui/\(UUID().uuidString)"
        if let searchDelay { app.launchEnvironment["MACROS_FIXTURE_SEARCH_DELAY_MS"] = String(searchDelay) }
        if let searchPage { app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = searchPage.path }
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30), "Home did not load")
        app.buttons["Add Food"].tap()
        XCTAssertTrue(searchField(in: app).waitForExistence(timeout: 10))
        return app
    }

    private func onlinePage(query: String) throws -> URL {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/spinach-feta-wrap-page.json")
        var page = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: source)) as? [String: Any])
        let results = try XCTUnwrap(page["results"] as? [[String: Any]])
        page["query"] = query
        page["results"] = results.filter { $0["name"] as? String == "Greek Wrap" }
        let destination = FileManager.default.temporaryDirectory.appending(path: "search-stability-\(UUID().uuidString).json")
        try JSONSerialization.data(withJSONObject: page).write(to: destination)
        return destination
    }

    private func searchField(in app: XCUIApplication) -> XCUIElement { app.searchFields["Search foods and meals"] }

    private func foodRow(_ name: String, in app: XCUIApplication) -> XCUIElement { app.buttons["food-row-\(name)"].firstMatch }

    private func topRow(in app: XCUIApplication) -> String {
        let rows = app.buttons.matching(anyFoodRow).allElementsBoundByIndex.filter { $0.frame.height > 0 }
        let top = rows.min { $0.frame.minY < $1.frame.minY }
        return String((top?.identifier ?? "").dropFirst("food-row-".count))
    }

    /// The button's accessibility frame spans the screen in both states, so this looks for its blue near the left edge.
    private func isExpanded(_ camera: XCUIElement, in app: XCUIApplication) -> Bool {
        let point = CGPoint(x: camera.frame.minX + camera.frame.width * 0.2, y: camera.frame.midY)
        let image = app.screenshot().image
        var pixel: [UInt8] = [0, 0, 0, 0]
        let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        UIGraphicsPushContext(context)
        context.translateBy(x: 0, y: 1)
        context.scaleBy(x: 1, y: -1)
        image.draw(at: CGPoint(x: -point.x, y: -point.y))
        UIGraphicsPopContext()
        return Int(pixel[2]) > Int(pixel[0]) + 80
    }

    private func center(of row: XCUIElement) -> XCUICoordinate {
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    }

    private func drag(_ row: XCUIElement, from start: CGFloat, to end: CGFloat) {
        row.coordinate(withNormalizedOffset: CGVector(dx: start, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: row.coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.5)))
    }
}
