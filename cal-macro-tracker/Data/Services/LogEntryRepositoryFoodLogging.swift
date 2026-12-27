import Foundation
import SwiftData

extension LogEntryRepository {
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
        if entry.isMealLog {
            let sourceEntryModelID = entry.persistentModelID
            var newEntryID: UUID?
            try PersistenceReporter.persist(in: modelContext.container, operation: operation) { isolatedContext in
                guard let sourceEntry = isolatedContext.model(for: sourceEntryModelID) as? LogEntry else {
                    throw NSError(
                        domain: "LogEntryRepository",
                        code: 3,
                        userInfo: [NSLocalizedDescriptionKey: "Unable to load meal log entry for repeating."]
                    )
                }
                let newEntry = LogEntry(
                    mealID: sourceEntry.mealID,
                    dateLogged: loggedAt,
                    foodName: sourceEntry.foodName,
                    brand: sourceEntry.brand,
                    source: sourceEntry.sourceKind,
                    barcode: sourceEntry.barcode,
                    externalProductID: sourceEntry.externalProductID,
                    sourceName: sourceEntry.sourceName,
                    sourceURL: sourceEntry.sourceURL,
                    imageKey: sourceEntry.imageKey,
                    servingDescription: sourceEntry.servingDescription,
                    gramsPerServing: sourceEntry.gramsPerServing,
                    caloriesPerServing: sourceEntry.caloriesPerServing,
                    proteinPerServing: sourceEntry.proteinPerServing,
                    fatPerServing: sourceEntry.fatPerServing,
                    carbsPerServing: sourceEntry.carbsPerServing,
                    saturatedFatPerServing: sourceEntry.saturatedFatPerServing,
                    fiberPerServing: sourceEntry.fiberPerServing,
                    sugarsPerServing: sourceEntry.sugarsPerServing,
                    addedSugarsPerServing: sourceEntry.addedSugarsPerServing,
                    sodiumPerServing: sourceEntry.sodiumPerServing,
                    cholesterolPerServing: sourceEntry.cholesterolPerServing,
                    quantityMode: sourceEntry.quantityModeKind,
                    servingsConsumed: sourceEntry.servingsConsumed,
                    gramsConsumed: sourceEntry.gramsConsumed,
                    caloriesConsumed: sourceEntry.caloriesConsumed,
                    proteinConsumed: sourceEntry.proteinConsumed,
                    fatConsumed: sourceEntry.fatConsumed,
                    carbsConsumed: sourceEntry.carbsConsumed,
                    saturatedFatConsumed: sourceEntry.saturatedFatConsumed,
                    fiberConsumed: sourceEntry.fiberConsumed,
                    sugarsConsumed: sourceEntry.sugarsConsumed,
                    addedSugarsConsumed: sourceEntry.addedSugarsConsumed,
                    sodiumConsumed: sourceEntry.sodiumConsumed,
                    cholesterolConsumed: sourceEntry.cholesterolConsumed,
                    secondaryNutrientBackfillState: sourceEntry.secondaryNutrientBackfillState
                )
                isolatedContext.insert(newEntry)
                newEntryID = newEntry.id

                let sourceSnapshots = try mealComponentSnapshots(for: sourceEntry.id, in: isolatedContext)
                for snapshot in sourceSnapshots {
                    isolatedContext.insert(
                        LoggedMealComponentSnapshot(
                            logEntryID: newEntry.id,
                            mealID: snapshot.mealID,
                            foodItemID: snapshot.foodItemID,
                            foodName: snapshot.foodName,
                            quantityMode: snapshot.quantityModeKind,
                            quantityAmount: snapshot.quantityAmount,
                            caloriesConsumed: snapshot.caloriesConsumed,
                            proteinConsumed: snapshot.proteinConsumed,
                            fatConsumed: snapshot.fatConsumed,
                            carbsConsumed: snapshot.carbsConsumed,
                            saturatedFatConsumed: snapshot.saturatedFatConsumed,
                            fiberConsumed: snapshot.fiberConsumed,
                            sugarsConsumed: snapshot.sugarsConsumed,
                            addedSugarsConsumed: snapshot.addedSugarsConsumed,
                            sodiumConsumed: snapshot.sodiumConsumed,
                            cholesterolConsumed: snapshot.cholesterolConsumed
                        )
                    )
                }
            }
            WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: modelContext.container)
            onDailyTotalsChanged?(modelContext.container)
            NotificationCenter.default.post(name: .didSuccessfullyLogFood, object: newEntryID?.uuidString)
            NotificationCenter.default.post(name: .logEntryDidMutate, object: newEntryID?.uuidString)
            return newEntryID
        }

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
