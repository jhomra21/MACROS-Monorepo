import Foundation

/// One row on the review screen: a food the user will log, with the quantity the user confirmed.
struct MealPhotoItem: Identifiable, Equatable {
    enum Origin: Equatable {
        case suggested(MealPhotoSuggestedFood)
        case added
        case oil
        case estimatedFat(MealPhotoHiddenFat.Kind, teaspoons: Double)
    }

    let id: UUID
    let origin: Origin
    var food: FoodDraft?
    /// Grams when the food has a gram weight, otherwise servings. Nil until the user confirms a quantity.
    var amount: Double? {
        didSet {
            if estimatedFatAmount != nil && amount != oldValue { estimatedFatAmount = nil }
        }
    }
    /// True when the amount counts servings of a household or menu serving, even though that serving also has a gram weight.
    private(set) var countsServings = false
    private(set) var estimatedFatAmount: Double?
    private(set) var didReplaceSuggestedFood = false
    /// Set only for a fat row the oil question added, which is edited in teaspoons while grams stay the stored amount.
    private(set) var gramsPerTeaspoon: Double?

    var teaspoons: Double? {
        get {
            guard let gramsPerTeaspoon, let amount else { return nil }
            return amount / gramsPerTeaspoon
        }
        set {
            guard let gramsPerTeaspoon else { return }
            let grams = newValue.map { $0 * gramsPerTeaspoon }
            // A text field can write back the value it shows; rounding noise must not count as an edit.
            if let grams, let amount, abs(grams - amount) < 1e-9 { return }
            amount = grams
        }
    }

    var isFatItem: Bool {
        switch origin {
        case .oil, .estimatedFat(_, _): true
        case .suggested(_), .added: false
        }
    }

    var isUneditedFatEstimate: Bool {
        guard case .estimatedFat(_, _) = origin, let estimatedFatAmount else { return false }
        return amount == estimatedFatAmount
    }

    var suggestion: MealPhotoSuggestedFood? {
        if case let .suggested(suggestion) = origin { return suggestion }
        return nil
    }

    var mealNameComponent: String? {
        guard !isFatItem else { return nil }
        if didReplaceSuggestedFood { return food?.name }
        return suggestion?.name ?? food?.name
    }

    var quantityMode: QuantityMode {
        food?.canLogByGrams == true && !countsServings ? .grams : .servings
    }

    var isReadyToLog: Bool {
        guard food != nil, let amount else { return false }
        return amount.isFinite && amount > 0
    }

    /// Grams eaten, when they are known. A servings-only food has no gram weight to convert with.
    var gramsEaten: Double? {
        guard let amount, amount > 0, let food else { return nil }
        switch quantityMode {
        case .grams: return amount
        case .servings: return food.gramsPerServing.map { $0 * amount }
        }
    }

    var nutrients: LoggedFoodNutrients {
        guard let food, let amount else { return .zero }
        return NutritionMath.consumedNutrients(for: food, mode: quantityMode, amount: amount)
    }

    var loggingAction: FoodDraftLoggingAction? {
        guard isReadyToLog, let food, let amount else { return nil }
        return food.loggingAction(initialDraft: food, quantityMode: quantityMode, quantityAmount: amount)
    }

    /// `servings` is set when `food` is a household or menu serving the photo showed that many of; otherwise the amount is grams.
    static func suggested(_ suggestion: MealPhotoSuggestedFood, food: FoodDraft?, servings: Double? = nil) -> MealPhotoItem {
        // Volume-only suggestions have no grams, so the user confirms the quantity.
        var item = MealPhotoItem(id: suggestion.id, origin: .suggested(suggestion), food: nil, amount: nil)
        if let food { item.replaceFood(with: food) }
        // The first match is not a user's replacement, so the meal name keeps the photo's own words.
        item.didReplaceSuggestedFood = false
        if food != nil, let servings, servings.isFinite, servings > 0 {
            item.countsServings = true
            item.amount = servings
        }
        return item
    }

    static func added(food: FoodDraft) -> MealPhotoItem {
        var item = MealPhotoItem(id: UUID(), origin: .added, food: food, amount: nil)
        item.amount = item.quantityMode == .grams ? food.gramsPerServing : 1
        return item
    }

    /// A tablespoon of oil, matched like any other food. Falls back to a built-in olive oil when nothing matches.
    static func oil(matching food: FoodDraft?) -> MealPhotoItem {
        let food = food ?? oilFallbackFood
        var item = MealPhotoItem(id: UUID(), origin: .oil, food: food, amount: food.canLogByGrams ? oilGrams : 1)
        if food.canLogByGrams { item.gramsPerTeaspoon = oilGrams / 3 }
        return item
    }

    static func estimatedFat(matching food: FoodDraft, kind: MealPhotoHiddenFat.Kind, teaspoons: Double) -> MealPhotoItem {
        // The catalog fats have a one-tablespoon serving.
        let gramsPerTeaspoon = (food.gramsPerServing ?? oilGrams) / 3
        let grams = gramsPerTeaspoon * teaspoons
        var item = MealPhotoItem(
            id: UUID(), origin: .estimatedFat(kind, teaspoons: teaspoons), food: food, amount: grams
        )
        item.estimatedFatAmount = grams
        if food.canLogByGrams { item.gramsPerTeaspoon = gramsPerTeaspoon }
        return item
    }

    var fatEstimateNote: String? {
        guard case let .estimatedFat(kind, teaspoons) = origin, isUneditedFatEstimate else { return nil }
        let label = kind.summaryName
        return "About \(teaspoons.roundedForDisplay) tsp \(label), estimated. Cooking fat is hard to see in a photo."
    }

    static let oilGrams = 14.0

    /// Replaces the matched food. Grams carry over to a food with a gram weight; servings never turn into grams.
    mutating func replaceFood(with newFood: FoodDraft) {
        let previousMode = quantityMode
        let carriedGrams = gramsEaten ?? suggestion?.grams
        if case .estimatedFat(_, _) = origin { estimatedFatAmount = nil }
        if suggestion != nil { didReplaceSuggestedFood = true }
        countsServings = false
        gramsPerTeaspoon = nil
        food = newFood
        if quantityMode == .grams {
            amount = previousMode == .grams ? amount ?? carriedGrams : carriedGrams
        } else if previousMode == .grams {
            amount = nil
        }
    }

    // Same values as the bundled "Olive Oil" food (1 tablespoon); the stable ID prevents duplicate fallback rows.
    static let oilFallbackFood: FoodDraft = {
        var draft = FoodDraft()
        draft.name = "Olive oil"
        draft.servingDescription = "1 tbsp (14 g)"
        draft.externalProductID = "meal-photo-fallback:olive-oil"
        draft.gramsPerServing = oilGrams
        draft.caloriesPerServing = 126
        draft.fatPerServing = 14
        draft.saveAsCustomFood = false
        return draft
    }()
}

extension MealPhotoHiddenFat.Kind {
    var summaryName: String {
        switch self {
        case .oil: "olive oil"
        case .butter: "butter"
        case .dressing: "salad dressing"
        }
    }
}
