import SwiftUI

extension TodayMoment {
    var title: String {
        switch self {
        case .dayComplete: "Day complete."
        case .balancedDay: "A balanced day."
        case .proteinGoal: "Protein goal reached."
        case .firstLog: "Your first food is in."
        case .welcomeBack: "Welcome back."
        case let .streakNote(days): "\(days) days in a row."
        case .weeklyRecap: "Last week"
        }
    }

    var detail: String {
        switch self {
        case .dayComplete: "Calories and protein are both on target. That is a wrap for today."
        case .balancedDay: "Protein, carbs and fat are all close to your goals. Nicely done."
        case .proteinGoal: "That is your protein goal for today. Nicely done."
        case .firstLog: "That is day 1. Log tomorrow to start your streak."
        case let .welcomeBack(best): "Your best is \(best) days. Today is day 1."
        case let .streakNote(days): "Nice rhythm. \(Self.daysToBronze(from: days)) to Bronze."
        case let .weeklyRecap(recap): recap.summaryLine
        }
    }

    var systemImage: String {
        switch self {
        case .dayComplete: "checkmark.circle.fill"
        case .balancedDay: "checkmark.seal"
        case .proteinGoal: "checkmark.circle"
        case .firstLog: "fork.knife"
        case .welcomeBack: "hand.wave"
        case .streakNote: "calendar"
        case .weeklyRecap: "chart.bar"
        }
    }

    private static func daysToBronze(from days: Int) -> String {
        let remaining = max(StreakBadge.oneWeek.days - days, 0)
        return remaining == 1 ? "1 day" : "\(remaining) days"
    }
}

extension WeeklyRecap {
    var recapLines: [String] {
        var lines = [
            "You logged \(daysLogged) of 7 days.",
            calorieGoal > 0
                ? "Average \(averageCalories.wholeNumberForDisplay) kcal a day, goal \(calorieGoal.wholeNumberForDisplay)."
                : "Average \(averageCalories.wholeNumberForDisplay) kcal a day."
        ]
        if calorieGoalDays > 0 { lines.append("Calories on target \(Self.days(calorieGoalDays)).") }
        if proteinGoalDays > 0 { lines.append("Protein goal on \(Self.days(proteinGoalDays)).") }
        if streakDays >= 2 { lines.append("Streak: \(streakDays) days.") }
        if hasGoals { lines.append("Judged against your current goals.") }
        return lines
    }

    var summaryLine: String { recapLines.joined(separator: " ") }

    private static func days(_ count: Int) -> String { count == 1 ? "1 day" : "\(count) days" }
}

/// A dismissible glass note under the rings. Today shows at most one.
struct TodayMomentCard: View {
    let moment: TodayMoment
    let onDismiss: () -> Void
    let onShowHowStreaksWork: () -> Void
    let onOpenInsights: () -> Void
    /// Offered on the recap card while the Monday reminder is off. Nil hides it.
    var onOfferRecapReminder: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row
            if let onOfferRecapReminder, case .weeklyRecap = moment {
                Button("Remind me on Mondays", action: onOfferRecapReminder)
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44, alignment: .leading)
                    .padding(.leading, 40)
                    .accessibilityIdentifier("today-moment-recap-reminder")
            }
        }
        .padding(.leading, 16)
        .padding(.vertical, 8)
        .padding(.trailing, 4)
        .appGlassRoundedRect(cornerRadius: 24, interactive: false)
        .accessibilityElement(children: .contain)
    }

    private var row: some View {
        HStack(alignment: .top, spacing: 12) {
            if moment == .firstLog {
                content
            } else {
                Button(action: onOpenInsights) {
                    content
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(TodayMomentPressStyle())
                .accessibilityHint("Opens Insights")
                .accessibilityIdentifier("today-moment-open-insights")
            }

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
            .accessibilityIdentifier("today-moment-dismiss")
        }
    }

    /// Icon, title and detail. The first-food card keeps its own streak button in here, so it is never wrapped in one.
    private var content: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: moment.systemImage)
                .font(.title3)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .frame(width: 28)
                .padding(.top, 2)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(moment.title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                detailView
                if moment == .firstLog {
                    Button("How streaks work", action: onShowHowStreaksWork)
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44, alignment: .leading)
                        .accessibilityIdentifier("today-moment-how-streaks-work")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var detailView: some View {
        if case let .weeklyRecap(recap) = moment {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(recap.recapLines, id: \.self) { line in
                    Text(line).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        } else {
            Text(moment.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

/// Dims the open-Insights area while it is held. The dismiss button keeps the system behavior.
private struct TodayMomentPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The short version of how streaks work, opened from the first-food card.
struct HowStreaksWorkSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    row("calendar", "Log to keep it going", "A day counts when you log at least one food by the end of the next day.")
                    row("rosette", "Earn badges", "At 7, 30, 90, 180 and 365 days. Once you earn one, it is yours to keep.")
                    row(
                        "leaf", "One flex day a week",
                        "Plan a day off ahead of time, or your first missed day each week is covered for you.")
                    row(
                        "person.2", "Compare weeks",
                        "If you use live sharing, you can compare your week with the people you share with.")
                }
                .padding(20)
            }
            .background(PlatformColors.groupedBackground)
            .navigationTitle("How streaks work")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func row(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCardBackground(cornerRadius: 20)
        .accessibilityElement(children: .combine)
    }
}
