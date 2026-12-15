import SwiftData
import SwiftUI

enum SearchFoodSpacing {
    /// The list's content margin: rows, pills and headers all start here.
    static let contentMargin: CGFloat = 16
    static let rowSpacing: CGFloat = 12
    static let rowVertical: CGFloat = 10
    static let pillSpacing: CGFloat = 8
    static let pillMaxWidth: CGFloat = 220
    /// Room above and below the pills for the glass edge, which draws outside the button.
    static let pillRowVertical: CGFloat = 6
    static let pillHorizontalPadding: CGFloat = 14
    static let pillVerticalPadding: CGFloat = 8
}

extension FoodSuggestion: Hashable {
    static func == (lhs: FoodSuggestion, rhs: FoodSuggestion) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

nonisolated struct LocalFoodSearchResult: Identifiable, Sendable {
    let id: UUID
    let name: String
    let brand: String?
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    let savedFoodID: UUID?
    let imageKey: String?

    nonisolated init(food: FoodItem) {
        id = food.id
        name = food.name
        brand = food.brand
        imageKey = food.imageKey
        calories = food.caloriesPerServing
        protein = food.proteinPerServing
        carbs = food.carbsPerServing
        fat = food.fatPerServing
        savedFoodID = food.source == FoodSource.common.rawValue ? nil : food.id
    }
}

nonisolated enum LocalAddFoodSearchResult: Identifiable, Sendable {
    case food(LocalFoodSearchResult)
    case meal(LocalMealSearchResult)

    var id: UUID {
        switch self {
        case let .food(food):
            food.id
        case let .meal(meal):
            meal.id
        }
    }
}

nonisolated struct LocalMealSearchResult: Identifiable, Sendable {
    let id: UUID
    let name: String
    let componentPreview: String
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double

    init(meal: Meal, summary: MealNutritionSummary) {
        id = meal.id
        name = meal.name
        componentPreview = summary.components.prefix(3).map { $0.food.name }.joined(separator: ", ")
        calories = summary.nutrients.calories
        protein = summary.nutrients.protein
        carbs = summary.nutrients.carbs
        fat = summary.nutrients.fat
    }
}

struct SearchFoodListView: View {
    @Environment(\.modelContext) private var modelContext

    let loggingDay: CalendarDay?
    let suggestions: [FoodSuggestion]
    let remoteSearch: FoodSearchSession
    let searchText: String
    /// The latest logged entry per saved food, so a recent row can repeat the amount the user confirmed.
    let lastEntryByFoodID: [UUID: LogEntry]
    let onFoodLogged: () -> Void
    let onScrollOffsetChange: (CGFloat) -> Void
    let onEnterManually: (String) -> Void
    let onScanInstead: () -> Void

    @State private var localSearch = LocalSearchState<LocalAddFoodSearchResult>()
    @State private var selectedLocalFoodDraft: FoodDraft?
    @State private var selectedMeal: Meal?
    @State private var selectedRemoteResult: RemoteSearchResult?
    @State private var selectedSuggestion: FoodSuggestion?

    var body: some View {
        List {
            if suggestions.isEmpty == false {
                Section {
                    suggestionPillRow
                        .listRowInsets(
                            EdgeInsets(
                                top: SearchFoodSpacing.pillRowVertical, leading: 0, bottom: SearchFoodSpacing.pillRowVertical, trailing: 0)
                        )
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listSectionSpacing(0)
            }

            Section {
                if localResults.isEmpty {
                    if isLocalSearchLoading {
                        HStack {
                            ProgressView()
                            Text("Searching on-device foods and meals…")
                        }
                        .searchMessageRow()
                    } else {
                        Text(localEmptyMessage)
                            .searchMessageRow()
                    }
                } else {
                    ForEach(localResults) { result in
                        localResultLink(for: result)
                            .environment(\.defaultMinListRowHeight, 0)
                            .listRowInsets(foodRowInsets)
                    }
                }
            } header: {
                Text("On Device")
            } footer: {
                if let localResultsFooter {
                    Text(localResultsFooter)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .textCase(nil)
                }
            }

            FoodSearchResultsSection(
                session: remoteSearch,
                query: searchText.trimmingCharacters(in: .whitespacesAndNewlines),
                onEnterManually: onEnterManually,
                onScanInstead: onScanInstead
            ) { result in
                selectedRemoteResult = result
            }
        }
        .listStyle(.plain)
        .listSectionSpacing(.compact)
        .oneTapRepeat(loggingDay: loggingDay)
        .savedFoodDeletion { id in
            localSearch.invalidate(removing: id, visibleFor: trimmedQuery)
        } onRestored: { _ in
            localSearch.invalidate(visibleFor: trimmedQuery)
        }
        .onScrollGeometryChange(for: CGFloat.self) { scrollGeometry in
            max(0, scrollGeometry.contentOffset.y)
        } action: { _, newOffset in
            onScrollOffsetChange(newOffset)
        }
        .task(id: FoodSearchRequest(query: searchText, revision: localSearch.revision)) {
            await updateLocalFoods(for: trimmedQuery, revision: localSearch.revision)
        }
        .task(id: FoodSearchRequest(query: searchText, revision: remoteSearch.revision)) {
            await remoteSearch.load(query: searchText)
        }
        .navigationDestination(item: $selectedLocalFoodDraft) { draft in
            LogFoodScreen(
                initialDraft: draft,
                loggingDay: loggingDay,
                showsSourceAttribution: false,
                onFoodLogged: onFoodLogged
            )
        }
        .navigationDestination(item: $selectedSuggestion) { suggestion in
            suggestionDestination(for: suggestion)
        }
        .navigationDestination(item: $selectedMeal) { meal in
            LogMealScreen(meal: meal, loggingDay: loggingDay, onMealLogged: onFoodLogged)
        }
        .navigationDestination(item: $selectedRemoteResult) { result in
            RemoteSearchSelectionScreen(
                result: result,
                loggingDay: loggingDay,
                onFoodLogged: onFoodLogged
            )
        }
    }

    private var foodRowInsets: EdgeInsets {
        EdgeInsets(
            top: 0,
            leading: SearchFoodSpacing.contentMargin,
            bottom: 0,
            trailing: SearchFoodSpacing.contentMargin
        )
    }

    private var suggestionPillRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: SearchFoodSpacing.pillSpacing) {
                HStack(spacing: SearchFoodSpacing.pillSpacing) {
                    ForEach(suggestions) { suggestion in
                        suggestionLink(for: suggestion)
                    }
                }
            }
            .padding(.horizontal, SearchFoodSpacing.contentMargin)
        }
        .scrollClipDisabled()
    }

    private func suggestionLink(for suggestion: FoodSuggestion) -> some View {
        Button {
            selectedSuggestion = suggestion
        } label: {
            SuggestionGlassPillLabel(title: suggestion.foodName)
                .contentShape(.contextMenuPreview, Capsule())
                .repeatLogActions(suggestion.repeatEntry, offersSwipe: false)
        }
        .buttonStyle(.glass)
        .accessibilityIdentifier("suggestion-pill-\(suggestion.foodName)")
    }

    private func suggestionDestination(for suggestion: FoodSuggestion) -> some View {
        let initialAmounts = FoodQuantityState.initialAmounts(for: suggestion.sourceEntry)
        let initialQuantityAmount =
            suggestion.sourceEntry.quantityModeKind == .servings ? initialAmounts.servings : initialAmounts.grams

        return LogFoodScreen(
            initialDraft: FoodDraft(logEntry: suggestion.sourceEntry, saveAsCustomFood: false),
            loggingDay: loggingDay,
            initialQuantityMode: suggestion.sourceEntry.quantityModeKind,
            initialQuantityAmount: initialQuantityAmount,
            showsSourceAttribution: false,
            onFoodLogged: onFoodLogged
        )
    }

    @ViewBuilder
    private func localResultLink(for result: LocalAddFoodSearchResult) -> some View {
        switch result {
        case let .food(food):
            Button {
                selectedLocalFoodDraft = localFoodDraft(for: food.id)
            } label: {
                SearchFoodRow(food: food)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("food-row-\(food.name)")
            .repeatLogActions(lastEntryByFoodID[food.id], offersSwipe: true)
            .savedFoodDeleteSwipeAction(foodID: food.savedFoodID)
        case let .meal(meal):
            Button {
                selectedMeal = localMeal(for: meal.id)
            } label: {
                SearchFoodRow(meal: meal)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("food-row-\(meal.name)")
        }
    }

    private var trimmedQuery: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var localResults: [LocalAddFoodSearchResult] { localSearch.results(forQuery: trimmedQuery) ?? [] }

    /// True until a search for what is typed now has finished, so rows for an earlier query never show.
    private var isLocalSearchLoading: Bool { localSearch.results(forQuery: trimmedQuery) == nil }

    private var localEmptyMessage: String {
        if searchText.isEmpty {
            return "No saved foods or meals available on device yet."
        }

        return "No on-device foods or meals match this search yet."
    }

    private var localResultsFooter: String? {
        if searchText.isEmpty {
            return localResults.isEmpty ? nil : "\(localResults.count) recent on-device items shown"
        }

        return localResults.isEmpty ? nil : "\(localResults.count) on-device matches shown"
    }

    private func updateLocalFoods(for trimmedQuery: String, revision: Int) async {
        // The context is made inside the detached task so every model object stays on that task's thread. Only
        // value results come back.
        let container = modelContext.container
        let searchTask = Task.detached(priority: .userInitiated) {
            LocalAddFoodSearch.results(matching: trimmedQuery, in: ModelContext(container))
        }

        let results = await withTaskCancellationHandler {
            await searchTask.value
        } onCancel: {
            searchTask.cancel()
        }

        guard !Task.isCancelled else { return }
        localSearch.accept(results, forQuery: trimmedQuery, revision: revision)
    }

    private func localFoodDraft(for id: UUID) -> FoodDraft? {
        var descriptor = FetchDescriptor<FoodItem>(
            predicate: #Predicate { food in
                food.id == id
            }
        )
        descriptor.fetchLimit = 1

        guard let food = try? modelContext.fetch(descriptor).first else { return nil }
        return FoodDraft(foodItem: food, saveAsCustomFood: false)
    }

    private func localMeal(for id: UUID) -> Meal? {
        var descriptor = FetchDescriptor<Meal>(
            predicate: #Predicate { meal in
                meal.id == id
            }
        )
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }
}

/// The on-device search behind Add Food, free of the main actor. It reads the store on the context it is given and
/// returns value types only, so no SwiftData object leaves the caller's thread.
nonisolated enum LocalAddFoodSearch {
    static func results(matching trimmedQuery: String, in context: ModelContext) -> [LocalAddFoodSearchResult] {
        guard Task.isCancelled == false else { return [] }

        let normalizedQuery = FoodItemSearchQuery(trimmedQuery).normalizedText
        let fieldPrefixQuery = " \(normalizedQuery)"

        do {
            guard trimmedQuery.isEmpty == false else {
                let recentMeals = try recentLocalMeals(in: context)
                try Task.checkCancellation()
                let summariesByMealID = try MealRepository.nutritionSummaries(for: recentMeals, in: context)
                try Task.checkCancellation()
                let foods = try recentLocalFoods(in: context).map { food in
                    RecentLocalAddFoodSearchResult(
                        result: .food(LocalFoodSearchResult(food: food)),
                        updatedAt: food.updatedAt,
                        name: food.name
                    )
                }
                let meals = recentMeals.map { meal in
                    RecentLocalAddFoodSearchResult(
                        result: .meal(LocalMealSearchResult(meal: meal, summary: summariesByMealID[meal.id]!)),
                        updatedAt: meal.updatedAt,
                        name: meal.name
                    )
                }
                return Array((foods + meals).sortedForRecentResults().prefix(60).map(\.result))
            }

            let foods = try FoodItemLocalSearch.fetchedCandidates(in: context, matching: trimmedQuery)
            try Task.checkCancellation()
            let searchTerm = FoodItemSearchQuery(trimmedQuery).searchTerm
            let mealCandidates = try localMealCandidates(
                in: context,
                normalizedQuery: normalizedQuery,
                fieldPrefixQuery: fieldPrefixQuery,
                searchTerm: searchTerm
            )
            try Task.checkCancellation()

            let summariesByMealID = try MealRepository.nutritionSummaries(for: mealCandidates, in: context)
            try Task.checkCancellation()
            let foodQuery = FoodItemSearchQuery(trimmedQuery)
            let mealQuery = MealSearchQuery(trimmedQuery)
            let foodResults = try foods.compactMap { food -> RankedLocalAddFoodSearchResult? in
                try Task.checkCancellation()
                guard
                    let rank = FoodItemLocalSearch.rank(for: food, matching: foodQuery)
                else { return nil }
                return RankedLocalAddFoodSearchResult(
                    result: .food(LocalFoodSearchResult(food: food)),
                    rank: rank,
                    name: food.name,
                    searchPriority: CommonFoodSeedLoader.staplePriorities[food.name],
                    nameSegmentCount: food.name.split(separator: ",").count,
                    nameLength: food.name.count
                )
            }
            let mealResults = try mealCandidates.compactMap { meal -> RankedLocalAddFoodSearchResult? in
                try Task.checkCancellation()
                guard let rank = MealLocalSearch.rank(for: meal, matching: mealQuery) else { return nil }
                return RankedLocalAddFoodSearchResult(
                    result: .meal(LocalMealSearchResult(meal: meal, summary: summariesByMealID[meal.id]!)),
                    rank: rank,
                    name: meal.name,
                    searchPriority: nil,
                    nameSegmentCount: meal.name.split(separator: ",").count,
                    nameLength: meal.name.count
                )
            }

            return Array((foodResults + mealResults).sortedForSearchResults().prefix(60).map(\.result))
        } catch {
            return []
        }
    }
}

nonisolated private struct RankedLocalAddFoodSearchResult {
    let result: LocalAddFoodSearchResult
    let rank: Int
    let name: String
    let searchPriority: Int?
    let nameSegmentCount: Int
    let nameLength: Int
}

nonisolated private struct RecentLocalAddFoodSearchResult {
    let result: LocalAddFoodSearchResult
    let updatedAt: Date
    let name: String
}

nonisolated private extension Array where Element == RankedLocalAddFoodSearchResult {
    func sortedForSearchResults() -> [RankedLocalAddFoodSearchResult] {
        sorted { lhs, rhs in
            if lhs.rank != rhs.rank { return lhs.rank < rhs.rank }
            if lhs.searchPriority != rhs.searchPriority {
                switch (lhs.searchPriority, rhs.searchPriority) {
                case let (left?, right?): return left < right
                case (.some, .none): return true
                case (.none, .some): return false
                case (.none, .none): break
                }
            }
            if lhs.nameSegmentCount != rhs.nameSegmentCount {
                return lhs.nameSegmentCount < rhs.nameSegmentCount
            }
            if lhs.nameLength != rhs.nameLength { return lhs.nameLength < rhs.nameLength }
            let nameOrder = lhs.name.compare(
                rhs.name,
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: Locale(identifier: "en_US_POSIX")
            )
            if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
            return lhs.result.id.uuidString < rhs.result.id.uuidString
        }
    }
}

nonisolated private extension Array where Element == RecentLocalAddFoodSearchResult {
    func sortedForRecentResults() -> [RecentLocalAddFoodSearchResult] {
        sorted { lhs, rhs in
            if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt > rhs.updatedAt }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
}

#if DEBUG
func localFoodCandidates(in context: ModelContext, matching query: String) throws -> [FoodItem] {
    try FoodItemLocalSearch.fetchedCandidates(in: context, matching: query)
}
#endif

nonisolated private func recentLocalFoods(in context: ModelContext) throws -> [FoodItem] {
    var descriptor = FetchDescriptor<FoodItem>(
        sortBy: [
            SortDescriptor(\.updatedAt, order: .reverse),
            SortDescriptor(\.name)
        ]
    )
    descriptor.fetchLimit = 60
    return try context.fetch(descriptor)
}

nonisolated private func recentLocalMeals(in context: ModelContext) throws -> [Meal] {
    var descriptor = FetchDescriptor<Meal>(
        sortBy: [
            SortDescriptor(\.updatedAt, order: .reverse),
            SortDescriptor(\.name)
        ]
    )
    descriptor.fetchLimit = 60
    return try context.fetch(descriptor)
}

nonisolated private func localMealCandidates(
    in context: ModelContext,
    normalizedQuery: String,
    fieldPrefixQuery: String,
    searchTerm: String
) throws -> [Meal] {
    var candidates: [Meal] = []
    var seen = Set<UUID>()

    func append(_ meals: [Meal]) {
        for meal in meals where seen.insert(meal.id).inserted {
            candidates.append(meal)
        }
    }

    var prefixDescriptor = FetchDescriptor<Meal>(
        predicate: #Predicate { meal in
            meal.searchableText.starts(with: normalizedQuery)
                || meal.searchableText.localizedStandardContains(fieldPrefixQuery)
        },
        sortBy: [SortDescriptor(\.name)]
    )
    prefixDescriptor.fetchLimit = 60
    append(try context.fetch(prefixDescriptor))
    try Task.checkCancellation()

    var fallbackDescriptor = FetchDescriptor<Meal>(
        predicate: #Predicate { meal in
            meal.searchableText.localizedStandardContains(searchTerm)
        },
        sortBy: [SortDescriptor(\.name)]
    )
    fallbackDescriptor.fetchLimit = 250
    append(try context.fetch(fallbackDescriptor))

    return candidates
}

extension View {
    /// A compact secondary line (empty, loading, hint) with the same inset as the food rows.
    func searchMessageRow() -> some View {
        font(.subheadline)
            .foregroundStyle(.secondary)
            .listRowInsets(searchRowInsets)
    }

}

/// A standard full-width secondary button row (system bordered style) with the same inset as the food rows.
struct SearchActionButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label().frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .listRowInsets(searchRowInsets)
        .listRowSeparator(.hidden)
    }
}

let searchRowInsets = EdgeInsets(
    top: SearchFoodSpacing.rowVertical,
    leading: SearchFoodSpacing.contentMargin,
    bottom: SearchFoodSpacing.rowVertical,
    trailing: SearchFoodSpacing.contentMargin
)
