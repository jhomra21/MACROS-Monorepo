import Foundation
import SwiftData

enum LoggedMealComponentMerger {
    static func merge(
        snapshots: [LoggedMealComponentSnapshot],
        mealServings: Double,
        foodsByID: [UUID: FoodItem]
    ) throws -> [MealComponentInput] {
        guard mealServings.isFinite, mealServings > 0 else {
            throw FoodDraftValidationError.invalidQuantity
        }

        var inputs: [MealComponentInput] = []
        inputs.reserveCapacity(snapshots.count)
        for snapshot in snapshots {
            guard foodsByID[snapshot.foodItemID] != nil else {
                throw NSError(
                    domain: "LoggedMealComponentMerger",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Some foods in this meal were deleted, so it can't be saved."]
                )
            }

            let amount = snapshot.quantityAmount / mealServings
            guard amount.isFinite, amount > 0 else {
                throw FoodDraftValidationError.invalidQuantity
            }
            inputs.append(
                MealComponentInput(
                    foodItemID: snapshot.foodItemID,
                    quantityMode: snapshot.quantityModeKind,
                    quantityAmount: amount
                )
            )
        }

        let hasUnconvertibleMixedModes = Dictionary(grouping: inputs, by: \.foodItemID).contains { id, duplicates in
            guard Set(duplicates.map(\.quantityMode)).count > 1 else { return false }
            guard let gramsPerServing = foodsByID[id]?.gramsPerServing else { return true }
            return !gramsPerServing.isFinite || gramsPerServing <= 0
        }
        guard !hasUnconvertibleMixedModes else {
            throw NSError(
                domain: "LoggedMealComponentMerger",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "These duplicate food amounts can't be combined because grams per serving is unavailable."
                ]
            )
        }

        return try MealComponentInput.mergingDuplicates(inputs, foodsByID: foodsByID)
    }
}
