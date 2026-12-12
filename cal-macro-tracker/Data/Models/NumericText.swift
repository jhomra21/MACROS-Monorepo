import Foundation

enum NumericText {
    enum State: Equatable {
        case empty
        case valid(Double)
        case invalid

        var isInvalid: Bool {
            if case .invalid = self {
                return true
            }

            return false
        }
    }

    static func editingDisplay(for value: Double, emptyWhenZero: Bool = false) -> String {
        if emptyWhenZero, abs(value) < 0.000_1 {
            return ""
        }

        return value.formatted(numberStyle)
    }

    static func editingDisplay(for value: Double?) -> String {
        guard let value else { return "" }
        return editingDisplay(for: value)
    }

    static func state(for text: String) -> State {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }

        do {
            let value = try numberStyle.parseStrategy.parse(trimmed)
            return value.isFinite ? .valid(value) : .invalid
        } catch {
            if let number = Double(trimmed) {
                return number.isFinite ? .valid(number) : .invalid
            }

            return .invalid
        }
    }

    private static let numberStyle = FloatingPointFormatStyle<Double>.number
        .grouping(.never)
        .precision(.fractionLength(0...16))
        .locale(.current)
}

extension Double {
    var servingsForDisplay: String {
        formatted(.number.precision(.fractionLength(0...2)))
    }

    var hasVisiblePositiveDisplayValue: Bool {
        guard self > 0 else { return false }

        let displayedValue = roundedForDisplay
        return displayedValue != "0" && displayedValue != "0.0"
    }

    var roundedForDisplay: String {
        guard isFinite else { return "N/A" }

        let rounded = self.rounded()
        if abs(rounded - self) < 0.01, rounded >= Double(Int.min), rounded < Double(Int.max) {
            return String(Int(rounded))
        }

        return String(format: "%.1f", self)
    }

    /// Whole number with the locale's grouping, such as "1,234". Used where a calorie total is shown to the eye.
    var groupedWholeNumberForDisplay: String {
        let rounded = self.rounded()
        guard isFinite, rounded >= Double(Int.min), rounded < Double(Int.max) else { return "N/A" }
        return Int(rounded).formatted(.number.grouping(.automatic))
    }

    var wholeNumberForDisplay: String {
        let rounded = self.rounded()
        guard isFinite, rounded >= Double(Int.min), rounded < Double(Int.max) else { return "N/A" }
        return String(Int(rounded))
    }
}
