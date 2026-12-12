import XCTest
@testable import cal_macro_tracker

/// Failure modes, written before the code: a real name losing words, a name changed when nothing repeats, a repeat that
/// differs only by case or accents going unnoticed, and a short repeated word wrongly collapsing a name.
final class FoodDisplayNameTests: XCTestCase {
    private let spanakopita =
        "Spanakopita Spinach & Feta Cheese a Blend of Spinach, Feta and Cream Cheese Wrapped in Flaky Fillo Dough, "
        + "Spanakopita Spinach & Feta Cheese"

    func testRepeatedProductNameCollapsesToTheRepeatedPart() {
        XCTAssertEqual(FoodDisplayName.searchRow(spanakopita), "Spanakopita Spinach & Feta Cheese")
    }

    func testExactRepeatCollapses() {
        XCTAssertEqual(
            FoodDisplayName.searchRow("SPINACH AND FETA CHEESE WRAP, SPINACH AND FETA CHEESE WRAP"), "SPINACH AND FETA CHEESE WRAP")
    }

    func testRepeatMatchesIgnoringCaseAndAccents() {
        XCTAssertEqual(
            FoodDisplayName.searchRow("Crème Brûlée Cheesecake with Vanilla Cream, creme brulee cheesecake"),
            "creme brulee cheesecake")
    }

    func testNamesWithoutARepeatAreUnchanged() {
        for name in [
            "Spinach, Feta & Egg White Wrap", "Wine, Light", "Chicken, broilers or fryers, breast, meat only, cooked, roasted",
            "Hazelnut spread", ""
        ] {
            XCTAssertEqual(FoodDisplayName.searchRow(name), name)
        }
    }

    func testShortOrSingleWordTailNeverCollapses() {
        XCTAssertEqual(FoodDisplayName.searchRow("Chicken pie, chicken"), "Chicken pie, chicken")
        XCTAssertEqual(FoodDisplayName.searchRow("Rice, rice"), "Rice, rice")
    }

    func testTailThatIsNotTheStartOfTheNameIsKept() {
        let name = "Peanut Butter Pretzels By HEB Central Market, Central Market Pretzels"
        XCTAssertEqual(FoodDisplayName.searchRow(name), name)
    }

    func testAllCapsNamesShowInTitleCase() {
        XCTAssertEqual(FoodDisplayName.titleCased("SPINACH AND FETA CHEESE WRAP"), "Spinach And Feta Cheese Wrap")
        XCTAssertEqual(FoodDisplayName.searchRow("CHICKEN, BROILERS OR FRYERS, BREAST"), "Chicken, Broilers Or Fryers, Breast")
        XCTAssertEqual(
            FoodDisplayName.searchRow("SPINACH AND FETA CHEESE WRAP, SPINACH AND FETA CHEESE WRAP"), "Spinach And Feta Cheese Wrap")
        XCTAssertEqual(FoodDisplayName.titleCased("MCDONALD'S FRIES (LARGE)"), "Mcdonald's Fries (Large)")
        XCTAssertEqual(FoodDisplayName.titleCased("CHICKEN-FRIED STEAK"), "Chicken-Fried Steak")
    }

    func testAcronymAllowlistKeepsKnownAcronymsOnly() {
        XCTAssertEqual(FoodDisplayName.titleCased("USDA BBQ PORK"), "USDA BBQ Pork")
        XCTAssertEqual(FoodDisplayName.titleCased("PB&J SANDWICH"), "PB&J Sandwich")
        XCTAssertEqual(FoodDisplayName.titleCased("ABC CEREAL"), "Abc Cereal")
    }

    func testMixedCaseAndNonLetterNamesAreNeverRecased() {
        for name in ["iPhone Cake", "Barebells Protein Bar", "KIND Bar", "100", ""] {
            XCTAssertEqual(FoodDisplayName.titleCased(name), name)
        }
        XCTAssertEqual(FoodDisplayName.titleCased("7-UP"), "7-Up")
    }

    func testCaloriesGroupWithTheLocaleSeparator() {
        XCTAssertEqual(1234.4.groupedWholeNumberForDisplay, 1234.formatted(.number.grouping(.automatic)))
        XCTAssertEqual(85.6.groupedWholeNumberForDisplay, "86")
        XCTAssertEqual(Double.nan.groupedWholeNumberForDisplay, "N/A")
    }

    func testPrefixInsideAWordDoesNotCount() {
        let name = "Spinach Feta Wraps Family Pack, Spinach Feta Wrap"
        XCTAssertEqual(FoodDisplayName.searchRow(name), name)
    }
}
