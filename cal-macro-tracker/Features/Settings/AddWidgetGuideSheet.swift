#if os(iOS)
import SwiftUI

/// Settings row that opens the Home Screen widget guide.
struct AddWidgetGuideSection: View {
    @State private var isGuidePresented = false

    var body: some View {
        Section {
            Button {
                isGuidePresented = true
            } label: {
                Label("Add MACROS to your Home Screen", systemImage: "apps.iphone.badge.plus")
            }
            .accessibilityIdentifier("add-widget-guide-row")
            .sheet(isPresented: $isGuidePresented) {
                AddWidgetGuideSheet()
            }
        } footer: {
            Text("See today's rings at a glance, and log again in one tap.")
        }
    }
}

/// The system sheet for the guide: Settings opens it full height, the one-time Today prompt starts at a medium detent.
struct AddWidgetGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    var detents: Set<PresentationDetent> = [.large]

    var body: some View {
        NavigationStack {
            ScrollView {
                HomeScreenGuideContent()
                    .padding(20)
            }
            .navigationTitle("Home Screen")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents(detents)
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("add-widget-guide-sheet")
    }
}

/// The widget preview, the steps and the tap hint. The sheet and the onboarding page both show it.
struct HomeScreenGuideContent: View {
    private static let steps = [
        "Touch and hold an empty spot on your Home Screen.",
        "Tap Edit, then Add Widget.",
        "Search for MACROS and pick a size.",
        "Tap Add Widget, then Done."
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            AddWidgetPreview()
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 24, alignment: .trailing)
                            .accessibilityHidden(true)
                        Text(step)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Step \(index + 1). \(step)")
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Tap the widget to log")
                    .font(.headline)
                Text(
                    "It opens Add Food when today is empty, and Today once you have logged. For one-tap logging again, add the Log Again control from Control Center."
                )
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A drawn stand-in for the medium widget. It uses the shared ring view with sample numbers, not the user's data.
private struct AddWidgetPreview: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let totals = NutritionSnapshot(calories: 1_240, protein: 96, fat: 38, carbs: 128)

    var body: some View {
        HStack(spacing: 20) {
            MacroRingSetView(
                totals: totals,
                goals: .default,
                ringDiameter: 88,
                centerValueFontSize: 20,
                minimumLineWidth: 5,
                showsGoalSubtitle: false,
                usesGlassEffect: false
            )
            VStack(alignment: .leading, spacing: 8) {
                ForEach(MacroMetric.allCases) { metric in
                    Text(metric.title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Label("6-day streak", systemImage: "flame.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of the MACROS widget with rings and a 6-day streak")
    }
}
#endif
