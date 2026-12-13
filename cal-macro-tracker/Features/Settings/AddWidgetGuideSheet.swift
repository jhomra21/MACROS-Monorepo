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
                Label("Add the MACROS Widget", systemImage: "apps.iphone.badge.plus")
            }
            .accessibilityIdentifier("add-widget-guide-row")
            .sheet(isPresented: $isGuidePresented) {
                AddWidgetGuideSheet()
            }
        } footer: {
            Text("See today's rings on your Home Screen.")
        }
    }
}

/// The guide as a system sheet with medium and large detents. Both presenters (Settings and the one-time Today prompt) open
/// it at medium, where the preview and the steps fit; large adds the tap hint and a bigger preview. See Apple's Human
/// Interface Guidelines for Sheets and `presentationDetents(_:selection:)`.
struct AddWidgetGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var detent: PresentationDetent = .medium
    // Mirrors the detent so the layout change runs inside withAnimation; the sheet's own resize stays system-driven.
    @State private var isExpanded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                HomeScreenGuideContent(isExpanded: isExpanded)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
            }
            .navigationTitle("Widget")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .onChange(of: detent) { _, newDetent in
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .default) {
                isExpanded = newDetent == .large
            }
        }
        .accessibilityIdentifier("add-widget-guide-sheet")
    }
}

/// The widget preview, the steps and, when `isExpanded`, the tap hint. The sheet shows it compact at the medium detent and
/// expanded at large; the onboarding page always shows it expanded.
struct HomeScreenGuideContent: View {
    let isExpanded: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let steps = [
        "Touch and hold an empty spot on your Home Screen.",
        "Tap Edit, then Add Widget.",
        "Search for MACROS and choose a size.",
        "Tap Add Widget, then Done."
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: isExpanded ? 24 : 16) {
            AddWidgetPreview(isCompact: !isExpanded)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: isExpanded ? 14 : 12) {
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

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tap the widget to log food")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        "On a day with nothing logged, it opens Add Food. Otherwise it opens Today. To log your last food again, add the Log Again control to Control Center."
                    )
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A drawn stand-in for the medium widget. It uses the shared ring view with sample numbers, not the user's data.
/// The compact size keeps the sheet's medium detent free of scrolling; the ring diameter animates between the two.
private struct AddWidgetPreview: View {
    let isCompact: Bool

    private let totals = NutritionSnapshot(calories: 1_240, protein: 96, fat: 38, carbs: 128)

    var body: some View {
        HStack(spacing: isCompact ? 16 : 20) {
            MacroRingSetView(
                totals: totals,
                goals: .default,
                ringDiameter: isCompact ? 72 : 96,
                centerValueFontSize: isCompact ? 15 : 20,
                minimumLineWidth: isCompact ? 4 : 5,
                showsGoalSubtitle: false,
                usesGlassEffect: false
            )
            VStack(alignment: .leading, spacing: isCompact ? 2 : 8) {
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
        .padding(isCompact ? 14 : 18)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of the MACROS widget with rings and a 6-day streak")
    }
}
#endif
