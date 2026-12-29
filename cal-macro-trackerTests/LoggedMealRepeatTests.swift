import SwiftData
import XCTest
@testable import cal_macro_tracker

@MainActor
final class LoggedMealRepeatTests: XCTestCase {
    func testLogAgainCopiesMealAmountsAndSnapshotsWithoutSavedMeal() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let mealID = UUID()
        let entry = LogEntry(
            mealID: mealID,
            dateLogged: .now,
            foodName: "Deleted Meal",
            source: .custom,
            servingDescription: "1 meal",
            caloriesPerServing: 420,
            proteinPerServing: 24,
            fatPerServing: 12,
            carbsPerServing: 48,
            quantityMode: .servings,
            servingsConsumed: 1.5,
            caloriesConsumed: 630,
            proteinConsumed: 36,
            fatConsumed: 18,
            carbsConsumed: 72
        )
        context.insert(entry)
        let original = LoggedMealComponentSnapshot(
            logEntryID: entry.id,
            mealID: mealID,
            foodItemID: UUID(),
            foodName: "Eggs",
            quantityMode: .servings,
            quantityAmount: 3,
            caloriesConsumed: 210,
            proteinConsumed: 18,
            fatConsumed: 15,
            carbsConsumed: 3
        )
        context.insert(original)
        try context.save()

        let repository = LogEntryRepository(modelContext: context)
        let newID = try XCTUnwrap(repository.logAgainReturningID(entry: entry, loggedAt: .now, operation: "Test meal repeat"))
        let copied = try XCTUnwrap(try context.fetch(FetchDescriptor<LogEntry>()).first { $0.id == newID })
        let snapshots = try context.fetch(FetchDescriptor<LoggedMealComponentSnapshot>())

        XCTAssertEqual(copied.mealID, mealID)
        XCTAssertEqual(copied.foodName, entry.foodName)
        XCTAssertEqual(copied.servingsConsumed, 1.5)
        XCTAssertEqual(copied.caloriesConsumed, 630)
        XCTAssertEqual(snapshots.count, 2)
        XCTAssertTrue(snapshots.contains { $0.logEntryID == newID && $0.foodName == "Eggs" })

        try repository.delete(entry: copied, operation: "Undo meal repeat")
        XCTAssertEqual(try context.fetch(FetchDescriptor<LoggedMealComponentSnapshot>()).count, 1)
    }

    func testLogAgainCopiesMealEvenWithoutComponentSnapshots() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let entry = LogEntry(
            mealID: UUID(),
            dateLogged: .now,
            foodName: "Snapshotless Meal",
            source: .custom,
            servingDescription: "1 meal",
            caloriesPerServing: 100,
            proteinPerServing: 5,
            fatPerServing: 2,
            carbsPerServing: 10,
            quantityMode: .servings,
            servingsConsumed: 1,
            caloriesConsumed: 100,
            proteinConsumed: 5,
            fatConsumed: 2,
            carbsConsumed: 10
        )
        context.insert(entry)
        try context.save()

        let newID = try XCTUnwrap(
            LogEntryRepository(modelContext: context).logAgainReturningID(
                entry: entry,
                loggedAt: .now,
                operation: "Test snapshotless repeat"
            )
        )

        XCTAssertEqual(try context.fetch(FetchDescriptor<LoggedMealComponentSnapshot>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<LogEntry>()).filter { $0.id == newID }.count, 1)
    }

    func testSavingLoggedMealMergesDuplicateFoodsAndConvertsMixedModesToGrams() throws {
        let foodID = UUID()
        let food = FoodItem(
            id: foodID,
            name: "Rice",
            source: .custom,
            servingDescription: "cup",
            gramsPerServing: 180,
            caloriesPerServing: 200,
            proteinPerServing: 4,
            fatPerServing: 1,
            carbsPerServing: 45
        )
        let mealID = UUID()
        let snapshots = [
            LoggedMealComponentSnapshot(
                logEntryID: UUID(), mealID: mealID, foodItemID: foodID, foodName: "Rice",
                quantityMode: .servings, quantityAmount: 2, caloriesConsumed: 400,
                proteinConsumed: 8, fatConsumed: 2, carbsConsumed: 90
            ),
            LoggedMealComponentSnapshot(
                logEntryID: UUID(), mealID: mealID, foodItemID: foodID, foodName: "Rice",
                quantityMode: .grams, quantityAmount: 90, caloriesConsumed: 100,
                proteinConsumed: 2, fatConsumed: 0.5, carbsConsumed: 22.5
            ),
            LoggedMealComponentSnapshot(
                logEntryID: UUID(), mealID: mealID, foodItemID: foodID, foodName: "Rice",
                quantityMode: .servings, quantityAmount: 1, caloriesConsumed: 200,
                proteinConsumed: 4, fatConsumed: 1, carbsConsumed: 45
            )
        ]

        let merged = try LoggedMealComponentMerger.merge(
            snapshots: snapshots,
            mealServings: 1,
            foodsByID: [foodID: food]
        )

        XCTAssertEqual(merged.count, 1)
        XCTAssertEqual(merged.first?.quantityMode, .grams)
        XCTAssertEqual(merged.first?.quantityAmount, 630)
    }

    func testSavingLoggedMealRejectsDeletedComponentFood() {
        let snapshot = LoggedMealComponentSnapshot(
            logEntryID: UUID(), mealID: UUID(), foodItemID: UUID(), foodName: "Missing",
            quantityMode: .servings, quantityAmount: 1, caloriesConsumed: 1,
            proteinConsumed: 1, fatConsumed: 1, carbsConsumed: 1
        )
        XCTAssertThrowsError(
            try LoggedMealComponentMerger.merge(snapshots: [snapshot], mealServings: 1, foodsByID: [:])
        ) { error in
            XCTAssertEqual(error.localizedDescription, "Some foods in this meal were deleted, so it can't be saved.")
        }
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: FoodItem.self, Meal.self, MealComponent.self, LoggedMealComponentSnapshot.self, LogEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }
}
