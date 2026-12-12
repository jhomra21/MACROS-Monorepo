import Foundation

enum QuantityInputIssue: Equatable {
    case empty
    case notANumber
    case tooSmall
    case tooLarge
}

enum QuantityInputResult: Equatable {
    case valid(Double)
    case invalid(QuantityInputIssue)
}

/// Rules for an amount the user types into the servings or grams value. Pure, so the rules can be tested without a view.
///
/// Typed amounts are positive and finite, rounded to two decimals so the value that is stored is the value that is shown,
/// and bounded so a slipped key cannot log a thousand-fold meal. Separators and digits follow the locale.
enum QuantityInput {
    static let servingsRange: ClosedRange<Double> = 0.01...1_000
    static let gramsRange: ClosedRange<Double> = 0.1...10_000

    static func range(for mode: QuantityMode) -> ClosedRange<Double> {
        mode == .servings ? servingsRange : gramsRange
    }

    static func parse(_ text: String, mode: QuantityMode, locale: Locale = .current) -> QuantityInputResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .invalid(.empty) }
        guard let number = plainNumber(trimmed, locale: locale) else { return .invalid(.notANumber) }
        guard let value = Double(number), value.isFinite else { return .invalid(.notANumber) }
        let rounded = (value * 100).rounded() / 100
        let range = range(for: mode)
        if rounded < range.lowerBound { return .invalid(.tooSmall) }
        if rounded > range.upperBound { return .invalid(.tooLarge) }
        return .valid(rounded)
    }

    /// The typed text as an ASCII number, or nil when its meaning is not certain.
    ///
    /// The locale's decimal separator ends the number. The locale's grouping separator only groups: in groups of three,
    /// never after a leading zero, so "1,000" is a thousand in en_US and "1,5" is rejected rather than read as 1.5. A
    /// separator the locale uses for neither ("." in fr_FR) is a decimal. Any Unicode decimal digit is accepted.
    private static func plainNumber(_ text: String, locale: Locale) -> String? {
        let decimal = Character(locale.decimalSeparator ?? ".")
        let grouping = locale.groupingSeparator.flatMap(\.first)
        func isGrouping(_ character: Character) -> Bool {
            guard let grouping else { return false }
            return character == grouping || (grouping.isWhitespace && character.isWhitespace)
        }
        func digit(_ character: Character) -> Character? {
            guard character.unicodeScalars.count == 1, character.unicodeScalars.first?.properties.numericType == .decimal,
                let value = character.wholeNumberValue
            else { return nil }
            return Character(String(value))
        }

        var groups = [""]
        var separators: [Character] = []
        for character in text {
            if let ascii = digit(character) {
                groups[groups.count - 1].append(ascii)
            } else if character == decimal || character == "." || character == "," || isGrouping(character) {
                separators.append(character)
                groups.append("")
            } else {
                return nil
            }
        }
        guard groups.contains(where: { !$0.isEmpty }) else { return nil }
        guard let last = separators.last else { return groups[0] }

        let endsWithDecimal = last == decimal || !isGrouping(last)
        let groupedParts = endsWithDecimal ? Array(groups.dropLast()) : groups
        let groupingSeparators = endsWithDecimal ? separators.dropLast() : separators[...]
        guard groupingSeparators.allSatisfy({ isGrouping($0) && $0 != decimal }) else { return nil }
        if groupedParts.count > 1 {
            guard let head = groupedParts.first, (1...3).contains(head.count), head.first != "0",
                groupedParts.dropFirst().allSatisfy({ $0.count == 3 })
            else { return nil }
        }
        let integer = groupedParts.joined()
        return endsWithDecimal ? "\(integer.isEmpty ? "0" : integer).\(groups.last ?? "")0" : integer
    }

    static func displayText(for amount: Double) -> String {
        amount.formatted(
            FloatingPointFormatStyle<Double>.number
                .grouping(.never)
                .precision(.fractionLength(0...2))
                .locale(.current)
        )
    }

    static func message(for issue: QuantityInputIssue, mode: QuantityMode) -> String {
        let range = range(for: mode)
        let unit = mode == .servings ? " servings" : " g"
        switch issue {
        case .empty:
            return "Enter an amount."
        case .notANumber:
            return "Use numbers only."
        case .tooSmall:
            return "Enter at least \(range.lowerBound.formatted())\(unit)."
        case .tooLarge:
            return "Enter \(range.upperBound.formatted())\(unit) or less."
        }
    }
}

/// The text a person types into an amount field and what it means for the saved amount.
///
/// While typing, a number that parses is applied at once and anything else applies 0, which keeps Log disabled.
/// A blank field means "unchanged", so tapping in and out leaves the amount alone. When typing ends, an invalid entry
/// is dropped and the amount from before typing began comes back with a message. Prefixes typed on the way to a bad
/// number ("5", "50", "500" on the way to "5000") never count as the amount to come back to.
struct QuantityTypedEditor: Equatable {
    var text = ""
    private(set) var issue: QuantityInputIssue?
    private(set) var isEditing = false
    private(set) var lastValid = 1.0

    var prompt: String { QuantityInput.displayText(for: lastValid) }

    mutating func show(_ amount: Double) {
        guard !isEditing else { return }
        text = QuantityInput.displayText(for: amount)
        lastValid = amount
    }

    mutating func begin(amount: Double) {
        isEditing = true
        issue = nil
        lastValid = amount
        text = ""
    }

    /// The amount to apply right now for the current text.
    mutating func amountWhileTyping(mode: QuantityMode) -> Double {
        switch QuantityInput.parse(text, mode: mode) {
        case let .valid(value):
            return value
        case .invalid(.empty):
            return lastValid
        case .invalid:
            return 0
        }
    }

    /// The amount to keep when typing ends, or nil when nothing was being typed.
    mutating func finish(mode: QuantityMode) -> Double? {
        guard isEditing else { return nil }
        isEditing = false
        switch QuantityInput.parse(text, mode: mode) {
        case let .valid(value):
            lastValid = value
            issue = nil
        case .invalid(.empty):
            issue = nil
        case let .invalid(reason):
            issue = reason
        }
        text = QuantityInput.displayText(for: lastValid)
        return lastValid
    }
}
