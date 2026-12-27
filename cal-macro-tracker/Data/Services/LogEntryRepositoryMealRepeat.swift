import Foundation
import SwiftData

extension LogEntryRepository {
    func logMealAgainReturningID(entry: LogEntry, loggedAt: Date, operation: String) throws -> UUID? {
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
}
