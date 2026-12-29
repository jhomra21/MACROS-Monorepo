import Foundation
import SwiftData

private struct ResolvedMealPhotoFood {
    let draft: FoodDraft
    let foodItemID: UUID
}

extension LogEntryRepository {
    func logMealPhoto(
        actions: [FoodDraftLoggingAction],
        name: String,
        saveToMeals: Bool,
        loggedAt: Date,
        operation: String = "Log meal photo"
    ) throws {
        guard actions.count >= 2 else {
            throw NSError(
                domain: "LogEntryRepository", code: 10, userInfo: [NSLocalizedDescriptionKey: "A meal photo needs at least two items."])
        }
        for action in actions {
            if let error = action.validationError { throw error }
        }
        let mealName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mealName.isEmpty else {
            throw NSError(domain: "LogEntryRepository", code: 11, userInfo: [NSLocalizedDescriptionKey: "Enter a meal name."])
        }

        var imageKeys: [String?] = []
        var loggedEntryID: UUID?
        try PersistenceReporter.persist(in: modelContext.container, operation: operation) { context in
            let foods = try resolveMealPhotoFoods(actions, in: context)
            imageKeys = foods.map(\.draft.imageKey)
            let itemNutrients = zip(foods, actions).map {
                NutritionMath.consumedNutrients(for: $0.0.draft, mode: $0.1.quantityMode, amount: $0.1.quantityAmount)
            }
            let total = NutritionMath.summedNutrients(itemNutrients)
            let mealID = UUID()
            let entry = makeMealPhotoEntry(name: mealName, mealID: mealID, nutrients: total, loggedAt: loggedAt)
            context.insert(entry)
            loggedEntryID = entry.id
            insertMealPhotoSnapshots(
                foods, actions: actions, nutrients: itemNutrients, entry: entry, mealID: mealID, in: context
            )

            if saveToMeals {
                try savePhotoMeal(foods, actions: actions, id: mealID, name: mealName, in: context)
            }
        }

        for imageKey in imageKeys { FoodImageStore.pinInBackground(imageKey) }
        WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: modelContext.container)
        onDailyTotalsChanged?(modelContext.container)
        NotificationCenter.default.post(name: .didSuccessfullyLogFood, object: loggedEntryID?.uuidString)
        NotificationCenter.default.post(name: .logEntryDidMutate, object: loggedEntryID?.uuidString)
    }

    private func resolveMealPhotoFoods(_ actions: [FoodDraftLoggingAction], in context: ModelContext) throws -> [ResolvedMealPhotoFood] {
        try actions.map { action in
            let mode = action.draft.foodItemID == nil ? .userRequested : action.reusableFoodPersistenceMode
            let draft = try resolvedLoggedFoodDraft(
                from: action.draft, reusableFoodPersistenceMode: mode, in: context
            )
            guard let foodItemID = draft.foodItemID else {
                throw NSError(
                    domain: "LogEntryRepository",
                    code: 12,
                    userInfo: [NSLocalizedDescriptionKey: "A food could not be saved for this meal."]
                )
            }
            return ResolvedMealPhotoFood(draft: draft, foodItemID: foodItemID)
        }
    }

    private func makeMealPhotoEntry(
        name: String,
        mealID: UUID,
        nutrients: LoggedFoodNutrients,
        loggedAt: Date
    ) -> LogEntry {
        var draft = FoodDraft()
        draft.name = name
        draft.source = .custom
        draft.servingDescription = "1 meal"
        draft.saveAsCustomFood = false
        draft.caloriesPerServing = nutrients.calories
        draft.proteinPerServing = nutrients.protein
        draft.carbsPerServing = nutrients.carbs
        draft.fatPerServing = nutrients.fat
        draft.saturatedFatPerServing = nutrients.saturatedFat
        draft.fiberPerServing = nutrients.fiber
        draft.sugarsPerServing = nutrients.sugars
        draft.addedSugarsPerServing = nutrients.addedSugars
        draft.sodiumPerServing = nutrients.sodium
        draft.cholesterolPerServing = nutrients.cholesterol
        let entry = makeLogEntry(
            draft: draft,
            loggedAt: loggedAt,
            quantityMode: .servings,
            quantityAmount: 1,
            secondaryNutrientBackfillState: .current
        )
        entry.mealID = mealID
        return entry
    }

    private func insertMealPhotoSnapshots(
        _ foods: [ResolvedMealPhotoFood],
        actions: [FoodDraftLoggingAction],
        nutrients: [LoggedFoodNutrients],
        entry: LogEntry,
        mealID: UUID,
        in context: ModelContext
    ) {
        for ((food, action), consumed) in zip(zip(foods, actions), nutrients) {
            context.insert(
                LoggedMealComponentSnapshot(
                    logEntryID: entry.id,
                    mealID: mealID,
                    foodItemID: food.foodItemID,
                    foodName: food.draft.name,
                    quantityMode: action.quantityMode,
                    quantityAmount: action.quantityAmount,
                    caloriesConsumed: consumed.calories,
                    proteinConsumed: consumed.protein,
                    fatConsumed: consumed.fat,
                    carbsConsumed: consumed.carbs,
                    saturatedFatConsumed: consumed.saturatedFat,
                    fiberConsumed: consumed.fiber,
                    sugarsConsumed: consumed.sugars,
                    addedSugarsConsumed: consumed.addedSugars,
                    sodiumConsumed: consumed.sodium,
                    cholesterolConsumed: consumed.cholesterol
                )
            )
        }
    }

    private func savePhotoMeal(
        _ foods: [ResolvedMealPhotoFood],
        actions: [FoodDraftLoggingAction],
        id: UUID,
        name: String,
        in context: ModelContext
    ) throws {
        let components = zip(foods, actions).map { food, action in
            MealComponentInput(
                foodItemID: food.foodItemID,
                quantityMode: action.quantityMode,
                quantityAmount: action.quantityAmount
            )
        }
        let foodsByID = try MealRepository.foodsByID(for: foods.map(\.foodItemID), in: context)
        let merged = try MealComponentInput.mergingDuplicates(components, foodsByID: foodsByID)
        _ = try MealRepository(modelContext: context).insertMeal(id: id, name: name, components: merged, in: context)
    }
}
