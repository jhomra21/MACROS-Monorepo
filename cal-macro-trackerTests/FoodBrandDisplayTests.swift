import XCTest
@testable import cal_macro_tracker

final class FoodBrandDisplayTests: XCTestCase {
    func testRemovesLeadingLanguageTagsAndFormatsMultipleBrands() {
        XCTAssertEqual(FoodBrandDisplay.format("xx:ferrero, xx:nutella"), "Ferrero, Nutella")
        XCTAssertEqual(FoodBrandDisplay.format("en:chobani, xx:CHOBANI"), "Chobani")
    }

    func testPreservesExistingCasingAndCanonicalizesKnownChains() {
        XCTAssertEqual(FoodBrandDisplay.format("KIND"), "KIND")
        XCTAssertEqual(FoodBrandDisplay.format("McDonald's"), "McDonald's")
        XCTAssertEqual(FoodBrandDisplay.format("chick-fil-a"), "Chick-fil-A")
        XCTAssertEqual(FoodBrandDisplay.format("Nestlé"), "Nestlé")
    }

    func testDropsEmptyValuesAndDoesNotRewriteStoredInput() {
        let storedBrand = "xx:ferrero"

        XCTAssertNil(FoodBrandDisplay.format("xx: , en:"))
        XCTAssertEqual(FoodBrandDisplay.format(storedBrand), "Ferrero")
        XCTAssertEqual(storedBrand, "xx:ferrero")
    }
}
