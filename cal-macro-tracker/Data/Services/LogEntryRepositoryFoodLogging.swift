import Foundation
import SwiftData

extension LogEntryRepository {
    func logMealPhoto(
        actions: [FoodDraftLoggingAction],
        name: String,
        saveToMeals: Bool,
        loggedAt: Date,
        operation: String = "Log meal photo"
    ) throws {
        guard actions.count >= 2 else { throw FoodDraftValidationError.invalidQuantity }
        for action in actions {
            if let error = action.validationError { throw error }
        }
        let mealName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mealName.isEmpty else { throw FoodDraftValidationError.invalidQuantity }
        var imageKeys: [String?] = []
        var entryID: UUID?
        try PersistenceReporter.persist(in: modelContext.container, operation: operation) { context in
            let foodRepository = FoodItemRepository(modelContext: context)
            var drafts: [FoodDraft] = []
            for action in actions {
                var persistenceMode = action.reusableFoodPersistenceMode
                if action.draft.foodItemID == nil { persistenceMode = .userRequested }
                let draft = try resolvedLoggedFoodDraft(
                    from: action.draft, reusableFoodPersistenceMode: persistenceMode, in: context
                )
                guard draft.foodItemID != nil else { throw FoodDraftValidationError.invalidQuantity }
                drafts.append(draft)
                imageKeys.append(draft.imageKey)
            }
            let itemNutrients = zip(drafts, actions).map {
                NutritionMath.consumedNutrients(for: $0.0, mode: $0.1.quantityMode, amount: $0.1.quantityAmount)
            }
            let total = NutritionMath.summedNutrients(itemNutrients)
            let mealID = UUID()
            let components = zip(drafts, actions).compactMap { draft, action -> MealComponentInput? in
                guard let foodItemID = draft.foodItemID else { return nil }
                return MealComponentInput(
                    foodItemID: foodItemID, quantityMode: action.quantityMode, quantityAmount: action.quantityAmount
                )
            }
            var foodsByID: [UUID: FoodItem] = [:]
            for draft in drafts {
                guard let id = draft.foodItemID, foodsByID[id] == nil else { continue }
                if let food = try foodRepository.fetchReusableFood(id: id) { foodsByID[id] = food }
            }
            let merged = try MealComponentInput.mergingDuplicates(components, foodsByID: foodsByID)
            if saveToMeals {
                _ = try MealRepository(modelContext: context).insertMeal(
                    id: mealID, name: mealName, components: merged, in: context
                )
            }
            var mealDraft = FoodDraft()
            mealDraft.name = mealName
            mealDraft.source = .custom
            mealDraft.servingDescription = "1 meal"
            mealDraft.saveAsCustomFood = false
            mealDraft.caloriesPerServing = total.calories
            mealDraft.proteinPerServing = total.protein
            mealDraft.carbsPerServing = total.carbs
            mealDraft.fatPerServing = total.fat
            mealDraft.saturatedFatPerServing = total.saturatedFat
            mealDraft.fiberPerServing = total.fiber
            mealDraft.sugarsPerServing = total.sugars
            mealDraft.addedSugarsPerServing = total.addedSugars
            mealDraft.sodiumPerServing = total.sodium
            mealDraft.cholesterolPerServing = total.cholesterol
            let entry = makeLogEntry(
                draft: mealDraft, loggedAt: loggedAt, quantityMode: .servings, quantityAmount: 1,
                secondaryNutrientBackfillState: .current
            )
            entry.mealID = mealID
            context.insert(entry)
            entryID = entry.id
            for ((draft, action), nutrients) in zip(zip(drafts, actions), itemNutrients) {
                guard let foodItemID = draft.foodItemID else { continue }
                context.insert(
                    LoggedMealComponentSnapshot(
                        logEntryID: entry.id, mealID: mealID, foodItemID: foodItemID, foodName: draft.name,
                        quantityMode: action.quantityMode, quantityAmount: action.quantityAmount,
                        caloriesConsumed: nutrients.calories, proteinConsumed: nutrients.protein,
                        fatConsumed: nutrients.fat, carbsConsumed: nutrients.carbs,
                        saturatedFatConsumed: nutrients.saturatedFat, fiberConsumed: nutrients.fiber,
                        sugarsConsumed: nutrients.sugars, addedSugarsConsumed: nutrients.addedSugars,
                        sodiumConsumed: nutrients.sodium, cholesterolConsumed: nutrients.cholesterol
                    )
                )
            }
        }
        for key in imageKeys { FoodImageStore.pinInBackground(key) }
        WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: modelContext.container)
        onDailyTotalsChanged?(modelContext.container)
        NotificationCenter.default.post(name: .didSuccessfullyLogFood, object: entryID?.uuidString)
        NotificationCenter.default.post(name: .logEntryDidMutate, object: entryID?.uuidString)
    }

    func saveEdits(
        entry: LogEntry,
        action: FoodDraftLoggingAction,
        operation: String
    ) throws {
        if let validationError = action.validationError {
            throw validationError
        }

        let entryID = entry.persistentModelID

        try PersistenceReporter.persist(in: modelContext.container, operation: operation) { isolatedContext in
            guard let isolatedEntry = isolatedContext.model(for: entryID) as? LogEntry else {
                throw NSError(
                    domain: "LogEntryRepository", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to load log entry for saving."])
            }

            let editedEntryResolution = resolvedEditedEntry(
                from: action.draft,
                entry: isolatedEntry
            )

            apply(
                draft: editedEntryResolution.draft,
                quantityMode: action.quantityMode,
                quantityAmount: action.quantityAmount,
                secondaryNutrientBackfillState: editedEntryResolution.secondaryNutrientBackfillState,
                to: isolatedEntry
            )
        }

        FoodImageStore.pinInBackground(action.draft.imageKey)
        WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: modelContext.container)
        onDailyTotalsChanged?(modelContext.container)
        NotificationCenter.default.post(name: .logEntryDidMutate, object: entry.id.uuidString)
    }

    func delete(entry: LogEntry, operation: String) throws {
        let entryID = entry.persistentModelID

        try PersistenceReporter.persist(in: modelContext.container, operation: operation) { isolatedContext in
            guard let isolatedEntry = isolatedContext.model(for: entryID) as? LogEntry else {
                throw NSError(
                    domain: "LogEntryRepository", code: 2, userInfo: [NSLocalizedDescriptionKey: "Unable to load log entry for deletion."])
            }

            let logEntryID = isolatedEntry.id
            let snapshots = try mealComponentSnapshots(for: logEntryID, in: isolatedContext)
            for snapshot in snapshots {
                isolatedContext.delete(snapshot)
            }
            isolatedContext.delete(isolatedEntry)
        }

        WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: modelContext.container)
        onDailyTotalsChanged?(modelContext.container)
        NotificationCenter.default.post(name: .logEntryDidDelete, object: entry.id.uuidString)
    }

    func logAgain(entry: LogEntry, loggedAt: Date = .now, operation: String) throws {
        _ = try logAgainReturningID(entry: entry, loggedAt: loggedAt, operation: operation)
    }

    /// Logs the entry's own confirmed amount again and returns the new entry's id, so a caller can offer Undo.
    func logAgainReturningID(entry: LogEntry, loggedAt: Date = .now, operation: String) throws -> UUID? {
        let draft = FoodDraft(logEntry: entry, saveAsCustomFood: false)
        let quantityMode = entry.quantityModeKind
        let quantityAmount = quantityMode == .servings ? (entry.servingsConsumed ?? 0) : (entry.gramsConsumed ?? 0)

        return try logFoodReturningID(
            action: FoodDraftLoggingAction(
                draft: draft,
                quantityMode: quantityMode,
                quantityAmount: quantityAmount,
                reusableFoodPersistenceMode: .none
            ),
            loggedAt: loggedAt,
            operation: operation
        )
    }

    func logFood(
        draft: FoodDraft,
        reusableFoodPersistenceMode: ReusableFoodPersistenceMode,
        loggedAt: Date = .now,
        quantityMode: QuantityMode,
        quantityAmount: Double,
        operation: String
    ) throws {
        try logFood(
            action: FoodDraftLoggingAction(
                draft: draft,
                quantityMode: quantityMode,
                quantityAmount: quantityAmount,
                reusableFoodPersistenceMode: reusableFoodPersistenceMode
            ),
            loggedAt: loggedAt,
            operation: operation
        )
    }

    func logFood(
        action: FoodDraftLoggingAction,
        loggedAt: Date = .now,
        operation: String
    ) throws {
        _ = try logFoodReturningID(action: action, loggedAt: loggedAt, operation: operation)
    }

    private func logFoodReturningID(
        action: FoodDraftLoggingAction,
        loggedAt: Date,
        operation: String
    ) throws -> UUID? {
        if let validationError = action.validationError {
            throw validationError
        }

        var loggedEntryID: UUID?
        try PersistenceReporter.persist(in: modelContext.container, operation: operation) { isolatedContext in
            let resolvedDraft = try resolvedLoggedFoodDraft(
                from: action.draft,
                reusableFoodPersistenceMode: action.reusableFoodPersistenceMode,
                in: isolatedContext
            )
            let entry = makeLogEntry(
                draft: resolvedDraft,
                loggedAt: loggedAt,
                quantityMode: action.quantityMode,
                quantityAmount: action.quantityAmount,
                secondaryNutrientBackfillState: SecondaryNutrientBackfillPolicy.resolvedStateForNewRecord(from: resolvedDraft)
            )

            isolatedContext.insert(entry)
            loggedEntryID = entry.id
        }

        FoodImageStore.pinInBackground(action.draft.imageKey)
        WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: modelContext.container)
        onDailyTotalsChanged?(modelContext.container)
        NotificationCenter.default.post(name: .didSuccessfullyLogFood, object: loggedEntryID?.uuidString)
        NotificationCenter.default.post(name: .logEntryDidMutate, object: loggedEntryID?.uuidString)
        return loggedEntryID
    }

    private func resolvedLoggedFoodDraft(
        from draft: FoodDraft,
        reusableFoodPersistenceMode: ReusableFoodPersistenceMode,
        in context: ModelContext
    ) throws -> FoodDraft {
        guard reusableFoodPersistenceMode.shouldPersistReusableFood else {
            return draft
        }

        let storedFood = try FoodItemRepository(modelContext: context).upsertReusableFood(from: draft, in: context)
        return FoodDraft(foodItem: storedFood, saveAsCustomFood: draft.saveAsCustomFood)
    }
}
