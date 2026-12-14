import SwiftData
import SwiftUI

/// The last page: the rings close, then confetti in the macro colors, then Start hands over to Today.
struct OnboardingFinishScreen: View {
    let onComplete: () -> Void

    @Query private var goals: [DailyGoals]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var ringProgress: CGFloat = 0
    @State private var didLand = false
    @State private var arrived = false

    /// The push transition is still finishing when the page appears, so the entrance starts a beat later.
    private let leadIn = 0.1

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
                            diameter: OnboardingHeroMetrics.ringDiameter(regular: 240, for: dynamicTypeSize),
                            progress: ringProgress
                        )
                        VStack(spacing: 8) {
                            Text("You're all set")
                                .font(.largeTitle.bold())
                                .accessibilityAddTraits(.isHeader)
                                .onboardingArrival(arrived, delay: leadIn + OnboardingArrivalDelay.title)
                            Text("Log your first food.")
                                .font(.title3)
                                .foregroundStyle(OnboardingHeroPalette.secondaryText)
                                .onboardingArrival(arrived, delay: leadIn + OnboardingArrivalDelay.subtitle)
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
            .onboardingArrival(arrived, delay: leadIn + OnboardingArrivalDelay.footer)
            .accessibilityIdentifier("onboarding.finish.start")
        }
        .onboardingHeroStyle()
        // The burst waits for the rings to close, so the cause comes before the effect.
        .overlay {
            if didLand { OnboardingConfetti().ignoresSafeArea() }
        }
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: didLand)
        .onAppear {
            guard !didLand, !arrived else { return }
            arrived = true
            if reduceMotion {
                ringProgress = 1
                didLand = true
            } else {
                withAnimation(
                    .timingCurve(0.23, 1, 0.32, 1, duration: 0.5).delay(leadIn), completionCriteria: .logicallyComplete
                ) {
                    ringProgress = 1
                } completion: {
                    didLand = true
                }
            }
        }
    }
}
