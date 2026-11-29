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
        .leading { FoodThumbnailView(imageKey: entry.imageKey, name: entry.foodName, isMeal: entry.isMealLog, persist: true) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var subtitle: String {
        let prefix = entry.isMealLog ? "Meal • " : ""
        return "\(prefix)\(entry.quantitySummary) • \(entry.dateLogged.timeTitle)"
    }

    private var accessibilityLabel: String {
        let kind = entry.isMealLog ? "Meal" : "Food"
        let nutrition =
            "\(Int(entry.caloriesConsumed.rounded())) calories, "
            + "\(Int(entry.proteinConsumed.rounded())) grams protein, "
            + "\(Int(entry.carbsConsumed.rounded())) grams carbs, "
            + "\(Int(entry.fatConsumed.rounded())) grams fat"
        return "\(kind), \(entry.foodName), \(entry.quantitySummary), \(entry.dateLogged.timeTitle), \(nutrition)"
    }
}
