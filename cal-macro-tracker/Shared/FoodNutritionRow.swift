import SwiftUI

struct FoodNutritionRow<Title: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: Title
    let subtitle: String?
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    var verticalPadding: CGFloat = 16
    /// Read-only logged totals show whole numbers. Editors and search results keep their decimals.
    var showsWholeNumbers = false
    private var leadingView: AnyView?

    init(
        subtitle: String?,
        calories: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        verticalPadding: CGFloat = 16,
        @ViewBuilder title: () -> Title
    ) {
        self.title = title()
        self.subtitle = subtitle
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.verticalPadding = verticalPadding
    }

    /// Adds a view before the name, such as a thumbnail. It moves above the name when the row stacks, so long words get the full width.
    func leading<Leading: View>(@ViewBuilder _ content: () -> Leading) -> Self {
        var row = self
        row.leadingView = AnyView(content())
        return row
    }

    /// Shows whole numbers for a logged total that is read-only.
    func wholeNumbers() -> Self {
        var row = self
        row.showsWholeNumbers = true
        return row
    }

    private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        let layout =
            isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            leadingView
            rowContent
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, verticalPadding)
        .contentShape(Rectangle())
    }

    private var rowContent: some View {
        Group {
            if isStacked {
                VStack(alignment: .leading, spacing: 8) {
                    leftContent
                    nutritionContent(alignment: .leading)
                }
            } else {
                HStack(spacing: 14) {
                    leftContent
                    Spacer()
                    nutritionContent(alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func nutritionContent(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 6) {
            Text("\(showsWholeNumbers ? calories.groupedWholeNumberForDisplay : calories.roundedForDisplay) kcal")
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
                .monospacedDigit()
            Text(
                MacroSummaryText.line(protein: protein, carbs: carbs, fat: fat, separator: " • ", unit: "", wholeNumbers: showsWholeNumbers)
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }

    @ViewBuilder
    private var leftContent: some View {
        if let subtitle {
            VStack(alignment: .leading, spacing: 6) {
                titleText
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        } else {
            titleText
        }
    }

    private var titleText: some View {
        title
            .font(.headline)
            .foregroundStyle(.primary)
    }
}

extension FoodNutritionRow where Title == Text {
    init(
        name: String,
        subtitle: String?,
        calories: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        verticalPadding: CGFloat = 16
    ) {
        self.init(
            subtitle: subtitle,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            verticalPadding: verticalPadding
        ) {
            Text(name)
        }
    }
}
