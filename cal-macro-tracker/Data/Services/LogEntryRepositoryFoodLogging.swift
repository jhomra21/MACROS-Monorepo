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
            return try logMealAgainReturningID(entry: entry, loggedAt: loggedAt, operation: operation)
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
