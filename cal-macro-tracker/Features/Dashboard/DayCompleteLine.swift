import SwiftUI

/// A small finish line under the rings while today's calories and protein are both on target. It is derived from the
/// totals on every render and never stored, and it never changes what the person can log.
struct DayCompleteLine: View {
    static let text = "Goals met today"

    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot

    var body: some View {
        if MacroGoalRange.dayComplete(totals: totals, goals: goals) {
            Label {
                Text(Self.text)
            } icon: {
                Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.hierarchical)
                    .accessibilityHidden(true)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .center)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("today-day-complete-line")
        }
    }
}
