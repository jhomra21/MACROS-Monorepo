import SwiftUI

struct LogEntryRow: View {
    let entry: LogEntry

    var body: some View {
        FoodNutritionRow(
            name: entry.foodName,
            subtitle: subtitle,
            calories: entry.caloriesConsumed,
            protein: entry.proteinConsumed,
            carbs: entry.carbsConsumed,
            fat: entry.fatConsumed
        )
        .wholeNumbers()
        .leading { FoodThumbnailView(imageKey: entry.imageKey, name: entry.foodName, isMeal: entry.isMealLog, persist: true) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var subtitle: String {
        let prefix = entry.isMealLog ? "Meal • " : ""
        let brand = FoodBrandDisplay.format(entry.brand).map { "\($0) • " } ?? ""
        return "\(prefix)\(brand)\(entry.quantitySummary) • \(entry.dateLogged.timeTitle)"
    }

    private var accessibilityLabel: String {
        let kind = entry.isMealLog ? "Meal" : "Food"
        let brand = FoodBrandDisplay.format(entry.brand).map { ", \($0)" } ?? ""
        let nutrition =
            "\(Int(entry.caloriesConsumed.rounded())) calories, "
            + "\(Int(entry.proteinConsumed.rounded())) grams protein, "
            + "\(Int(entry.carbsConsumed.rounded())) grams carbs, "
            + "\(Int(entry.fatConsumed.rounded())) grams fat"
        return "\(kind), \(entry.foodName)\(brand), \(entry.quantitySummary), \(entry.dateLogged.timeTitle), \(nutrition)"
    }
}
