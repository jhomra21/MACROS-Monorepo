import SwiftUI

/// The widget page's content: a preview of the widget and the three steps that add it.
struct OnboardingWidgetGuide: View {
    private static let steps = [
        "Touch and hold your Home Screen.",
        "Tap Edit, then Add Widget.",
        "Choose MACROS."
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: OnboardingLayout.sectionSpacing) {
            AddWidgetPreview(isCompact: true)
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
                        Text(step).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Step \(index + 1). \(step)")
                }
            }
        }
    }
}
