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
        Text(FoodDisplayName.titleCased(title))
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

/// The one row for every Add Food list (recent, On Device, meals, Search Results), so every row has the same height at a
/// given text size: a 44 pt thumbnail, a name that always reserves two lines, a brand line that is always reserved, and a
/// trailing column sized from its widest likely values (kcal over one macro line). At accessibility sizes the numbers move
/// under the name instead of beside it; the rows stay equal to each other.
struct SearchFoodRow<Thumbnail: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let name: String
    let subtitle: String?
    /// Nil when a remote result has no nutrition yet.
    let nutrition: SearchRowNutrition?
    /// "Meal, " for meals; spoken before the full name.
    var spokenPrefix = ""
    @ViewBuilder let thumbnail: () -> Thumbnail

    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        HStack(alignment: isStacked ? .top : .center, spacing: SearchFoodSpacing.rowSpacing) {
            thumbnail()
            if isStacked {
                VStack(alignment: .leading, spacing: 4) {
                    titleBlock
                    nutritionBlock(alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                titleBlock
                    .frame(maxWidth: .infinity, alignment: .leading)
                ZStack(alignment: .trailing) {
                    nutritionSizer
                    nutritionBlock(alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: FoodThumbnailView.side, alignment: .leading)
        .padding(.vertical, SearchFoodSpacing.rowVertical)
        .contentShape(Rectangle())
        .accessibilityLabel(spokenLabel)
    }

    /// The reserved two-line name height is the row's minimum, so a one-line name sits centered like the kcal column.
    private var titleBlock: some View {
        ZStack(alignment: .leading) {
            VStack(alignment: .leading, spacing: 2) {
                Text("0").font(.headline).lineLimit(2, reservesSpace: true)
                Text(" ").font(.subheadline)
            }
            .hidden()
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(FoodDisplayName.searchRow(name))
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.leading)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }

    /// Invisible widest-likely values. They fix the column's width at the current text size, so calories and macros line up
    /// from row to row whatever a row's own numbers are.
    private var nutritionSizer: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text("1,234 kcal").font(.headline.weight(.semibold))
            Text(macroLine(protein: 99, carbs: 99, fat: 99)).font(.footnote)
        }
        .monospacedDigit()
        .lineLimit(1)
        .fixedSize()
        .hidden()
        .accessibilityHidden(true)
    }

    private func nutritionBlock(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            if let nutrition {
                fixedLine(font: .headline.weight(.semibold), alignment: alignment == .leading ? .leading : .trailing) {
                    Text("\(nutrition.calories.groupedWholeNumberForDisplay) kcal")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                macros(nutrition, alignment: alignment == .leading ? .leading : .trailing)
            } else {
                Text("Nutrition missing")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }

    /// One line always: footnote size, compressed only when the numbers need it. Scaling keeps the line height, so rows stay equal.
    private func macros(_ nutrition: SearchRowNutrition, alignment: Alignment) -> some View {
        fixedLine(font: .footnote, alignment: alignment) {
            Text(macroLine(protein: nutrition.protein, carbs: nutrition.carbs, fat: nutrition.fat))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    /// A scaled-down line shrinks its own height too, so a hidden unscaled line holds the row's height steady.
    private func fixedLine<Content: View>(font: Font, alignment: Alignment, @ViewBuilder _ content: () -> Content) -> some View {
        ZStack(alignment: alignment) {
            Text("0").font(font).hidden().accessibilityHidden(true)
            content()
        }
    }

    private func macroLine(protein: Double, carbs: Double, fat: Double) -> String {
        MacroSummaryText.line(protein: protein, carbs: carbs, fat: fat, separator: " · ", unit: "", wholeNumbers: true)
    }

    private var spokenLabel: String {
        let brand = subtitle.map { ", \($0)" } ?? ""
        let displayName = FoodDisplayName.searchRow(name)
        guard let nutrition else { return "\(spokenPrefix)\(displayName)\(brand), nutrition missing" }
        return
            "\(spokenPrefix)\(displayName)\(brand), \(nutrition.calories.wholeNumberForDisplay) calories, "
            + "\(nutrition.protein.wholeNumberForDisplay) grams protein, \(nutrition.carbs.wholeNumberForDisplay) grams carbs, "
            + "\(nutrition.fat.wholeNumberForDisplay) grams fat"
    }
}

extension SearchFoodRow where Thumbnail == FoodThumbnailView {
    init(food: LocalFoodSearchResult) {
        self.init(
            name: food.name, subtitle: FoodBrandDisplay.format(food.brand),
            nutrition: SearchRowNutrition(calories: food.calories, protein: food.protein, carbs: food.carbs, fat: food.fat)
        ) {
            FoodThumbnailView(imageKey: food.imageKey, name: food.name, persist: food.savedFoodID != nil)
        }
    }

    init(meal: LocalMealSearchResult) {
        self.init(
            name: meal.name,
            subtitle: meal.componentPreview.isEmpty ? "Meal" : "Meal • \(meal.componentPreview)",
            nutrition: SearchRowNutrition(calories: meal.calories, protein: meal.protein, carbs: meal.carbs, fat: meal.fat),
            spokenPrefix: "Meal, "
        ) {
            FoodThumbnailView(imageKey: nil, name: meal.name, isMeal: true)
        }
    }

    init(remote result: RemoteSearchResult) {
        self.init(
            name: result.name, subtitle: FoodBrandDisplay.format(result.brand),
            nutrition: result.nutritionPreview.map {
                SearchRowNutrition(calories: $0.calories, protein: $0.protein, carbs: $0.carbs, fat: $0.fat)
            }
        ) {
            FoodThumbnailView(imageKey: result.imageKey, name: result.name)
        }
    }
}
