import SwiftData
import SwiftUI

/// What the manual path has typed so far, shared by its two pages.
struct OnboardingManualGoals {
    var numericText = DailyGoalsNumericText()
    var hasLoadedActiveGoals = false
    /// The calorie text the macro fields were last filled for, so they refill only when calories change.
    var seededMacrosForCalories: String?
}

struct OnboardingManualCaloriesScreen: View {
    @Query private var goals: [DailyGoals]
    @Binding var manual: OnboardingManualGoals
    let progress: OnboardingProgress
    let onContinue: () -> Void

    @FocusState private var focusedField: DailyGoalsField?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var fontSize: CGFloat = 56
    @ScaledMetric(relativeTo: .largeTitle) private var fieldWidth: CGFloat = 190

    private var isValid: Bool {
        guard case let .valid(value) = NumericText.state(for: manual.numericText.calories) else { return false }
        return value >= 1 && value <= 20_000
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
    }

    var body: some View {
        OnboardingQuestionPage(
            title: "Daily calories", progress: progress, isContinueDisabled: !isValid,
            onContinue: {
                dismissKeyboard($focusedField)
                onContinue()
            }
        ) {
            layout {
                AppNumericTextField(
                    "Calories", text: $manual.numericText.calories, focusedField: $focusedField, field: .calories
                )
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .frame(width: fieldWidth)
                .accessibilityIdentifier("onboarding.manual.calories")
                Text("kcal").font(.title3).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .keyboardNavigationToolbar(focusedField: $focusedField, fields: [.calories])
        .onAppear(perform: loadActiveGoalsIfNeeded)
        .task { focusedField = .calories }
    }

    private func loadActiveGoalsIfNeeded() {
        guard !manual.hasLoadedActiveGoals else { return }
        manual.hasLoadedActiveGoals = true
        if let activeGoals = DailyGoals.activeRecord(from: goals) {
            manual.numericText = DailyGoalsNumericText(goals: activeGoals)
        }
    }
}

struct OnboardingManualMacrosScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [DailyGoals]
    @Binding var manual: OnboardingManualGoals
    let progress: OnboardingProgress
    let onComplete: () -> Void

    @FocusState private var focusedField: DailyGoalsField?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var errorMessage: String?

    private static let rows: [(metric: MacroMetric, field: DailyGoalsField)] = [
        (.protein, .protein), (.carbs, .carbs), (.fat, .fat)
    ]

    var body: some View {
        OnboardingQuestionPage(
            title: "Your macros", progress: progress, isContinueDisabled: manual.numericText.finalizedDraft == nil,
            onContinue: save
        ) {
            VStack(spacing: OnboardingLayout.cardSpacing) {
                ForEach(Array(Self.rows.enumerated()), id: \.offset) { _, row in
                    macroRow(row.metric, field: row.field)
                }
            }
        }
        .errorBanner(message: $errorMessage)
        .keyboardNavigationToolbar(focusedField: $focusedField, fields: Self.rows.map { $0.field })
        .onAppear(perform: seedMacrosIfNeeded)
    }

    private func macroRow(_ metric: MacroMetric, field: DailyGoalsField) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            HStack(spacing: 10) {
                Circle().fill(metric.accentColor).frame(width: 10, height: 10).accessibilityHidden(true)
                Text(metric.title).font(.headline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                AppNumericTextField(
                    metric.title, text: $manual.numericText[field], focusedField: $focusedField, field: field
                )
                .frame(width: 96)
                .accessibilityIdentifier("onboarding.manual.\(metric.title.lowercased())")
                Text(field.suffix).foregroundStyle(.secondary).frame(width: 36, alignment: .leading)
            }
        }
        .padding(16)
        .appCardBackground(cornerRadius: 20)
    }

    /// Fills the macros for the calories from the last page: the user's own saved macros when they are custom and the
    /// calories are unchanged, otherwise the balanced split.
    private func seedMacrosIfNeeded() {
        let caloriesText = manual.numericText.calories
        guard manual.seededMacrosForCalories != caloriesText else { return }
        manual.seededMacrosForCalories = caloriesText
        guard case let .valid(calories) = NumericText.state(for: caloriesText) else { return }

        if let activeGoals = DailyGoals.activeRecord(from: goals), Self.isCustom(activeGoals),
            abs(activeGoals.calorieGoal - calories) < 0.5
        {
            manual.numericText = DailyGoalsNumericText(goals: activeGoals)
        } else if let draft = try? GoalCalculator.macroGrams(calories: calories, preset: .balanced) {
            manual.numericText.protein = NumericText.editingDisplay(for: draft.proteinGoalGrams)
            manual.numericText.carbs = NumericText.editingDisplay(for: draft.carbGoalGrams)
            manual.numericText.fat = NumericText.editingDisplay(for: draft.fatGoalGrams)
        }
    }

    private static func isCustom(_ goals: DailyGoals) -> Bool {
        goals.proteinGoalGrams != DailyGoalsDefaults.proteinGoalGrams
            || goals.carbGoalGrams != DailyGoalsDefaults.carbGoalGrams
            || goals.fatGoalGrams != DailyGoalsDefaults.fatGoalGrams
    }

    private func save() {
        guard let activeGoals = DailyGoals.activeRecord(from: goals), let draft = manual.numericText.finalizedDraft else {
            errorMessage = "Please fix invalid numeric values before continuing."
            return
        }
        dismissKeyboard($focusedField)
        do {
            try GoalSetupPersistence.save(
                bodyProfile: BodyProfile(), goals: draft, to: activeGoals, in: modelContext,
                operation: "Complete goal setup")
            errorMessage = nil
            onComplete()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
