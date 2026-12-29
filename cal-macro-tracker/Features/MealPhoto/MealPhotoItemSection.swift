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
        .listRowBackground(PlatformColors.cameraCardRowBackground)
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
        .id(Self.titleRowID(item.id))
    }

    static func titleRowID(_ id: UUID) -> String { "meal-photo-title-\(id.uuidString)" }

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
        Group {
            if item.gramsPerTeaspoon == nil {
                ViewThatFits(in: .horizontal) {
                    servingAmountRow(layout: HStackLayout(spacing: 12))
                    servingAmountRow(layout: VStackLayout(alignment: .leading, spacing: 4))
                }
            } else {
                teaspoonRow
            }
        }
        .id(Self.amountRowID(item.id))
    }

    static func amountRowID(_ id: UUID) -> String { "meal-photo-amount-\(id.uuidString)" }

    private func servingAmountRow(layout: some Layout) -> some View {
        layout {
            Text("Amount")
            if layout is HStackLayout { Spacer(minLength: 8) }
            amountField(amountLabel, value: $item.amount, fractionDigits: 1, unit: servingUnit)
        }
    }

    // Not ViewThatFits: a text field's ideal width is wide enough to stack this row even at the default text size.
    private var teaspoonRow: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text("Amount")
            amountField("Teaspoons", value: $item.teaspoons, fractionDigits: 2, unit: "tsp")
                .frame(minHeight: 44)
                .contentShape(.rect)
                .onTapGesture { amountFocus.wrappedValue = item.id }
            teaspoonStepper
        }
    }

    private func amountField(_ name: String, value: Binding<Double?>, fractionDigits: Int, unit: String) -> some View {
        HStack(spacing: 6) {
            TextField(name, value: value, format: .number.precision(.fractionLength(0...fractionDigits)))
                .keyboardType(.decimalPad)
                .focused(amountFocus, equals: item.id)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(minWidth: 72)
                .accessibilityLabel("\(title) \(name.lowercased())")
            Text(unit)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    /// Half teaspoons down to 0.5; a smaller amount can still be typed, and swiping removes the row.
    private var teaspoonStepper: some View {
        let teaspoons = item.teaspoons ?? 0
        let decrement: (() -> Void)? = teaspoons > 0.5 ? { item.teaspoons = max(0.5, teaspoons - 0.5) } : nil
        return Stepper("\(title) amount", onIncrement: { item.teaspoons = teaspoons + 0.5 }, onDecrement: decrement)
            .labelsHidden()
            .accessibilityValue(
                Measurement(value: teaspoons, unit: UnitVolume.teaspoons)
                    .formatted(
                        .measurement(width: .wide, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...2)))))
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
        guard unit == "servings", let serving = item.food?.servingDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            !serving.isEmpty, serving != FoodDraft.defaultServingDescription
        else { return unit }
        // The description already names the unit ("1 serving (172 g)", "Grande 16 fl oz"), so a prefix would repeat it.
        return serving
    }

    private var note: String? {
        if let note = item.fatEstimateNote { return note }
        guard let suggestion = item.suggestion else { return nil }
        if suggestion.grams == nil, let volume = suggestion.volumeMl {
            return "About \(volume.roundedForDisplay) ml. Enter how much you had."
        }
        if let chain = suggestion.chain, item.food?.externalProductID == chain.externalProductID {
            return "Official \(chain.brand ?? "menu") nutrition. Change food for the parts."
        }
        if item.food?.canLogByGrams == false {
            return "No gram weight for this food. Choose servings."
        }
        return suggestion.preparation
    }
}

/// Calories with the app's standard secondary macro line, so it reads on any card background.
struct MealPhotoNutritionRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let nutrients: LoggedFoodNutrients

    private var calories: String { nutrients.calories.formatted(.number.precision(.fractionLength(0))) }

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text("\(calories) kcal")
                .font(.headline.weight(.semibold))
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Text(MacroSummaryText.line(protein: nutrients.protein, carbs: nutrients.carbs, fat: nutrients.fat, separator: " • ", unit: ""))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(calories) kilocalories, protein \(nutrients.protein.roundedForDisplay) grams, carbs \(nutrients.carbs.roundedForDisplay) grams, fat \(nutrients.fat.roundedForDisplay) grams"
        )
    }
}
