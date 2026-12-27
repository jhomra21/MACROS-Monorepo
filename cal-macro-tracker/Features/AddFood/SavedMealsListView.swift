import SwiftData
import SwiftUI

struct SavedMealsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Meal.updatedAt, order: .reverse) private var meals: [Meal]

    let loggingDay: CalendarDay?
    @Binding var searchText: String
    let onMealLogged: () -> Void

    @State private var summariesByMealID: [UUID: MealNutritionSummary] = [:]

    private var matchingMeals: [Meal] {
        let query = MealSearchQuery(searchText)
        guard query.normalizedText.isEmpty == false else { return meals }
        return meals.filter { MealLocalSearch.rank(for: $0, matching: query) != nil }
    }

    var body: some View {
        List {
            if meals.isEmpty, searchText.isEmpty == false {
                ContentUnavailableView.search(text: searchText)
            } else if meals.isEmpty {
                ContentUnavailableView {
                    Label("No Saved Meals", systemImage: "fork.knife")
                } description: {
                    Text("Save foods you eat together, then log them in one tap.")
                } actions: {
                    NavigationLink {
                        MealEditorScreen(loggingDay: loggingDay, onMealLogged: onMealLogged)
                    } label: {
                        Text("Create Meal")
                    }
                }
            } else if matchingMeals.isEmpty, searchText.isEmpty == false {
                ContentUnavailableView.search(text: searchText)
            } else {
                NavigationLink {
                    MealEditorScreen(loggingDay: loggingDay, onMealLogged: onMealLogged)
                } label: {
                    Label("Create Meal", systemImage: "fork.knife")
                }
                .accessibilityIdentifier("create-meal-row")

                ForEach(matchingMeals) { meal in
                    NavigationLink {
                        LogMealScreen(meal: meal, loggingDay: loggingDay, onMealLogged: onMealLogged)
                    } label: {
                        SearchFoodRow(meal: result(for: meal))
                    }
                    .accessibilityIdentifier("food-row-\(meal.name)")
                }
            }
        }
        .listStyle(.plain)
        .task(id: meals.map(\.updatedAt)) {
            do {
                summariesByMealID = try MealRepository.nutritionSummaries(for: meals, in: modelContext)
            } catch {
                summariesByMealID = [:]
            }
        }
    }

    private func result(for meal: Meal) -> LocalMealSearchResult {
        let summary = summariesByMealID[meal.id] ?? MealNutritionSummary(components: [], nutrients: .zero)
        return LocalMealSearchResult(meal: meal, summary: summary)
    }
}
