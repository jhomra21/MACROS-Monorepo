import XCTest
@testable import cal_macro_tracker

/// Failure modes first: empty text, letters, zero, negatives, huge numbers, too many decimals, and a half-typed value
/// that must never reach a log.
final class QuantityInputTests: XCTestCase {
    func testAcceptsPositiveDecimalsAndWholeNumbers() {
        XCTAssertEqual(QuantityInput.parse("2.5", mode: .servings), .valid(2.5))
        XCTAssertEqual(QuantityInput.parse("137", mode: .grams), .valid(137))
        XCTAssertEqual(QuantityInput.parse(" 1 ", mode: .servings), .valid(1))
        XCTAssertEqual(QuantityInput.parse("1.", mode: .servings), .valid(1), "A half-typed separator is not an error")
        XCTAssertEqual(QuantityInput.parse(".5", mode: .servings), .valid(0.5))
        XCTAssertEqual(QuantityInput.parse("0.01", mode: .servings), .valid(0.01))
        XCTAssertEqual(QuantityInput.parse("0.1", mode: .grams), .valid(0.1))
    }

    private let enUS = Locale(identifier: "en_US")
    private let deDE = Locale(identifier: "de_DE")
    private let frFR = Locale(identifier: "fr_FR")
    private let arabicIndic = Locale(identifier: "ar_EG@numbers=arab")

    func testGroupingNeverChangesMagnitudeInEnglish() {
        XCTAssertEqual(QuantityInput.parse("1,000", mode: .servings, locale: enUS), .valid(1_000))
        XCTAssertEqual(QuantityInput.parse("1,000", mode: .grams, locale: enUS), .valid(1_000))
        XCTAssertEqual(QuantityInput.parse("2,500.5", mode: .grams, locale: enUS), .valid(2_500.5))
        XCTAssertEqual(QuantityInput.parse("1,000,000", mode: .grams, locale: enUS), .invalid(.tooLarge))
        XCTAssertEqual(QuantityInput.parse("1,5", mode: .servings, locale: enUS), .invalid(.notANumber), "Ambiguous, so never read as 1.5")
        XCTAssertEqual(QuantityInput.parse("1,50", mode: .servings, locale: enUS), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("1,2,3", mode: .servings, locale: enUS), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("0,500", mode: .grams, locale: enUS), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("1.2.3", mode: .servings, locale: enUS), .invalid(.notANumber))
    }

    func testGermanUsesCommaAsDecimalAndDotAsGrouping() {
        XCTAssertEqual(QuantityInput.parse("1,5", mode: .servings, locale: deDE), .valid(1.5))
        XCTAssertEqual(QuantityInput.parse("1.000", mode: .servings, locale: deDE), .valid(1_000))
        XCTAssertEqual(QuantityInput.parse("1.000,5", mode: .grams, locale: deDE), .valid(1_000.5))
        XCTAssertEqual(QuantityInput.parse("1.5", mode: .servings, locale: deDE), .invalid(.notANumber), "Ambiguous, so never read as 1.5")
        XCTAssertEqual(QuantityInput.parse("2,5,1", mode: .servings, locale: deDE), .invalid(.notANumber))
    }

    func testForeignSeparatorIsADecimalOnlyWhenTheLocaleDoesNotGroupWithIt() {
        XCTAssertEqual(QuantityInput.parse("1.5", mode: .servings, locale: frFR), .valid(1.5))
        XCTAssertEqual(QuantityInput.parse("1,5", mode: .servings, locale: frFR), .valid(1.5))
        let space = frFR.groupingSeparator ?? "\u{202F}"
        XCTAssertEqual(QuantityInput.parse("1\(space)000", mode: .grams, locale: frFR), .valid(1_000))
        XCTAssertEqual(QuantityInput.parse("1 000", mode: .grams, locale: frFR), .valid(1_000), "A plain space groups too")
    }

    func testNonASCIIDigitsAreRead() {
        let decimal = arabicIndic.decimalSeparator ?? "٫"
        XCTAssertEqual(QuantityInput.parse("١٢", mode: .grams, locale: arabicIndic), .valid(12))
        XCTAssertEqual(QuantityInput.parse("١\(decimal)٥", mode: .servings, locale: arabicIndic), .valid(1.5))
        XCTAssertEqual(QuantityInput.parse("١.٥", mode: .servings, locale: arabicIndic), .valid(1.5))
        XCTAssertEqual(QuantityInput.parse("٢٠٠١", mode: .servings, locale: arabicIndic), .invalid(.tooLarge))
        XCTAssertEqual(QuantityInput.parse("²", mode: .servings, locale: arabicIndic), .invalid(.notANumber), "Superscripts are not digits")
        XCTAssertEqual(QuantityInput.parse("Ⅻ", mode: .servings, locale: enUS), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("١٢", mode: .grams, locale: enUS), .valid(12), "Digits parse in any locale")
    }

    func testRoundsToTwoDecimalsSoStoredEqualsShown() {
        XCTAssertEqual(QuantityInput.parse("137.456", mode: .grams), .valid(137.46))
        XCTAssertEqual(QuantityInput.parse("1.004", mode: .servings), .valid(1))
    }

    func testRejectsEmptyLettersAndNonFiniteValues() {
        XCTAssertEqual(QuantityInput.parse("", mode: .servings), .invalid(.empty))
        XCTAssertEqual(QuantityInput.parse("   ", mode: .grams), .invalid(.empty))
        XCTAssertEqual(QuantityInput.parse("abc", mode: .servings), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("1.2.3", mode: .servings), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("-3", mode: .servings), .invalid(.notANumber), "The number pad has no minus")
        XCTAssertEqual(QuantityInput.parse("1e3", mode: .servings), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse(".", mode: .servings), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("inf", mode: .servings), .invalid(.notANumber))
        XCTAssertEqual(QuantityInput.parse("nan", mode: .grams), .invalid(.notANumber))
    }

    func testRejectsZeroNegativeAndTinyAmounts() {
        XCTAssertEqual(QuantityInput.parse("0", mode: .servings), .invalid(.tooSmall))
        XCTAssertEqual(QuantityInput.parse("0.004", mode: .servings), .invalid(.tooSmall))
        XCTAssertEqual(QuantityInput.parse("0.05", mode: .grams), .invalid(.tooSmall))
    }

    func testRejectsAmountsAboveTheBounds() {
        XCTAssertEqual(QuantityInput.parse("1000", mode: .servings), .valid(1_000))
        XCTAssertEqual(QuantityInput.parse("1000.01", mode: .servings), .invalid(.tooLarge))
        XCTAssertEqual(QuantityInput.parse("10000", mode: .grams), .valid(10_000))
        XCTAssertEqual(QuantityInput.parse("10001", mode: .grams), .invalid(.tooLarge))
    }

    func testMessagesNameTheLimitInThePersonsUnit() {
        XCTAssertEqual(QuantityInput.message(for: .tooSmall, mode: .servings), "Enter at least 0.01 servings.")
        XCTAssertEqual(QuantityInput.message(for: .tooSmall, mode: .grams), "Enter at least 0.1 g.")
        XCTAssertEqual(QuantityInput.message(for: .tooLarge, mode: .servings), "Enter 1,000 servings or less.")
        XCTAssertEqual(QuantityInput.message(for: .tooLarge, mode: .grams), "Enter 10,000 g or less.")
        XCTAssertEqual(QuantityInput.message(for: .notANumber, mode: .grams), "Use numbers only.")
    }

    func testTypingAppliesGoodNumbersAndBlocksBadOnes() {
        var editor = QuantityTypedEditor()
        editor.begin(amount: 1)
        XCTAssertEqual(editor.amountWhileTyping(mode: .servings), 1, "A blank field means unchanged")

        editor.text = "0"
        XCTAssertEqual(editor.amountWhileTyping(mode: .servings), 0, "Zero must disable logging while it is on screen")
        editor.text = "0.5"
        XCTAssertEqual(editor.amountWhileTyping(mode: .servings), 0.5)
        editor.text = "x"
        XCTAssertEqual(editor.amountWhileTyping(mode: .servings), 0)
    }

    func testFinishingKeepsValidAmountAndRestoresLastGoodOnInvalid() {
        var editor = QuantityTypedEditor()
        editor.begin(amount: 2)
        editor.text = "3.5"
        _ = editor.amountWhileTyping(mode: .servings)
        XCTAssertEqual(editor.finish(mode: .servings), 3.5)
        XCTAssertNil(editor.issue)
        XCTAssertEqual(editor.text, "3.5")

        editor.begin(amount: 3.5)
        editor.text = "0"
        _ = editor.amountWhileTyping(mode: .servings)
        XCTAssertEqual(editor.finish(mode: .servings), 3.5, "Invalid typing gives the last good amount back")
        XCTAssertEqual(editor.issue, .tooSmall)
        XCTAssertEqual(editor.text, "3.5")
    }

    func testBlankFinishChangesNothingAndSecondFinishIsIgnored() {
        var editor = QuantityTypedEditor()
        XCTAssertNil(editor.finish(mode: .servings), "Nothing was being typed")
        editor.begin(amount: 4)
        XCTAssertEqual(editor.finish(mode: .servings), 4)
        XCTAssertNil(editor.issue)
        XCTAssertNil(editor.finish(mode: .servings), "A repeated finish must not clear or redo anything")
    }

    func testShowDoesNotOverwriteWhileTyping() {
        var editor = QuantityTypedEditor()
        editor.show(1)
        editor.begin(amount: 1)
        editor.text = "12"
        editor.show(1)
        XCTAssertEqual(editor.text, "12")
    }

    func testGramsAndServingsMathStaysDeterministicAfterTypedAmounts() {
        var servings = 1.0
        var grams = 400.0
        grams = 200
        FoodQuantityState.syncInactiveAmount(for: .grams, servingsAmount: &servings, gramsAmount: &grams, gramsPerServing: 400)
        XCTAssertEqual(servings, 0.5)
        servings = 2.5
        FoodQuantityState.syncInactiveAmount(for: .servings, servingsAmount: &servings, gramsAmount: &grams, gramsPerServing: 400)
        XCTAssertEqual(grams, 1_000)
        // No grams per serving, no invented grams.
        grams = 7
        FoodQuantityState.syncInactiveAmount(for: .servings, servingsAmount: &servings, gramsAmount: &grams, gramsPerServing: nil)
        XCTAssertEqual(grams, 7)
    }
}
