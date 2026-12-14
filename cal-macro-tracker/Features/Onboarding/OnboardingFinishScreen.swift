import SwiftData
import SwiftUI

/// The last page: the rings close, confetti in the macro colors, then Start hands over to Today.
struct OnboardingFinishScreen: View {
    let onComplete: () -> Void

    @Query private var goals: [DailyGoals]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var ringDiameter: CGFloat = 200
    @State private var ringProgress: CGFloat = 0
    @State private var didLand = false

    private var snapshot: MacroGoalsSnapshot {
        MacroGoalsSnapshot(goals: DailyGoals.activeRecord(from: goals))
    }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: OnboardingLayout.headerSpacing) {
                        OnboardingHeroRings(
                            totals: NutritionSnapshot(
                                calories: snapshot.calorieGoal,
                                protein: snapshot.proteinGoalGrams,
                                fat: snapshot.fatGoalGrams,
                                carbs: snapshot.carbGoalGrams
                            ),
                            goals: snapshot,
                            diameter: min(ringDiameter, 240),
                            progress: ringProgress
                        )
                        VStack(spacing: 8) {
                            Text("You're all set")
                                .font(.largeTitle.bold())
                                .accessibilityAddTraits(.isHeader)
                            Text("Log your first food.").font(.title3).foregroundStyle(.secondary)
                        }
                        .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, OnboardingLayout.horizontalInset)
                    .padding(.vertical, OnboardingLayout.verticalPadding)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            BottomPinnedActionBar(
                title: "Start", systemImage: nil, isDisabled: false,
                edgeFadeColor: OnboardingHeroPalette.base, action: onComplete
            )
            .accessibilityIdentifier("onboarding.finish.start")
        }
        .onboardingHeroStyle()
        .overlay { OnboardingConfetti().ignoresSafeArea() }
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: didLand)
        .onAppear {
            guard !didLand else { return }
            if reduceMotion {
                ringProgress = 1
                didLand = true
            } else {
                withAnimation(.smooth(duration: 1.2).delay(0.2), completionCriteria: .logicallyComplete) {
                    ringProgress = 1
                } completion: {
                    didLand = true
                }
            }
        }
    }
}
