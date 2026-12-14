import SwiftUI

struct MacroSummaryColumnView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    enum TitleStyle {
        case full
        case short
    }

    struct Style {
        let titleFont: Font
        let valueFont: Font
        let baselineFont: Font
        let valueIndicatorFont: Font
        let titleColor: Color
        let valueColor: Color
        let baselineColor: Color
        let showsTitleDot: Bool
        let titleSpacing: CGFloat
        let titleDotDiameter: CGFloat
        let verticalSpacing: CGFloat
        let goalSpacing: CGFloat
        let valueMinimumScaleFactor: CGFloat
        let baselineMinimumScaleFactor: CGFloat
        let deltaWeight: Font.Weight
        let showsOverGoalIndicatorInValueLine: Bool
        let showsOverGoalDeltaInGoalLine: Bool
        let showsTitleAfterValues: Bool
        var showsGoalUnit = false
        var hidesMissingGoals = false
    }

    let metric: MacroMetric
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let titleStyle: TitleStyle
    let style: Style
    let minimumHeight: CGFloat?
    let accentColor: Color?
    let showsRemaining: Bool

    init(
        metric: MacroMetric,
        totals: NutritionSnapshot,
        goals: MacroGoalsSnapshot,
        titleStyle: TitleStyle,
        style: Style,
        minimumHeight: CGFloat? = nil,
        accentColor: Color? = nil,
        showsRemaining: Bool = false
    ) {
        self.metric = metric
        self.totals = totals
        self.goals = goals
        self.titleStyle = titleStyle
        self.style = style
        self.minimumHeight = minimumHeight
        self.accentColor = accentColor
        self.showsRemaining = showsRemaining
    }

    private var presentation: MacroGoalValuePresentation {
        metric.goalValuePresentation(totals: totals, goals: goals)
    }

    private var title: String {
        switch titleStyle {
        case .full:
            metric.title
        case .short:
            metric.shortTitle
        }
    }

    var body: some View {
        VStack(alignment: .center, spacing: style.verticalSpacing) {
            if style.showsTitleAfterValues == false {
                titleLine
            }

            currentValueLine

            goalLine
                .frame(maxWidth: .infinity, alignment: .center)

            if style.showsTitleAfterValues {
                titleLine
            }
        }
        .frame(maxWidth: .infinity, minHeight: minimumHeight, alignment: .center)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    var titleLine: some View {
        HStack(spacing: style.titleSpacing) {
            if style.showsTitleDot {
                Circle()
                    .fill(accentColor ?? metric.accentColor)
                    .frame(width: style.titleDotDiameter, height: style.titleDotDiameter)
            }

            Text(title)
                .font(style.titleFont)
                .foregroundStyle(style.titleColor)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    @ViewBuilder
    var currentValueLine: some View {
        if showsRemaining {
            Text(presentation.remainingValueText)
                .font(style.valueFont)
                .foregroundStyle(style.valueColor)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(style.valueMinimumScaleFactor)
                .allowsTightening(true)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .center)
        } else if style.showsOverGoalIndicatorInValueLine, presentation.overGoalValueText != nil,
            !style.hidesMissingGoals || metric.goal(from: goals) > 0
        {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                currentValueText

                Text("↑")
                    .font(style.valueIndicatorFont)
                    .foregroundStyle(metric.overGoalHighlightColor)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
            .monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .center)
        } else {
            currentValueText
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var currentValueText: some View {
        return Text(presentation.currentValueText)
            .font(style.valueFont)
            .foregroundStyle(style.valueColor)
            .contentTransition(.numericText())
            .lineLimit(1)
            .minimumScaleFactor(style.valueMinimumScaleFactor)
            .allowsTightening(true)
    }

    private var goalText: String {
        style.showsGoalUnit ? "of \(presentation.goalValueText) g" : presentation.goalValueText
    }

    @ViewBuilder
    var goalLine: some View {
        if style.hidesMissingGoals && metric.goal(from: goals) <= 0 {
            EmptyView()
        } else if showsRemaining {
            Text(presentation.isOverGoal ? "over goal" : "left of \(presentation.goalValueText) g")
                .font(style.baselineFont)
                .foregroundStyle(style.baselineColor)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(style.baselineMinimumScaleFactor)
                .allowsTightening(true)
        } else if style.showsOverGoalDeltaInGoalLine, let overGoalValueText = presentation.overGoalValueText {
            HStack(spacing: style.goalSpacing) {
                Text(goalText)
                    .foregroundStyle(style.baselineColor)
                    .lineLimit(1)
                    .minimumScaleFactor(style.baselineMinimumScaleFactor)

                Text(overGoalValueText)
                    .fontWeight(style.deltaWeight)
                    .foregroundStyle(metric.overGoalHighlightColor)
                    .lineLimit(1)
                    .minimumScaleFactor(style.baselineMinimumScaleFactor)
            }
            .font(style.baselineFont)
            .monospacedDigit()
        } else {
            Text(goalText)
                .font(style.baselineFont)
                .foregroundStyle(style.baselineColor)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(style.baselineMinimumScaleFactor)
                .allowsTightening(true)
        }
    }

    var accessibilitySummary: String {
        if style.hidesMissingGoals && metric.goal(from: goals) <= 0 {
            return "\(metric.title), \(presentation.currentValueText) grams"
        }
        let overGoal = presentation.overGoalValueText.map { ", over goal by \($0)" } ?? ""
        let left = presentation.isOverGoal ? "" : ", \(presentation.remainingValueText) grams left"
        return
            "\(metric.title), \(presentation.currentValueText) grams, goal \(presentation.goalValueText) grams\(overGoal)\(left)"
    }

}

struct MacroSummaryColumnsGrid: View {
    let metrics: [MacroMetric]
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let style: MacroSummaryColumnView.Style
    let columnWidth: CGFloat
    let columnSpacing: CGFloat

    var body: some View {
        Grid(horizontalSpacing: columnSpacing, verticalSpacing: style.verticalSpacing) {
            GridRow(alignment: .firstTextBaseline) {
                ForEach(metrics) { metric in
                    column(metric).currentValueLine
                        .accessibilityHidden(true)
                        .frame(width: columnWidth)
                }
            }
            GridRow(alignment: .firstTextBaseline) {
                ForEach(metrics) { metric in
                    column(metric).goalLine
                        .accessibilityHidden(true)
                        .frame(width: columnWidth)
                }
            }
            GridRow(alignment: .firstTextBaseline) {
                ForEach(metrics) { metric in
                    column(metric).titleLine
                        .accessibilityHidden(true)
                        .frame(width: columnWidth)
                }
            }
        }
        .accessibilityRepresentation {
            VStack {
                ForEach(metrics) { metric in
                    Text(column(metric).accessibilitySummary)
                        .accessibilityElement(children: .ignore)
                }
            }
        }
    }

    private func column(_ metric: MacroMetric) -> MacroSummaryColumnView {
        MacroSummaryColumnView(
            metric: metric,
            totals: totals,
            goals: goals,
            titleStyle: .short,
            style: style
        )
    }
}

struct MacroGoalValuePresentation {
    let currentValueText: String
    let goalValueText: String
    let overGoalValueText: String?
    /// Grams left to the goal, or "+N" once the goal is passed.
    let remainingValueText: String

    var isOverGoal: Bool { overGoalValueText != nil }
}

/// The calorie ring's "left today" reading. Eaten calories stay the default; this is the other side of the same goal.
struct CalorieRemaining: Equatable {
    let valueText: String
    let captionText: String
    let isOver: Bool

    init(calories: Double, goal: Double) {
        let over = calories - goal
        let overDisplay = over.wholeNumberForDisplay
        isOver = over.hasVisiblePositiveDisplayValue && overDisplay != "0"
        valueText = isOver ? "+\(overDisplay)" : max(goal - calories, 0).wholeNumberForDisplay
        captionText = isOver ? "kcal over" : "kcal left"
    }

    var spokenText: String {
        isOver ? "\(valueText.dropFirst()) calories over goal" : "\(valueText) calories left"
    }
}

extension MacroMetric {
    var overGoalHighlightColor: Color {
        switch self {
        case .protein:
            accentColor
        case .carbs, .fat:
            .orange
        }
    }

    func goalValuePresentation(totals: NutritionSnapshot, goals: MacroGoalsSnapshot) -> MacroGoalValuePresentation {
        let currentValue = value(from: totals)
        let goalValue = goal(from: goals)
        let overGoalValue = currentValue - goalValue
        let overGoalDisplay = overGoalValue.wholeNumberForDisplay

        return MacroGoalValuePresentation(
            currentValueText: currentValue.wholeNumberForDisplay,
            goalValueText: goalValue.wholeNumberForDisplay,
            overGoalValueText: overGoalValue.hasVisiblePositiveDisplayValue && overGoalDisplay != "0" ? "+\(overGoalDisplay)" : nil,
            remainingValueText: overGoalValue.hasVisiblePositiveDisplayValue && overGoalDisplay != "0"
                ? "+\(overGoalDisplay)" : max(-overGoalValue, 0).wholeNumberForDisplay
        )
    }
}
