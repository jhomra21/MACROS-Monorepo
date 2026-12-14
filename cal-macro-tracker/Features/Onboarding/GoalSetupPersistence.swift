import SwiftData

extension BodyProfileDraft {
    var calculatedTarget: GoalCalorieTarget? {
        guard let heightCm, let weightKg else { return nil }
        guard
            let bmr = try? GoalCalculator.bmr(
                sex: sex,
                ageYears: age ?? 30,
                heightCm: heightCm,
                weightKg: weightKg
            ),
            let tdee = try? GoalCalculator.tdee(bmr: bmr, activity: activity)
        else { return nil }
        return try? GoalCalculator.targetCalories(tdee: tdee, offset: offset, sex: sex)
    }

    func calculatedGoals(preset: GoalMacroPreset) -> DailyGoalsDraft? {
        guard let calories = calculatedTarget?.calories else { return nil }
        return try? GoalCalculator.macroGrams(calories: calories, preset: preset)
    }
}

/// The one write that finishes goal setup, shared by the calculated, adjusted and manual paths.
enum GoalSetupPersistence {
    @MainActor
    static func save(
        bodyProfile: BodyProfile,
        goals draft: DailyGoalsDraft,
        to activeGoals: DailyGoals,
        in modelContext: ModelContext,
        operation: String
    ) throws {
        try BodyProfileRepository(modelContext: modelContext).save(bodyProfile, operation: "Save body profile")
        try DailyGoalsRepository(modelContext: modelContext).saveGoals(from: draft, to: activeGoals, operation: operation)
    }
}
