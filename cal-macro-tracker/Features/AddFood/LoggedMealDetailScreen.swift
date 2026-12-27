import SwiftData
import SwiftUI

struct LoggedMealDetailScreen: View {
    @Environment(\.modelContext) private var modelContext

    let entry: LogEntry

    @State private var snapshots: [LoggedMealComponentSnapshot] = []
    @State private var savedMeal: Meal?
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Logged Meal") {
                FoodNutritionRow(
                    name: entry.foodName,
                    subtitle: "\(entry.quantitySummary) • \(entry.dateLogged.timeTitle)",
                    calories: entry.caloriesConsumed,
                    protein: entry.proteinConsumed,
                    carbs: entry.carbsConsumed,
                    fat: entry.fatConsumed
                )
                .wholeNumbers()
                .leading { FoodThumbnailView(imageKey: nil, name: entry.foodName, isMeal: true) }
            }

            Section("Foods") {
                if snapshots.isEmpty {
                    Text("No component snapshot is available for this logged meal.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(snapshots) { snapshot in
                        FoodNutritionRow(
                            name: snapshot.foodName,
                            subtitle: quantitySummary(for: snapshot),
                            calories: snapshot.caloriesConsumed,
                            protein: snapshot.proteinConsumed,
                            carbs: snapshot.carbsConsumed,
                            fat: snapshot.fatConsumed
                        )
                        .wholeNumbers()
                        .leading { FoodThumbnailView(imageKey: nil, name: snapshot.foodName) }
                    }
                }
            }
        }
        .navigationTitle("Meal Details")
        .inlineNavigationTitle()
        .errorBanner(message: $errorMessage)
        .task(id: entry.id) {
            loadDetail()
        }
        .toolbar {
            ToolbarItem(placement: .appTopBarTrailing) {
                if let savedMeal {
                    NavigationLink("Edit Meal") {
                        MealEditorScreen(meal: savedMeal) { _ in
                            loadDetail()
                        } onMealDeleted: {
                            self.savedMeal = nil
                        }
                    }
                } else {
                    Button("Save Meal", action: saveMeal)
                }
            }
        }
    }

    private func loadDetail() {
        do {
            snapshots = try componentSnapshots()
            savedMeal = try entry.mealID.flatMap { try MealRepository(modelContext: modelContext).fetchMeal(id: $0) }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func componentSnapshots() throws -> [LoggedMealComponentSnapshot] {
        let entryID = entry.id
        let descriptor = FetchDescriptor<LoggedMealComponentSnapshot>(
            predicate: #Predicate { snapshot in
                snapshot.logEntryID == entryID
            },
            sortBy: [SortDescriptor(\.foodName)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func quantitySummary(for snapshot: LoggedMealComponentSnapshot) -> String {
        snapshot.quantityModeKind.formattedSummary(amount: snapshot.quantityAmount)
    }

    private func saveMeal() {
        do {
            guard let mealID = entry.mealID else { return }
            let foodIDs = Set(snapshots.map(\.foodItemID))
            let foods = try fetchFoods(with: foodIDs)
            guard foods.count == foodIDs.count else {
                throw NSError(
                    domain: "LoggedMealDetailScreen",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Some foods in this meal were deleted, so it can't be saved."]
                )
            }
            let components = try LoggedMealComponentMerger.merge(
                snapshots: snapshots,
                mealServings: entry.servingsConsumed ?? 0,
                foodsByID: Dictionary(uniqueKeysWithValues: foods.map { ($0.id, $0) })
            )
            savedMeal = try MealRepository(modelContext: modelContext).saveMeal(
                id: mealID,
                name: entry.foodName,
                components: components,
                operation: "Save logged meal"
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func fetchFoods(with ids: Set<UUID>) throws -> [FoodItem] {
        guard ids.isEmpty == false else { return [] }
        let descriptor = FetchDescriptor<FoodItem>(
            predicate: #Predicate { food in ids.contains(food.id) }
        )
        return try modelContext.fetch(descriptor)
    }
}
