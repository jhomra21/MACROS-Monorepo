import SwiftUI
import TipKit

struct MacroRingView: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let selectedMetric: MacroMetric?
    let ringDiameter: CGFloat
    let colorStyle: MacroRingColorStyle
    let showsRemaining: Bool
    let proteinShineToken: Int
    @ScaledMetric(relativeTo: .largeTitle) private var centerValueFontSize: CGFloat = 42
    #if DEBUG
    @State private var sweepProgress: CGFloat = UITestFixture.current?.sweepsRings == true ? 0 : 1
    #endif

    init(
        totals: NutritionSnapshot,
        goals: MacroGoalsSnapshot,
        selectedMetric: MacroMetric? = nil,
        ringDiameter: CGFloat = 224,
        colorStyle: MacroRingColorStyle = .standard,
        showsRemaining: Bool = false,
        proteinShineToken: Int = 0
    ) {
        self.totals = totals
        self.goals = goals
        self.selectedMetric = selectedMetric
        self.ringDiameter = ringDiameter
        self.colorStyle = colorStyle
        self.showsRemaining = showsRemaining
        self.proteinShineToken = proteinShineToken
    }

    var body: some View {
        MacroRingSetView(
            totals: totals,
            goals: goals,
            ringDiameter: ringDiameter,
            ringProgress: ringProgress,
            centerValueFontSize: centerValueFontSize,
            minimumLineWidth: 5,
            showsGoalSubtitle: true,
            colorStyle: colorStyle,
            selectedMetric: selectedMetric,
            showsRemaining: showsRemaining
        )
        .overlay {
            // The protein ring is the outer ring, so its band is the ring set's own diameter and line width.
            RingShineSweep(diameter: ringDiameter, lineWidth: max(5, ringDiameter * 0.08), token: proteinShineToken)
        }
        #if DEBUG
        .task {
            guard UITestFixture.current?.sweepsRings == true else { return }
            try? await Task.sleep(for: .seconds(3))
            withAnimation(.linear(duration: 6)) { sweepProgress = 1 }
        }
        #endif
    }

    private var ringProgress: CGFloat {
        #if DEBUG
        sweepProgress
        #else
        1
        #endif
    }
}

struct CompactMacroRingView: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let colorStyle: MacroRingColorStyle

    private let ringDiameter: CGFloat = 64

    init(totals: NutritionSnapshot, goals: MacroGoalsSnapshot, colorStyle: MacroRingColorStyle = .standard) {
        self.totals = totals
        self.goals = goals
        self.colorStyle = colorStyle
    }

    var body: some View {
        MacroRingSetView(
            totals: totals,
            goals: goals,
            ringDiameter: ringDiameter,
            centerValueFontSize: 14,
            minimumLineWidth: 5,
            showsGoalSubtitle: false,
            colorStyle: colorStyle
        )
    }
}

struct WeekdayMacroRingView: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot

    private let ringDiameter: CGFloat = 28

    var body: some View {
        MacroRingSetView(
            totals: totals,
            goals: goals,
            ringDiameter: ringDiameter,
            centerValueFontSize: nil,
            minimumLineWidth: 2.4,
            showsGoalSubtitle: false
        )
    }
}

struct MacroDashboardRingPanel: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let selectedMacro: MacroMetric?
    let isExpanded: Bool
    let colorStyle: MacroRingColorStyle
    var showsRemaining = false
    var proteinShineToken = 0
    let onToggleExpansion: () -> Void
    var onToggleRemaining: () -> Void = {}
    let onOpenSharing: () -> Void
    let onShowYesterday: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(DashboardTutorial.self) private var tutorial
    @Environment(\.todayTipGroup) private var tipGroup

    private var ringDiameter: CGFloat { isExpanded ? 321 : 269 }

    var body: some View {
        ZStack {
            ringButton
            remainingToggle
        }
    }

    private var ringButton: some View {
        Button(action: onToggleExpansion) {
            let outerStrokeWidth = max(5, ringDiameter * 0.08)
            MacroRingView(
                totals: totals,
                goals: goals,
                selectedMetric: selectedMacro,
                ringDiameter: ringDiameter,
                colorStyle: colorStyle,
                showsRemaining: showsRemaining,
                proteinShineToken: proteinShineToken
            )
            .tutorialTarget(.ringPanel, in: tutorial)
            .animation(reduceMotion ? nil : .smooth(duration: 0.45), value: totals)
            .modifier(FirstLogRingPulse(token: tutorial.pulseToken, ringDiameter: ringDiameter))
            .padding(outerStrokeWidth / 2)
            .contentShape(Circle())
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(UndimmedButtonStyle())
        .groupedPopoverTip(RingDetailsTip.self, in: tipGroup)
        .accessibilityLabel(
            "\(isExpanded ? "Collapse" : "Expand") nutrition details, \(totals.calories.wholeNumberForDisplay) calories, \(CalorieRemaining(calories: totals.calories, goal: goals.calorieGoal).spokenText)"
        )
        .accessibilityAction(named: Text("Open Sharing"), onOpenSharing)
        .accessibilityAction(named: Text("Show yesterday"), onShowYesterday)
    }

    /// The ring's center switches between calories eaten and calories left. It sits above the expand button, so a
    /// tap anywhere else on the ring still expands it.
    private var remainingToggle: some View {
        Button(action: onToggleRemaining) {
            Color.clear
                .frame(width: ringDiameter * 0.42, height: ringDiameter * 0.42)
                .contentShape(Circle())
        }
        .buttonStyle(UndimmedButtonStyle())
        .sensoryFeedback(.selection, trigger: showsRemaining)
        .accessibilityLabel(showsRemaining ? "Show calories eaten" : "Show calories left")
        .accessibilityIdentifier("ring-center-toggle")
        .allowsHitTesting(!tutorial.isRunning)
        .accessibilityHidden(tutorial.isRunning)
    }
}

/// One pulse on the rings, with a single glow ring spreading out, once the first food's fill has settled (the tutorial
/// bumps the token; a skip never does). With Reduce Motion the rings do not scale and the glow only fades in and out.
private struct FirstLogRingPulse: ViewModifier {
    let token: Int
    let ringDiameter: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Values {
        var scale = 1.0
        var glowScale = 1.0
        var glowOpacity = 0.0
    }

    func body(content: Content) -> some View {
        let glowColor = MacroMetric.protein.accentColor
        return
            content
            .keyframeAnimator(initialValue: Values(), trigger: token) { view, values in
                view
                    .scaleEffect(values.scale)
                    .overlay {
                        Circle()
                            .stroke(glowColor, lineWidth: 3)
                            .frame(width: ringDiameter, height: ringDiameter)
                            .scaleEffect(values.glowScale)
                            .opacity(values.glowOpacity)
                            .blur(radius: 1.5)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    CubicKeyframe(reduceMotion ? 1.0 : 1.06, duration: 0.35)
                    CubicKeyframe(1.0, duration: 0.45)
                }
                KeyframeTrack(\.glowScale) {
                    CubicKeyframe(reduceMotion ? 1.0 : 1.25, duration: 0.8)
                }
                KeyframeTrack(\.glowOpacity) {
                    LinearKeyframe(0.6, duration: 0.1)
                    CubicKeyframe(0, duration: 0.7)
                }
            }
    }
}

/// A short highlight that travels once around the protein ring when its goal is reached. It never loops, and with
/// Reduce Motion on nothing is drawn: the filled ring and the note on Today already carry the state.
private struct RingShineSweep: View {
    let diameter: CGFloat
    let lineWidth: CGFloat
    let token: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = 0.0

    var body: some View {
        Circle()
            .stroke(
                AngularGradient(
                    stops: [
                        .init(color: .clear, location: 0), .init(color: .clear, location: 0.82),
                        .init(color: .white.opacity(0.9), location: 0.94), .init(color: .clear, location: 1)
                    ], center: .center),
                lineWidth: lineWidth
            )
            .frame(width: diameter, height: diameter)
            .rotationEffect(.degrees(phase * 360 - 90))
            .opacity(sin(phase * .pi))
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: token) { _, _ in
                guard !reduceMotion else { return }
                phase = 0
                withAnimation(.easeInOut(duration: 1.1)) { phase = 1 }
            }
    }
}

/// `.plain` dims the whole label while pressed, which reads as a flash over the rings.
private struct UndimmedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

struct SecondaryNutritionDetailsView: View {
    let snapshot: SecondaryNutritionSnapshot

    var body: some View {
        // All six metrics must be measured eagerly: lazy estimates can change during the hero's animated reveal.
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                ForEach(SecondaryNutritionMetric.allCases.prefix(3)) { metric in
                    secondaryNutrientColumn(metric)
                }
            }
            GridRow {
                ForEach(SecondaryNutritionMetric.allCases.suffix(3)) { metric in
                    secondaryNutrientColumn(metric)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func secondaryNutrientColumn(_ metric: SecondaryNutritionMetric) -> some View {
        VStack(alignment: .center, spacing: 4) {
            Text(metric.displayValue(from: snapshot))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(metric.value(from: snapshot) == nil ? .secondary : .primary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(metric.title)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private enum SecondaryNutritionMetric: CaseIterable, Identifiable {
    case saturatedFat
    case fiber
    case sugars
    case addedSugars
    case sodium
    case cholesterol

    var id: Self { self }

    var title: String {
        switch self {
        case .saturatedFat:
            "Sat Fat"
        case .fiber:
            "Fiber"
        case .sugars:
            "Sugars"
        case .addedSugars:
            "Added Sugar"
        case .sodium:
            "Sodium"
        case .cholesterol:
            "Cholesterol"
        }
    }

    var unit: String {
        switch self {
        case .saturatedFat, .fiber, .sugars, .addedSugars:
            "g"
        case .sodium, .cholesterol:
            "mg"
        }
    }

    func value(from snapshot: SecondaryNutritionSnapshot) -> Double? {
        switch self {
        case .saturatedFat:
            snapshot.saturatedFat
        case .fiber:
            snapshot.fiber
        case .sugars:
            snapshot.sugars
        case .addedSugars:
            snapshot.addedSugars
        case .sodium:
            snapshot.sodium
        case .cholesterol:
            snapshot.cholesterol
        }
    }

    func displayValue(from snapshot: SecondaryNutritionSnapshot) -> String {
        guard let value = value(from: snapshot) else { return "Not tracked" }
        return "\(value.roundedForDisplay) \(unit)"
    }
}

struct MacroLegendView: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    @Binding var selectedMacro: MacroMetric?
    let palette: MacroRingPalette?
    let canCustomizeColors: Bool
    var showsRemaining = false
    let onChangeColor: (MacroMetric) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout =
            isStacked
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            ForEach(MacroMetric.allCases) { metric in
                MacroLegendColumn(
                    metric: metric,
                    totals: totals,
                    goals: goals,
                    selectedMacro: $selectedMacro,
                    color: palette?.color(for: metric),
                    canCustomizeColors: canCustomizeColors,
                    showsRemaining: showsRemaining,
                    isStacked: isStacked,
                    onChangeColor: onChangeColor
                )
                .id(metric)
            }
        }
    }
}

private struct MacroLegendColumn: View {
    let metric: MacroMetric
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    @Binding var selectedMacro: MacroMetric?
    let color: Color?
    let canCustomizeColors: Bool
    let showsRemaining: Bool
    let isStacked: Bool
    let onChangeColor: (MacroMetric) -> Void

    @ViewBuilder
    var body: some View {
        let summary = MacroSummaryColumnView(
            metric: metric,
            totals: totals,
            goals: goals,
            titleStyle: .full,
            style: .dashboardCard,
            accentColor: color,
            showsRemaining: showsRemaining
        )
        let column = content(summary)
            .padding(.vertical, isStacked ? 8 : 12)
            .frame(maxWidth: .infinity)
            .opacity(selectedMacro == nil || selectedMacro == metric ? 1 : 0.48)
            .contentShape(Rectangle())
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(selectedMacro == metric ? "Selected" : "")

        if canCustomizeColors {
            #if os(iOS)
            column
                .accessibilityAction(named: "Change Color") {
                    onChangeColor(metric)
                }
                .overlay {
                    MacroLegendContextMenuInteraction(
                        metric: metric,
                        onTap: toggleSelection,
                        onChangeColor: onChangeColor
                    )
                }
            #else
            column
                .onTapGesture {
                    toggleSelection()
                }
            #endif
        } else {
            column
                .onTapGesture {
                    toggleSelection()
                }
        }
    }

    @ViewBuilder
    private func content(_ summary: MacroSummaryColumnView) -> some View {
        if isStacked {
            MacroLegendRow(
                metric: metric, totals: totals, goals: goals, accentColor: color,
                showsRemaining: showsRemaining, accessibilityText: summary.accessibilitySummary)
        } else {
            summary
        }
    }

    private func toggleSelection() {
        withAnimation(.easeOut(duration: 0.18)) {
            selectedMacro = selectedMacro == metric ? nil : metric
        }
    }
}

/// One macro per row for accessibility text sizes: label and value share a line, the goal reads full width below.
private struct MacroLegendRow: View {
    let metric: MacroMetric
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let accentColor: Color?
    let showsRemaining: Bool
    let accessibilityText: String

    private let style = MacroSummaryColumnView.Style.dashboardCard

    private var presentation: MacroGoalValuePresentation {
        metric.goalValuePresentation(totals: totals, goals: goals)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: style.titleSpacing) {
                Circle()
                    .fill(accentColor ?? metric.accentColor)
                    .frame(width: style.titleDotDiameter, height: style.titleDotDiameter)

                Text(metric.title)
                    .font(style.titleFont)
                    .foregroundStyle(style.titleColor)

                Spacer(minLength: 8)

                Text(showsRemaining ? presentation.remainingValueText : presentation.currentValueText)
                    .font(style.valueFont)
                    .foregroundStyle(style.valueColor)
                    .contentTransition(.numericText())
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(style.valueMinimumScaleFactor)
            }

            detail
                .font(style.baselineFont)
                .foregroundStyle(style.baselineColor)
                .monospacedDigit()
                .padding(.leading, style.titleDotDiameter + style.titleSpacing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder
    private var detail: some View {
        if showsRemaining {
            Text(presentation.isOverGoal ? "over goal" : "left of \(presentation.goalValueText) g")
        } else {
            HStack(spacing: style.goalSpacing) {
                Text("of \(presentation.goalValueText) g")

                if let overGoalValueText = presentation.overGoalValueText {
                    Text(overGoalValueText)
                        .fontWeight(style.deltaWeight)
                        .foregroundStyle(metric.overGoalHighlightColor)
                }
            }
        }
    }
}

#if os(iOS)
private struct MacroLegendContextMenuInteraction: UIViewRepresentable {
    let metric: MacroMetric
    let onTap: () -> Void
    let onChangeColor: (MacroMetric) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.addInteraction(UIContextMenuInteraction(delegate: context.coordinator))
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap)))
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.metric = metric
        context.coordinator.onTap = onTap
        context.coordinator.onChangeColor = onChangeColor
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(metric: metric, onTap: onTap, onChangeColor: onChangeColor)
    }

    final class Coordinator: NSObject, UIContextMenuInteractionDelegate {
        var metric: MacroMetric
        var onTap: () -> Void
        var onChangeColor: (MacroMetric) -> Void

        init(metric: MacroMetric, onTap: @escaping () -> Void, onChangeColor: @escaping (MacroMetric) -> Void) {
            self.metric = metric
            self.onTap = onTap
            self.onChangeColor = onChangeColor
        }

        @objc func handleTap() {
            onTap()
        }

        func contextMenuInteraction(
            _ interaction: UIContextMenuInteraction,
            configurationForMenuAtLocation location: CGPoint
        ) -> UIContextMenuConfiguration? {
            UIContextMenuConfiguration(actionProvider: { _ in
                UIMenu(children: [
                    UIAction(title: "Change Color", image: UIImage(systemName: "paintpalette")) { _ in
                        self.onChangeColor(self.metric)
                    }
                ])
            })
        }
    }
}
#endif
