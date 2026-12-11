import SwiftData
import SwiftUI

/// A food and amount ready for the Log Food screen. The amount is one the user confirmed before, or the food's own default.
struct PrefilledFoodLog: Hashable, Identifiable {
    let draft: FoodDraft
    let quantityMode: QuantityMode
    let quantityAmount: Double?

    var id: UUID { draft.id }
}

/// Two or three one-tap foods under the empty Today list: the user's recent foods, or common staples on a fresh install.
struct TodayEmptySuggestions: View {
    let day: CalendarDay
    let onOpen: (PrefilledFoodLog, CalendarDay) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(AppStorageKeys.isFoodSuggestionsEnabled) private var isFoodSuggestionsEnabled = true
    @Query private var recentEntries: [LogEntry]
    @State private var staples: [PrefilledFoodLog] = []

    private static let limit = 3
    private static let stapleNameLimit = 18

    init(day: CalendarDay, onOpen: @escaping (PrefilledFoodLog, CalendarDay) -> Void) {
        self.day = day
        self.onOpen = onOpen
        let end = Date.now
        let start = Calendar.current.date(byAdding: .day, value: -14, to: end) ?? end
        _recentEntries = Query(LogEntryQuery.descriptor(start: start, end: end))
    }

    private var recentSuggestions: [PrefilledFoodLog] {
        FoodSuggestionEngine.suggestions(from: recentEntries, limit: Self.limit).map { suggestion in
            let entry = suggestion.sourceEntry
            let amounts = FoodQuantityState.initialAmounts(for: entry)
            return PrefilledFoodLog(
                draft: FoodDraft(logEntry: entry, saveAsCustomFood: false),
                quantityMode: entry.quantityModeKind,
                quantityAmount: entry.quantityModeKind == .servings ? amounts.servings : amounts.grams
            )
        }
    }

    var body: some View {
        let pills = recentSuggestions.isEmpty ? staples : recentSuggestions
        if isFoodSuggestionsEnabled, !pills.isEmpty {
            VStack(spacing: 8) {
                Text("Or start with one of these")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                let layout =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    ForEach(pills) { pill in
                        Button {
                            onOpen(pill, day)
                        } label: {
                            SuggestionPillLabel(title: pill.draft.name)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Log \(pill.draft.name)")
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("today-empty-suggestions")
        } else {
            Color.clear.frame(height: 0)
                .task(id: isFoodSuggestionsEnabled) { loadStaples() }
        }
    }

    /// On a fresh install there is no history, so the first staples that fit on a pill come from the bundled common foods.
    private func loadStaples() {
        let priorities = CommonFoodSeedLoader.staplePriorities
        let names = priorities.keys.filter { !$0.contains(",") && $0.count <= Self.stapleNameLimit }
        guard isFoodSuggestionsEnabled, !names.isEmpty else { return }
        let foods = (try? modelContext.fetch(FetchDescriptor<FoodItem>(predicate: #Predicate { names.contains($0.name) }))) ?? []
        staples =
            foods
            .sorted { (priorities[$0.name] ?? .max) < (priorities[$1.name] ?? .max) }
            .prefix(Self.limit)
            .map { PrefilledFoodLog(draft: FoodDraft(foodItem: $0, saveAsCustomFood: false), quantityMode: .servings, quantityAmount: nil) }
    }
}
