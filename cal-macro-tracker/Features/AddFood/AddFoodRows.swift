import SwiftUI

/// The pill label inside a Today suggestion button. Add Food uses system glass buttons and `SuggestionGlassPill`.
struct SuggestionPillLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(.primary)
            .padding(.horizontal, SearchFoodSpacing.pillHorizontalPadding)
            .padding(.vertical, SearchFoodSpacing.pillVerticalPadding)
            .frame(minHeight: 44)
            .contentShape(Capsule())
    }
}

/// A suggestion pill's title, exactly as stored, on one line. The system glass button style supplies the capsule.
struct SuggestionGlassPillLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(maxWidth: SearchFoodSpacing.pillMaxWidth)
    }
}

/// Nutrition shown at the trailing edge of a search row.
struct SearchRowNutrition {
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
}

/// One layout for every Add Food row: a 44 pt thumbnail, a name (two lines at most) over a one-line brand, and a fixed-width
/// trailing column for calories and macros so the numbers line up from row to row.
struct SearchFoodRow<Thumbnail: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .footnote) private var trailingWidth: CGFloat = 112

    let name: String
    let subtitle: String?
    /// Nil when a remote result has no nutrition yet.
    let nutrition: SearchRowNutrition?
    @ViewBuilder let thumbnail: () -> Thumbnail

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            HStack(alignment: .top, spacing: SearchFoodSpacing.rowSpacing) {
                thumbnail()
                VStack(alignment: .leading, spacing: 4) {
                    titleBlock
                    nutritionBlock(alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .searchRowFrame()
        } else {
            HStack(alignment: .center, spacing: SearchFoodSpacing.rowSpacing) {
                thumbnail()
                titleBlock
                    .frame(maxWidth: .infinity, alignment: .leading)
                nutritionBlock(alignment: .trailing)
                    .frame(width: trailingWidth, alignment: .trailing)
            }
            .searchRowFrame()
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    @ViewBuilder
    private func nutritionBlock(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            if let nutrition {
                Text("\(nutrition.calories.wholeNumberForDisplay) kcal")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                    .lineLimit(1)
                Text(
                    MacroSummaryText.line(
                        protein: nutrition.protein, carbs: nutrition.carbs, fat: nutrition.fat,
                        separator: " · ", unit: "", wholeNumbers: true)
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            } else {
                Text("Nutrition missing")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }
}

extension SearchFoodRow where Thumbnail == FoodThumbnailView {
    init(name: String, subtitle: String?, nutrition: SearchRowNutrition?, imageKey: String?, isMeal: Bool = false, persist: Bool = false) {
        self.init(name: name, subtitle: subtitle, nutrition: nutrition) {
            FoodThumbnailView(imageKey: imageKey, name: name, isMeal: isMeal, persist: persist)
        }
    }
}

private extension View {
    func searchRowFrame() -> some View {
        frame(maxWidth: .infinity, minHeight: FoodThumbnailView.side, alignment: .leading)
            .padding(.vertical, SearchFoodSpacing.rowVertical)
            .contentShape(Rectangle())
    }
}

struct LocalFoodSearchResultRow: View {
    let result: LocalFoodSearchResult

    var body: some View {
        SearchFoodRow(
            name: result.name,
            subtitle: FoodBrandDisplay.format(result.brand),
            nutrition: SearchRowNutrition(
                calories: result.calories, protein: result.protein, carbs: result.carbs, fat: result.fat),
            imageKey: result.imageKey,
            persist: result.savedFoodID != nil
        )
    }
}

struct LocalMealSearchResultRow: View {
    let result: LocalMealSearchResult

    var body: some View {
        SearchFoodRow(
            name: result.name,
            subtitle: mealSubtitle,
            nutrition: SearchRowNutrition(
                calories: result.calories, protein: result.protein, carbs: result.carbs, fat: result.fat),
            imageKey: nil,
            isMeal: true
        )
        .accessibilityLabel(
            "Meal, \(result.name), \(result.calories.roundedForDisplay) calories"
        )
    }

    private var mealSubtitle: String {
        result.componentPreview.isEmpty ? "Meal" : "Meal • \(result.componentPreview)"
    }
}

struct RemoteFoodRow: View {
    let result: RemoteSearchResult

    var body: some View {
        SearchFoodRow(
            name: result.name,
            subtitle: FoodBrandDisplay.format(result.brand),
            nutrition: result.nutritionPreview.map {
                SearchRowNutrition(calories: $0.calories, protein: $0.protein, carbs: $0.carbs, fat: $0.fat)
            },
            imageKey: result.imageKey
        )
        .accessibilityHint(result.nutritionPreview == nil ? "Opens it so you can fill in the nutrition" : "")
    }
}
