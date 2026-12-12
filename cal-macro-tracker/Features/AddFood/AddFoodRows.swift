import SwiftUI

struct SuggestionPillLabel: View {
    let title: String
    /// A trailing "+" sits beside the title, so the capsule needs less padding on that side.
    var hasTrailingAction = false

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(.primary)
            .padding(.leading, SearchFoodSpacing.pillHorizontalPadding)
            .padding(.trailing, hasTrailingAction ? 4 : SearchFoodSpacing.pillHorizontalPadding)
            .padding(.vertical, SearchFoodSpacing.pillVerticalPadding)
            .frame(minHeight: 44)
            .contentShape(Capsule())
    }
}

extension View {
    /// The glass capsule behind a suggestion pill and any trailing action in it.
    func suggestionPillChrome() -> some View {
        background(SuggestionPillFallbackBackground())
            .contentShape(Capsule())
            .ifAvailableSuggestionGlassCapsule()
    }
}

private struct SuggestionPillFallbackBackground: View {
    var body: some View {
        if #unavailable(iOS 26, macOS 26) {
            PlatformColors.cardBackground
                .clipShape(Capsule())
        }
    }
}

private extension View {
    @ViewBuilder
    func ifAvailableSuggestionGlassCapsule() -> some View {
        if #available(iOS 26, macOS 26, *) {
            glassEffect(.regular.interactive(), in: .capsule)
        } else {
            self
        }
    }
}

struct LocalFoodSearchResultRow: View {
    let result: LocalFoodSearchResult

    var body: some View {
        FoodNutritionRow(
            name: result.name,
            subtitle: FoodBrandDisplay.format(result.brand),
            calories: result.calories,
            protein: result.protein,
            carbs: result.carbs,
            fat: result.fat
        )
        .leading { FoodThumbnailView(imageKey: result.imageKey, name: result.name, persist: result.savedFoodID != nil) }
    }
}

struct LocalMealSearchResultRow: View {
    let result: LocalMealSearchResult

    var body: some View {
        FoodNutritionRow(
            name: result.name,
            subtitle: mealSubtitle,
            calories: result.calories,
            protein: result.protein,
            carbs: result.carbs,
            fat: result.fat
        )
        .leading { FoodThumbnailView(imageKey: nil, name: result.name, isMeal: true) }
        .accessibilityLabel(
            "Meal, \(result.name), \(result.calories.roundedForDisplay) calories"
        )
    }

    private var mealSubtitle: String {
        result.componentPreview.isEmpty ? "Meal" : "Meal • \(result.componentPreview)"
    }
}

struct RemoteFoodRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let result: RemoteSearchResult

    var body: some View {
        if let nutrition = result.nutritionPreview {
            FoodNutritionRow(
                name: result.name,
                subtitle: FoodBrandDisplay.format(result.brand),
                calories: nutrition.calories,
                protein: nutrition.protein,
                carbs: nutrition.carbs,
                fat: nutrition.fat,
                isStacked: dynamicTypeSize.isAccessibilitySize
            )
            .leading { FoodThumbnailView(imageKey: result.imageKey, name: result.name) }
        } else {
            HStack(spacing: 12) {
                FoodThumbnailView(imageKey: result.imageKey, name: result.name)
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if let brand = FoodBrandDisplay.format(result.brand) {
                        Text(brand)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text("Nutrition missing. Tap to fill it in.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 16)
        }
    }
}
