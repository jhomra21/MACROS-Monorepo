import UIKit
import XCTest

/// Keeps before/after snapshots of camera food cards for visual review.
final class CameraResultCardScreenshotUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override var executionTimeAllowance: TimeInterval {
        get { 300 }
        set { super.executionTimeAllowance = newValue }
    }

    func testCaptureCameraResultCardAppearances() throws {
        let label = launchLabelResult(appearance: "dark")
        attachScreenshot(label, named: "label-result-dark")
        let labelGap = footnoteToFooterGap(label, button: "Edit details")

        let details = label.buttons["Edit details"]
        XCTAssertTrue(details.waitForExistence(timeout: 10))
        details.tap()
        XCTAssertTrue(label.buttons["Show less"].waitForExistence(timeout: 10))
        attachScreenshot(label, named: "expanded-details-dark")

        let packaged = launchPackagedResult(appearance: "dark")
        XCTAssertTrue(packaged.buttons["packaged-search-result-nature-valley-granola-bar"].waitForExistence(timeout: 20))
        packaged.buttons["packaged-search-result-nature-valley-granola-bar"].tap()
        XCTAssertTrue(packaged.buttons["packaged-search-back"].waitForExistence(timeout: 10))
        attachScreenshot(packaged, named: "selected-packaged-result-dark")
        let packagedGap = footnoteToFooterGap(packaged, button: "Details")
        print("FOOTNOTE_GAPS label \(labelGap) packaged \(packagedGap)")
        XCTAssertEqual(labelGap, packagedGap, accuracy: 2, "The servings footnote sits the same distance above the footer in every state")

        let accessibility = launchLabelResult(appearance: "dark", accessibilitySize: true)
        attachScreenshot(accessibility, named: "label-result-accessibility")
        let kcal = accessibility.staticTexts.matching(NSPredicate(format: "label CONTAINS '190 kcal'")).firstMatch
        XCTAssertLessThanOrEqual(
            kcal.frame.maxY, accessibility.buttons["Edit details"].frame.minY, "The footer must not cover the kcal line")
    }

    func testCaptureMissingNutrientsLabel() throws {
        let label = launchLabelResult(appearance: "dark", image: missingNutrientsLabelPath())
        XCTAssertFalse(label.buttons["Log"].exists, "A label with missing nutrients offers only Edit details")
        attachScreenshot(label, named: "label-missing-nutrients-dark")
    }

    private func launchLabelResult(appearance: String, accessibilitySize: Bool = false, image: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if accessibilitySize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments += ["-uiUserInterfaceStyle", appearance]
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"] = image ?? fixturePath("oat-crunch-nutrition-label.png")
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        app.buttons["Photograph nutrition label"].tap()
        XCTAssertTrue(app.buttons["Edit details"].waitForExistence(timeout: 25), "Label result did not appear")
        return app
    }

    func testSelectedPackagedRowWithLongName() throws {
        // Report every measurement of both sizes in one run.
        continueAfterFailure = true
        let scenarios = [
            ("dark", false, false, "packaged-store-brand"),
            ("accessibility", true, false, "packaged-store-brand"),
            ("shutter", false, true, "packaged-store-brand"),
            // The first scan fails and the photo is retaken; the failed scan's card must not outlive it.
            ("retry", false, true, "error,packaged-store-brand")
        ]
        for (suffix, accessibilitySize, shutter, mockResponse) in scenarios {
            let app = launchPackagedResult(
                appearance: "dark",
                accessibilitySize: accessibilitySize,
                mockResponse: mockResponse,
                page: "packaged-long-name-page.json",
                shutter: shutter
            )
            let rowID = "packaged-search-result-heb-pb-pretzels"
            XCTAssertTrue(app.buttons[rowID].waitForExistence(timeout: 20))
            app.buttons[rowID].tap()
            let back = app.buttons["packaged-search-back"]
            XCTAssertTrue(back.waitForExistence(timeout: 10))
            let selected = app.descendants(matching: .any)["packaged-search-selected"]
            XCTAssertTrue(selected.waitForExistence(timeout: 10))
            // The morph and the card resize settle before anything is measured.
            XCTAssertTrue(app.buttons["Details"].waitForExistence(timeout: 10))
            Thread.sleep(forTimeInterval: 1.5)
            attachScreenshot(app, named: "selected-long-name-\(suffix)")

            let gap = selected.frame.minY - back.frame.maxY
            let name = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Peanut Butter Pretzels'")).firstMatch
            let ringOffset = accessibilitySize ? nil : ringTop(in: app, row: selected).map { $0 - name.frame.minY }
            print("SELECTED_ROW_METRICS \(suffix) gap=\(gap) ringOffset=\(ringOffset.map { "\($0)" } ?? "n/a")")
            XCTAssertLessThanOrEqual(gap, 14, "The selected row sits right below the back button (\(suffix))")
            if let ringOffset {
                XCTAssertEqual(ringOffset, 0, accuracy: 3, "The ring top lines up with the name's first line")
            }

            let controls = ["Scan again", "Retake"].map { app.buttons[$0] }.filter(\.exists)
            XCTAssertEqual(controls.count, 1, "Only one of Scan again and Retake shows (\(suffix))")
            XCTAssertTrue(controls.allSatisfy(\.isHittable))
            XCTAssertFalse(
                app.staticTexts["Or scan a barcode or nutrition label with the camera."].exists,
                "No stale error panel sits behind the selected card (\(suffix))")
            app.terminate()
        }
    }

    /// The ring's arcs are the only saturated pixels left of the name, so the first such row is the ring's top edge.
    private func ringTop(in app: XCUIApplication, row: XCUIElement) -> CGFloat? {
        let screenshot = app.screenshot()
        guard let image = screenshot.image.cgImage else { return nil }
        let scale = CGFloat(image.width) / app.frame.width
        let frame = row.frame
        guard let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return nil }
        let bytesPerPixel = image.bitsPerPixel / 8
        let columns = Int(frame.minX * scale)..<Int((frame.minX + 44) * scale)
        let rows = Int((frame.minY - 4) * scale)..<Int((frame.minY + 60) * scale)
        for y in rows {
            for x in columns {
                let pixel = bytes + y * image.bytesPerRow + x * bytesPerPixel
                let channels = [pixel[0], pixel[1], pixel[2]]
                if Int(channels.max()!) - Int(channels.min()!) > 70 { return CGFloat(y) / scale }
            }
        }
        return nil
    }

    private func launchPackagedResult(
        appearance: String, accessibilitySize: Bool = false, mockResponse: String = "packaged-with-product",
        page: String = "packaged-search-page.json", shutter: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        if accessibilitySize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments += [
            "-uiUserInterfaceStyle", appearance,
            "-MealPhotoMockResponse", mockResponse,
            "-MealPhotoMockDelayMilliseconds", "800"
        ]
        app.launchEnvironment["MACROS_UI_FIXTURE"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_PRO"] = "1"
        app.launchEnvironment["MACROS_FIXTURE_MEAL_TRIAL_USED"] = "0"
        app.launchEnvironment[shutter ? "MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE" : "MACROS_FIXTURE_CAMERA_IMAGE"] = fixturePath(
            "seltzer-can.jpg")
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
        app.launchEnvironment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] = fixtures.path
        app.launchEnvironment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"] = fixtures.appending(path: page).path
        app.launch()
        XCTAssertTrue(app.buttons["Add Food"].waitForExistence(timeout: 30))
        app.buttons["Add Food"].tap()
        app.buttons["add-food-camera"].tap()
        XCTAssertTrue(app.buttons["More camera options"].waitForExistence(timeout: 10))
        if shutter {
            app.buttons["Photograph nutrition label"].tap()
        } else {
            app.buttons["More camera options"].tap()
            app.buttons["Choose a Photo"].tap()
        }
        if mockResponse.hasPrefix("error") {
            XCTAssertTrue(app.staticTexts["Or scan a barcode or nutrition label with the camera."].waitForExistence(timeout: 20))
            app.buttons["Photograph nutrition label"].tap()
        }
        if mockResponse == "packaged-with-product" {
            XCTAssertTrue(app.staticTexts["Looks like High Noon Peach Vodka Seltzer"].waitForExistence(timeout: 20))
            XCTAssertTrue(app.buttons["packaged-search-result-nature-valley-granola-bar"].waitForExistence(timeout: 15))
        }
        return app
    }

    /// A label that lists calories, fat and carbohydrate but no protein, so the card asks for review.
    private func missingNutrientsLabelPath() -> String {
        let size = CGSize(width: 900, height: 1100)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let lines = [
                ("Nutrition Facts", 64), ("Serving size 1 cup (40g)", 44), ("Calories 190", 64),
                ("Total Fat 3g", 44), ("Sodium 150mg", 44), ("Total Carbohydrate 36g", 44), ("Total Sugars 8g", 44)
            ]
            for (index, line) in lines.enumerated() {
                (line.0 as NSString).draw(
                    at: CGPoint(x: 60, y: 60 + index * 130),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: CGFloat(line.1)), .foregroundColor: UIColor.black]
                )
            }
        }
        let destination = FileManager.default.temporaryDirectory.appending(path: "camera-card-missing-nutrients.png")
        try! image.pngData()!.write(to: destination)
        return destination.path
    }

    private func footnoteToFooterGap(_ app: XCUIApplication, button title: String) -> CGFloat {
        let footnote = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'total'")).firstMatch
        let button = app.buttons[title]
        XCTAssertTrue(footnote.exists && button.exists)
        return button.frame.minY - footnote.frame.maxY
    }

    private func fixturePath(_ name: String) -> String {
        let source = Bundle(for: Self.self).url(forResource: name, withExtension: nil)!
        let destination = FileManager.default.temporaryDirectory.appending(path: "camera-card-\(name)")
        try? FileManager.default.removeItem(at: destination)
        try! FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }

    private func attachScreenshot(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
