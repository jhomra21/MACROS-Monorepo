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

    var suggestion: MealPhotoSuggestedFood? {
        if case let .suggested(suggestion) = origin { return suggestion }
        return nil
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
        let food = food ?? oilFallback
        return MealPhotoItem(id: UUID(), origin: .oil, food: food, amount: food.canLogByGrams ? oilGrams : 1)
    }

    static func estimatedFat(matching food: FoodDraft?, kind: MealPhotoHiddenFat.Kind, teaspoons: Double) -> MealPhotoItem {
        let resolved = food ?? fatFallback(for: kind)
        let grams = (resolved.gramsPerServing ?? oilGrams) / 3 * teaspoons
        var item = MealPhotoItem(
            id: UUID(), origin: .estimatedFat(kind, teaspoons: teaspoons), food: resolved, amount: grams
        )
        item.estimatedFatAmount = grams
        return item
    }

    var fatEstimateNote: String? {
        guard case let .estimatedFat(kind, teaspoons) = origin, amount == estimatedFatAmount else { return nil }
        let label = food?.name.lowercased() ?? kind.rawValue
        return "About \(teaspoons.roundedForDisplay) tsp \(label), estimated. Cooking fat is hard to see in a photo."
    }

    static let oilGrams = 14.0

    /// Replaces the matched food. Grams carry over to a food with a gram weight; servings never turn into grams.
    mutating func replaceFood(with newFood: FoodDraft) {
        let previousMode = quantityMode
        let carriedGrams = gramsEaten ?? suggestion?.grams
        if case .estimatedFat = origin { estimatedFatAmount = nil }
        countsServings = false
        food = newFood
        if quantityMode == .grams {
            amount = previousMode == .grams ? amount ?? carriedGrams : carriedGrams
        } else if previousMode == .grams {
            amount = nil
        }
    }

    // Same values as the bundled "Olive Oil" food (1 tablespoon).
    private static let oilFallback: FoodDraft = {
        var draft = FoodDraft()
        draft.name = "Olive oil"
        draft.servingDescription = "1 tbsp (14 g)"
        draft.gramsPerServing = oilGrams
        draft.caloriesPerServing = 126
        draft.fatPerServing = 14
        draft.saveAsCustomFood = false
        return draft
    }()

    private static func fatFallback(for kind: MealPhotoHiddenFat.Kind) -> FoodDraft {
        guard kind != .oil else { return oilFallback }
        var draft = FoodDraft()
        draft.name = kind == .butter ? "Butter" : "Salad dressing"
        draft.servingDescription = "1 tablespoon"
        draft.gramsPerServing = 14
        draft.caloriesPerServing = kind == .butter ? 102 : 80
        draft.fatPerServing = kind == .butter ? 11.5 : 8.5
        draft.saveAsCustomFood = false
        return draft
    }
}
