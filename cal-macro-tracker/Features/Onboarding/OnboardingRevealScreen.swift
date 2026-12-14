import SwiftData
import SwiftUI

/// A number that counts up while its value animates.
private struct CountingNumberText: View, Animatable {
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(Int(value.rounded()).formatted())
            .monospacedDigit()
    }
}

/// The calculated target: rings fill while the calories count up, then the user accepts it or adjusts it.
struct OnboardingRevealScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var goals: [DailyGoals]
    @Binding var profile: BodyProfileDraft
    let onComplete: () -> Void

    @State private var macroPreset: GoalMacroPreset = .balanced
    @State private var ringProgress: CGFloat = 0
    @State private var shownCalories = 0.0
    @State private var hasStarted = false
    @State private var didLand = false
    @State private var arrived = false
    @State private var errorMessage: String?
    @ScaledMetric(relativeTo: .largeTitle) private var calorieFontSize: CGFloat = 64

    private var calculatedGoals: DailyGoalsDraft? {
        profile.calculatedGoals(preset: macroPreset)
    }

    /// When the macros and controls arrive: after the rings and the count are mostly done.
    private static let supportDelay = 0.35

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: OnboardingLayout.headerSpacing) {
                    if let target = profile.calculatedTarget, let draft = calculatedGoals {
                        targetContent(target: target, draft: draft)
                    } else {
                        ContentUnavailableView("Check your details", systemImage: "exclamationmark.circle")
                    }
                }
                .padding(.horizontal, OnboardingLayout.pageInset)
                .padding(.vertical, OnboardingLayout.verticalPadding)
            }
            .scrollBounceBehavior(.basedOnSize)

            BottomPinnedActionBar(
                title: "Looks good", systemImage: nil, isDisabled: calculatedGoals == nil,
                edgeFadeColor: OnboardingHeroPalette.base, action: save
            )
            .onboardingArrival(arrived, delay: Self.supportDelay + 0.1)
            .accessibilityIdentifier("onboarding.reveal.continue")
        }
        .onboardingHeroStyle()
        .navigationTitle("")
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let draft = calculatedGoals {
                    NavigationLink {
                        GoalSetupScreen(
                            initialDraft: draft,
                            bodyProfile: profile.makeProfile(preset: macroPreset),
                            onComplete: onComplete
                        )
                    } label: {
                        Text("Adjust")
                    }
                    .accessibilityIdentifier("onboarding.reveal.adjust")
                }
            }
        }
        .errorBanner(message: $errorMessage)
        .sensoryFeedback(.success, trigger: didLand)
        .onAppear(perform: startReveal)
        .onChange(of: calculatedGoals?.calorieGoal) { _, newValue in
            guard hasStarted, let newValue else { return }
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) { shownCalories = newValue }
        }
    }

    @ViewBuilder
    private func targetContent(target: GoalCalorieTarget, draft: DailyGoalsDraft) -> some View {
        let snapshot = MacroGoalsSnapshot(
            calorieGoal: draft.calorieGoal,
            proteinGoalGrams: draft.proteinGoalGrams,
            fatGoalGrams: draft.fatGoalGrams,
            carbGoalGrams: draft.carbGoalGrams
        )
        OnboardingHeroRings(
            totals: NutritionSnapshot(
                calories: snapshot.calorieGoal,
                protein: snapshot.proteinGoalGrams,
                fat: snapshot.fatGoalGrams,
                carbs: snapshot.carbGoalGrams
            ),
            goals: snapshot,
            diameter: OnboardingHeroMetrics.ringDiameter(regular: 220, for: dynamicTypeSize),
            progress: ringProgress
        )

        VStack(spacing: 2) {
            Text("Your daily target").font(.subheadline).foregroundStyle(OnboardingHeroPalette.secondaryText)
            CountingNumberText(value: shownCalories)
                .font(.system(size: calorieFontSize, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("kcal").font(.headline).foregroundStyle(OnboardingHeroPalette.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your daily target, \(Int(draft.calorieGoal.rounded())) kilocalories")
        .accessibilityIdentifier("onboarding.reveal.calories")

        macroRow(snapshot)
            .onboardingArrival(arrived, delay: Self.supportDelay)

        VStack(spacing: 16) {
            Menu {
                Picker("Macro balance", selection: $macroPreset) {
                    ForEach([GoalMacroPreset.balanced, .highProtein, .higherFat], id: \.self) { preset in
                        Text(preset.title).tag(preset)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(macroPreset.title)
                    Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.accentColor)
            .accessibilityLabel("Macro balance, \(macroPreset.title)")
            .accessibilityIdentifier("onboarding.reveal.preset")

            if target.isBelowSafeMinimum {
                Label(
                    "This estimate was raised to a safe minimum of \(Int(target.calories)) kcal.",
                    systemImage: "info.circle"
                )
            }

            Text("An estimate, not medical advice.")
        }
        .font(.footnote)
        .foregroundStyle(OnboardingHeroPalette.secondaryText)
        .multilineTextAlignment(.center)
        .onboardingArrival(arrived, delay: Self.supportDelay + 0.1)
    }

    private func macroRow(_ snapshot: MacroGoalsSnapshot) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: OnboardingLayout.cardSpacing))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            ForEach(MacroMetric.allCases) { metric in
                VStack(spacing: 4) {
                    Text("\(metric.goal(from: snapshot).roundedForDisplay) g")
                        .font(.title2.weight(.bold))
                        .fontDesign(.rounded)
                        .monospacedDigit()
                    HStack(spacing: 6) {
                        Circle().fill(metric.accentColor).frame(width: 8, height: 8)
                        Text(metric.title).font(.subheadline).foregroundStyle(OnboardingHeroPalette.secondaryText)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func startReveal() {
        guard !hasStarted, let calories = calculatedGoals?.calorieGoal else { return }
        hasStarted = true
        arrived = true
        if reduceMotion {
            ringProgress = 1
            shownCalories = calories
            didLand = true
            return
        }
        withAnimation(.timingCurve(0.23, 1, 0.32, 1, duration: 0.7).delay(0.1), completionCriteria: .logicallyComplete) {
            ringProgress = 1
            shownCalories = calories
        } completion: {
            didLand = true
        }
    }

    private func save() {
        guard let draft = calculatedGoals, let activeGoals = DailyGoals.activeRecord(from: goals) else {
            errorMessage = "Unable to save your targets. Please try again."
            return
        }
        do {
            try GoalSetupPersistence.save(
                bodyProfile: profile.makeProfile(preset: macroPreset),
                goals: draft,
                to: activeGoals,
                in: modelContext,
                operation: "Save calculated goals")
            errorMessage = nil
            onComplete()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
