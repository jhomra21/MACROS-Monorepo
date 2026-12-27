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

        var merged: [UUID: (mode: QuantityMode, amount: Double)] = [:]
        for snapshot in snapshots {
            guard let food = foodsByID[snapshot.foodItemID] else {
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
            guard let current = merged[snapshot.foodItemID] else {
                merged[snapshot.foodItemID] = (snapshot.quantityModeKind, amount)
                continue
            }

            if current.mode == snapshot.quantityModeKind {
                merged[snapshot.foodItemID] = (current.mode, current.amount + amount)
            } else {
                guard let gramsPerServing = food.gramsPerServing, gramsPerServing > 0 else {
                    throw NSError(
                        domain: "LoggedMealComponentMerger",
                        code: 2,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "These duplicate food amounts can't be combined because grams per serving is unavailable."
                        ]
                    )
                }
                let currentGrams = current.mode == .grams ? current.amount : current.amount * gramsPerServing
                let addedGrams = snapshot.quantityModeKind == .grams ? amount : amount * gramsPerServing
                merged[snapshot.foodItemID] = (.grams, currentGrams + addedGrams)
            }
        }

        return merged.map { id, value in
            MealComponentInput(foodItemID: id, quantityMode: value.mode, quantityAmount: value.amount)
        }.sorted { $0.foodItemID.uuidString < $1.foodItemID.uuidString }
    }
}
