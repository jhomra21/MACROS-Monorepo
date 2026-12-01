import SwiftUI

/// One suggested food as a grouped-list section: what the photo showed, the MACROS food it maps to, an editable amount and the resulting nutrition.
struct MealPhotoItemSection: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Binding var item: MealPhotoItem
    var amountFocus: FocusState<UUID?>.Binding
    let onChangeFood: () -> Void
    let onRemove: () -> Void

    private var title: String { item.suggestion?.name ?? item.food?.name ?? "Food" }
    private var unit: String { item.quantityMode == .grams ? "g" : "servings" }
    private var amountLabel: String { item.quantityMode == .grams ? "Grams" : "Servings" }

    var body: some View {
        Section {
            Group {
                titleRow
                foodRow
                amountRow
                nutritionRow
            }
            .swipeActions {
                Button("Remove", role: .destructive, action: onRemove)
            }
        }
    }

    private var titleRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Remove", onRemove)
    }

    private var foodRow: some View {
        Button(action: onChangeFood) {
            HStack(spacing: 8) {
                let layout =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    Text("Food")
                    if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
                    if let food = item.food {
                        Text(food.name)
                            .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
                    } else {
                        Label("Choose a food", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
                if dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(.primary)
        .accessibilityLabel(item.food.map { "\(title) matched to \($0.name)" } ?? "\(title) has no match")
        .accessibilityHint("Change the matched food")
    }

    private var amountRow: some View {
        ViewThatFits(in: .horizontal) {
            amountRow(layout: HStackLayout(spacing: 12))
            amountRow(layout: VStackLayout(alignment: .leading, spacing: 4))
        }
        .id(Self.amountRowID(item.id))
    }

    static func amountRowID(_ id: UUID) -> String { "meal-photo-amount-\(id.uuidString)" }

    private func amountRow(layout: some Layout) -> some View {
        layout {
            Text("Amount")
            if layout is HStackLayout { Spacer(minLength: 8) }
            HStack(spacing: 6) {
                TextField(amountLabel, value: $item.amount, format: .number.precision(.fractionLength(0...1)))
                    .keyboardType(.decimalPad)
                    .focused(amountFocus, equals: item.id)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(minWidth: 72)
                    .accessibilityLabel("\(title) \(amountLabel.lowercased())")
                Text(servingUnit)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private var nutritionRow: some View {
        if item.isReadyToLog {
            MealPhotoNutritionRow(nutrients: item.nutrients)
        } else {
            Text("Enter an amount to log this food.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var servingUnit: String {
        guard unit == "servings", let serving = item.food?.servingDescription else { return unit }
        return "servings of \(serving)"
    }

    private var note: String? {
        guard let suggestion = item.suggestion else { return nil }
        if suggestion.grams == nil, let volume = suggestion.volumeMl {
            return "About \(volume.roundedForDisplay) ml. Enter how much you had."
        }
        if item.food != nil, item.quantityMode == .servings {
            return "No gram weight for this food. Choose servings."
        }
        return suggestion.preparation
    }
}

/// Calories with protein, carbs and fat in the macro ring colors, as the app's other nutrition rows show them.
struct MealPhotoNutritionRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let nutrients: LoggedFoodNutrients

    private var calories: String { nutrients.calories.formatted(.number.precision(.fractionLength(0))) }

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
        StreakPaletteReader { palette in
            layout {
                Text("\(calories) kcal")
                    .font(.headline.weight(.semibold))
                if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
                macroLine(palette)
                    .font(.footnote.weight(.medium))
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(calories) kilocalories, protein \(nutrients.protein.roundedForDisplay) grams, carbs \(nutrients.carbs.roundedForDisplay) grams, fat \(nutrients.fat.roundedForDisplay) grams"
        )
    }

    private func macroLine(_ palette: MacroRingPalette) -> Text {
        Text("P \(nutrients.protein.roundedForDisplay)").foregroundStyle(palette.protein)
            + Text(" • ").foregroundStyle(.secondary)
            + Text("C \(nutrients.carbs.roundedForDisplay)").foregroundStyle(palette.carbs)
            + Text(" • ").foregroundStyle(.secondary)
            + Text("F \(nutrients.fat.roundedForDisplay)").foregroundStyle(palette.fat)
    }
}
