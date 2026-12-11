import SwiftData
import SwiftUI

/// Shows the targets the user just set on the real rings, partly filled, so the next screens have a visible reason.
struct OnboardingGoalPreviewScreen: View {
    let onContinue: () -> Void

    @Query private var goals: [DailyGoals]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var ringDiameter: CGFloat = 230
    @State private var previewFraction = 0.0

    private static let sampleFraction = 0.55

    private var snapshot: MacroGoalsSnapshot {
        MacroGoalsSnapshot(goals: DailyGoals.activeRecord(from: goals))
    }

    private var previewTotals: NutritionSnapshot {
        NutritionSnapshot(
            calories: snapshot.calorieGoal * previewFraction,
            protein: snapshot.proteinGoalGrams * previewFraction,
            fat: snapshot.fatGoalGrams * previewFraction,
            carbs: snapshot.carbGoalGrams * previewFraction
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: OnboardingLayout.headerSpacing) {
                    OnboardingHeader(
                        title: "Your rings are ready",
                        subtitle: "Every food you log fills them. Next, add your first one."
                    ) {
                        MacroRingSetView(
                            totals: previewTotals,
                            goals: snapshot,
                            ringDiameter: min(ringDiameter, 260),
                            centerValueFontSize: nil,
                            minimumLineWidth: 10,
                            showsGoalSubtitle: true
                        )
                        .overlay {
                            VStack(spacing: 2) {
                                Text(snapshot.calorieGoal.roundedForDisplay)
                                    .font(.system(size: 40, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .minimumScaleFactor(0.6)
                                Text("kcal goal").font(.subheadline).foregroundStyle(.secondary)
                            }
                            // The ring's inner hole does not grow with text size.
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        }
                    }
                    targetRow
                    Text("A preview at \(Int(Self.sampleFraction * 100)) percent. Your rings start empty each day.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, OnboardingLayout.horizontalInset)
                .padding(.vertical, OnboardingLayout.verticalPadding)
            }
            .scrollBounceBehavior(.basedOnSize)

            BottomPinnedActionBar(
                title: "Continue", systemImage: nil, isDisabled: false,
                edgeFadeColor: PlatformColors.groupedBackground, action: onContinue)
        }
        .background(PlatformColors.groupedBackground)
        .navigationTitle("")
        .inlineNavigationTitle()
        .onAppear {
            guard previewFraction == 0 else { return }
            if reduceMotion {
                previewFraction = Self.sampleFraction
            } else {
                withAnimation(.smooth(duration: 1.1).delay(0.2)) { previewFraction = Self.sampleFraction }
            }
        }
    }

    private var targetRow: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: OnboardingLayout.cardSpacing))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            ForEach(MacroMetric.allCases) { metric in
                VStack(spacing: 4) {
                    Text("\(metric.goal(from: snapshot).roundedForDisplay) g")
                        .font(.title3.weight(.bold))
                        .fontDesign(.rounded)
                        .monospacedDigit()
                    HStack(spacing: 6) {
                        Circle().fill(metric.accentColor).frame(width: 8, height: 8)
                        Text(metric.title).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
