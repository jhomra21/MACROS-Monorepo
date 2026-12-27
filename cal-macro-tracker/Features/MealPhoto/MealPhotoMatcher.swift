import Foundation
import SwiftData

/// A suggestion's food and, when the draft is a household or menu serving, how many of those servings the photo showed.
struct MealPhotoResolvedFood {
    let draft: FoodDraft
    let servings: Double?
}

/// Maps a suggested food to the Worker's menu entry or generic match, then the on-device catalog.
struct MealPhotoMatcher {
    let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// Search phrases from most to least specific: "grilled chicken breast", then "chicken breast".
    static func queries(for name: String) -> [String] {
        let words = name.split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.count > 1 else { return words }
        return (0..<words.count - 1).map { words[$0...].joined(separator: " ") }
    }

    func localMatch(for name: String) -> FoodDraft? {
        for query in Self.queries(for: name) {
            guard let candidates = try? FoodItemLocalSearch.fetchedCandidates(in: modelContext, matching: query),
                let food = FoodItemLocalSearch.rankedFoods(
                    candidates, matching: query, priorities: CommonFoodSeedLoader.staplePriorities
                ).first
            else { continue }
            return FoodDraft(foodItem: food, saveAsCustomFood: false)
        }
        return nil
    }

    func localMatch(sourceIdentifier: String) -> FoodDraft? {
        let descriptor = FetchDescriptor<FoodItem>(
            predicate: #Predicate { food in
                food.sourceIdentifier == sourceIdentifier
            }
        )
        guard let food = try? modelContext.fetch(descriptor).first else { return nil }
        return FoodDraft(foodItem: food, saveAsCustomFood: false)
    }

    /// Order of trust: the chain's official row, then the household portion the photo's unit names, then per-100 g, then the catalog.
    func resolve(_ suggestion: MealPhotoSuggestedFood) -> MealPhotoResolvedFood? {
        if let chain = suggestion.chain, chain.nutritionPreview != nil, let draft = chainDraft(chain) {
            return MealPhotoResolvedFood(draft: draft, servings: 1)
        }
        if let match = suggestion.match {
            if match.portionUnitMatched == true, let portion = match.portions?.first,
                let draft = portionDraft(match, portion: portion)
            {
                return MealPhotoResolvedFood(draft: draft, servings: suggestion.count ?? 1)
            }
            if let draft = serverMatch(match) { return MealPhotoResolvedFood(draft: draft, servings: nil) }
        }
        return localMatch(for: suggestion.name).map { MealPhotoResolvedFood(draft: $0, servings: suggestion.count) }
    }

    /// The generic parts of a chain item, for Change food.
    func alternateDrafts(for suggestion: MealPhotoSuggestedFood) -> [FoodDraft] {
        suggestion.alternates.compactMap(serverMatch)
    }

    private func cachedDraft(externalProductID: String) -> FoodDraft? {
        let repository = FoodItemRepository(modelContext: modelContext)
        guard let cached = try? repository.fetchReusableFood(source: .searchLookup, externalProductID: externalProductID) else {
            return nil
        }
        return FoodDraft(foodItem: cached, saveAsCustomFood: true)
    }

    private func chainDraft(_ chain: RemoteSearchResult) -> FoodDraft? {
        guard chain.source == "restaurantMenus", !chain.name.isEmpty else { return nil }
        return cachedDraft(externalProductID: chain.externalProductID) ?? chain.makeDraft()
    }

    /// One household portion as the serving: per-serving values are the per-100 g values times the portion's gram weight.
    func portionDraft(_ match: MealPhotoFoodMatch, portion: MealPhotoPortion) -> FoodDraft? {
        guard match.source == "usdaFNDDS", match.fdcId > 0, !match.description.isEmpty,
            portion.grams.isFinite, portion.grams > 0, !portion.label.isEmpty
        else { return nil }
        let externalProductID = "usda-fndds:\(match.fdcId):\(Self.portionKey(portion.label))"
        if let cached = cachedDraft(externalProductID: externalProductID) { return cached }
        var draft = baseDraft(match)
        let nutrients = match.per100g
        let scale = portion.grams / 100
        draft.externalProductID = externalProductID
        draft.servingDescription = "\(portion.label) (\(portion.grams.formatted(.number.precision(.fractionLength(0...1)))) g)"
        draft.gramsPerServing = portion.grams
        draft.caloriesPerServing = (nutrients.calories ?? 0) * scale
        draft.proteinPerServing = (nutrients.protein ?? 0) * scale
        draft.carbsPerServing = (nutrients.carbs ?? 0) * scale
        draft.fatPerServing = (nutrients.fat ?? 0) * scale
        draft.saturatedFatPerServing = nutrients.saturatedFat.map { $0 * scale }
        draft.fiberPerServing = nutrients.fiber.map { $0 * scale }
        draft.sugarsPerServing = nutrients.sugars.map { $0 * scale }
        draft.sodiumPerServing = nutrients.sodium.map { $0 * scale }
        draft.cholesterolPerServing = nutrients.cholesterol.map { $0 * scale }
        return draft
    }

    /// Lowercase letters and digits only, so a label can sit inside a cache identifier.
    static func portionKey(_ label: String) -> String {
        label.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: "-")
    }

    func serverMatch(_ match: MealPhotoFoodMatch) -> FoodDraft? {
        guard match.source == "usdaFNDDS", match.fdcId > 0, !match.description.isEmpty else { return nil }
        let externalProductID = "usda-fndds:\(match.fdcId)"
        if let cached = cachedDraft(externalProductID: externalProductID) { return cached }
        let nutrients = match.per100g
        var draft = baseDraft(match)
        draft.externalProductID = externalProductID
        draft.servingDescription = "100 g"
        draft.gramsPerServing = 100
        draft.caloriesPerServing = nutrients.calories ?? 0
        draft.proteinPerServing = nutrients.protein ?? 0
        draft.carbsPerServing = nutrients.carbs ?? 0
        draft.fatPerServing = nutrients.fat ?? 0
        draft.saturatedFatPerServing = nutrients.saturatedFat
        draft.fiberPerServing = nutrients.fiber
        draft.sugarsPerServing = nutrients.sugars
        draft.sodiumPerServing = nutrients.sodium
        draft.cholesterolPerServing = nutrients.cholesterol
        return draft
    }

    private func baseDraft(_ match: MealPhotoFoodMatch) -> FoodDraft {
        var draft = FoodDraft()
        draft.name = match.description
        draft.source = .searchLookup
        draft.sourceName = "USDA FoodData Central (FNDDS)"
        draft.sourceURL = "https://fdc.nal.usda.gov/food-details/\(match.fdcId)/nutrients"
        draft.saveAsCustomFood = true
        return draft
    }
}
