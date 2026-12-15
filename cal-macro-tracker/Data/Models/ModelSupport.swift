import Foundation

enum FoodSource: String, Codable, CaseIterable {
    case common
    case custom
    case barcodeLookup
    case labelScan
    case searchLookup
}

enum QuantityMode: String, Codable, CaseIterable {
    case servings
    case grams

    func formattedSummary(amount: Double) -> String {
        switch self {
        case .servings:
            let text = amount.roundedForDisplay
            guard let count = Int(text) else { return "\(text) servings" }
            return String(AttributedString(localized: "^[\(count) serving](inflect: true)").characters)
        case .grams:
            return "\(amount.roundedForDisplay) g"
        }
    }
}

enum SecondaryNutrientBackfillState: String, Codable {
    case current
    case needsRepair
    case notRepairable
}

nonisolated enum TextNormalization {
    static func trimmedNonEmpty(_ value: String?) -> String? {
        guard let trimmedValue = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmedValue.isEmpty else {
            return nil
        }

        return trimmedValue
    }

    static func normalizedSearchText(_ value: String?) -> String? {
        trimmedNonEmpty(value)?.lowercased()
    }
}
