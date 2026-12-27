import SwiftData
import SwiftUI

struct SavedMealsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Meal.updatedAt, order: .reverse) private var meals: [Meal]

    let loggingDay: CalendarDay?
    let searchText: String
    let onMealLogged: () -> Void

    @State private var selectedMeal: Meal?
    @State private var isPresentingMealEditor = false
    @State private var summariesByMealID: [UUID: MealNutritionSummary] = [:]
    @State private var isLoadingSummaries = true
    @State private var didFailToLoadSummaries = false
    @State private var errorMessage: String?

    private var matchingMeals: [Meal] {
        let query = MealSearchQuery(searchText)
        guard query.normalizedText.isEmpty == false else { return meals }
        return meals.filter { MealLocalSearch.rank(for: $0, matching: query) != nil }
    }

    private var summariesAreReady: Bool {
        !isLoadingSummaries && errorMessage == nil && meals.allSatisfy { summariesByMealID[$0.id] != nil }
    }

    var body: some View {
        Group {
            if meals.isEmpty {
                if searchText.isEmpty {
                    ContentUnavailableView {
                        Label("No Saved Meals", systemImage: "fork.knife")
                    } description: {
                        Text("Save foods you eat together and log them as one meal.")
                    } actions: {
                        Button("Create Meal", systemImage: "fork.knife", action: createMeal)
                    }
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            } else {
                List {
                    NavigationLink {
                        MealEditorScreen(loggingDay: loggingDay, onMealLogged: onMealLogged)
                    } label: {
                        Label("Create Meal", systemImage: "fork.knife")
                    }
                    .accessibilityIdentifier("create-meal-row")

                    if isLoadingSummaries || !summariesAreReady && !didFailToLoadSummaries {
                        HStack {
                            ProgressView()
                            Text("Loading saved meals…")
                                .foregroundStyle(.secondary)
                        }
                        .searchMessageRow()
                    } else if !didFailToLoadSummaries {
                        ForEach(matchingMeals) { meal in
                            if let summary = summariesByMealID[meal.id] {
                                Button {
                                    selectedMeal = meal
                                } label: {
                                    SearchFoodRow(meal: LocalMealSearchResult(meal: meal, summary: summary))
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("food-row-\(meal.name)")
                                .environment(\.defaultMinListRowHeight, 0)
                                .listRowInsets(SearchFoodSpacing.foodRowInsets)
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .overlay {
                    if summariesAreReady, matchingMeals.isEmpty, searchText.isEmpty == false {
                        ContentUnavailableView.search(text: searchText)
                    }
                }
            }
        }
        .errorBanner(message: $errorMessage)
        .navigationDestination(isPresented: $isPresentingMealEditor) {
            MealEditorScreen(loggingDay: loggingDay, onMealLogged: onMealLogged)
        }
        .navigationDestination(item: $selectedMeal) { meal in
            LogMealScreen(meal: meal, loggingDay: loggingDay, onMealLogged: onMealLogged)
        }
        .task(id: meals.map(\.updatedAt)) {
            isLoadingSummaries = true
            didFailToLoadSummaries = false
            errorMessage = nil
            summariesByMealID = [:]
            do {
                summariesByMealID = try MealRepository.nutritionSummaries(for: meals, in: modelContext)
            } catch {
                didFailToLoadSummaries = true
                errorMessage = error.localizedDescription
            }
            isLoadingSummaries = false
        }
    }

    private func createMeal() {
        isPresentingMealEditor = true
    }
}
