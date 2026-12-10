import SwiftUI

struct MacroRingView: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let selectedMetric: MacroMetric?
    let ringDiameter: CGFloat
    let colorStyle: MacroRingColorStyle
    @ScaledMetric(relativeTo: .largeTitle) private var centerValueFontSize: CGFloat = 42
    @AppStorage(AppStorageKeys.equippedRingSkinDays) private var equippedSkinDays = 0
    @AppStorage(AppStorageKeys.streakHighestBadgeDays) private var highestBadgeDays = 0
    #if DEBUG
    @State private var sweepProgress: CGFloat = UITestFixture.current?.sweepsRings == true ? 0 : 1
    #endif

    init(
        totals: NutritionSnapshot,
        goals: MacroGoalsSnapshot,
        selectedMetric: MacroMetric? = nil,
        ringDiameter: CGFloat = 224,
        colorStyle: MacroRingColorStyle = .standard
    ) {
        self.totals = totals
        self.goals = goals
        self.selectedMetric = selectedMetric
        self.ringDiameter = ringDiameter
        self.colorStyle = colorStyle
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
            ringSkin: RingSkin.equipped(days: equippedSkinDays, highestEarnedDays: highestBadgeDays)
        )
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
    let onToggleExpansion: () -> Void
    let onOpenSharing: () -> Void
    let onShowYesterday: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(DashboardTutorial.self) private var tutorial

    var body: some View {
        Button(action: onToggleExpansion) {
            let ringDiameter: CGFloat = isExpanded ? 321 : 269
            let outerStrokeWidth = max(5, ringDiameter * 0.08)
            MacroRingView(
                totals: totals,
                goals: goals,
                selectedMetric: selectedMacro,
                ringDiameter: ringDiameter,
                colorStyle: colorStyle
            )
            .tutorialTarget(.ringPanel, in: tutorial)
            .animation(reduceMotion ? nil : .smooth(duration: 0.45), value: totals)
            .padding(outerStrokeWidth / 2)
            .contentShape(Circle())
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(UndimmedButtonStyle())
        .accessibilityLabel(
            "\(isExpanded ? "Collapse" : "Expand") nutrition details, \(totals.calories.wholeNumberForDisplay) calories"
        )
        .accessibilityHidden(tutorial.isRunning && !tutorial.isAccessibilityTarget(.ringPanel))
        .accessibilityAction(named: Text("Open Sharing"), onOpenSharing)
        .accessibilityAction(named: Text("Show yesterday"), onShowYesterday)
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
    let onChangeColor: (MacroMetric) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(DashboardTutorial.self) private var tutorial

    var body: some View {
        let focusesNextMacro = dynamicTypeSize.isAccessibilitySize && tutorial.step == .macros
        let visibleMetrics = focusesNextMacro ? tutorial.nextMacro.map { [$0] } ?? [] : Array(MacroMetric.allCases)
        let isStacked = dynamicTypeSize.isAccessibilitySize && !focusesNextMacro
        let layout =
            isStacked
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            ForEach(visibleMetrics) { metric in
                MacroLegendColumn(
                    metric: metric,
                    totals: totals,
                    goals: goals,
                    selectedMacro: $selectedMacro,
                    color: palette?.color(for: metric),
                    canCustomizeColors: canCustomizeColors,
                    verticalPadding: isStacked ? 8 : 12,
                    onChangeColor: onChangeColor
                )
                .tutorialTarget(.macro(metric), in: tutorial)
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
    let verticalPadding: CGFloat
    let onChangeColor: (MacroMetric) -> Void

    @ViewBuilder
    var body: some View {
        let column = MacroSummaryColumnView(
            metric: metric,
            totals: totals,
            goals: goals,
            titleStyle: .full,
            style: .dashboardCard,
            accentColor: color
        )
        .padding(.vertical, verticalPadding)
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

    private func toggleSelection() {
        withAnimation(.easeOut(duration: 0.18)) {
            selectedMacro = selectedMacro == metric ? nil : metric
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
