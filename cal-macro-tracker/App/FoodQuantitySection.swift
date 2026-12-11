import SwiftUI

struct FoodQuantitySection: View {
    @Binding var quantityMode: QuantityMode
    @Binding var servingsAmount: Double
    @Binding var gramsAmount: Double
    let canLogByGrams: Bool
    let gramsPerServing: Double?
    let gramLoggingMessage: String
    let showsGramLoggingMessageOnlyInGramsMode: Bool
    let isInline: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var typedEditor = QuantityTypedEditor()
    @FocusState private var isAmountFocused: Bool

    init(
        quantityMode: Binding<QuantityMode>,
        servingsAmount: Binding<Double>,
        gramsAmount: Binding<Double>,
        canLogByGrams: Bool,
        gramsPerServing: Double?,
        gramLoggingMessage: String = FoodDraftValidationError.gramsPerServingRequiredForGramLogging.errorDescription
            ?? "Add grams per serving to log by grams.",
        showsGramLoggingMessageOnlyInGramsMode: Bool = false, isInline: Bool = false
    ) {
        _quantityMode = quantityMode
        _servingsAmount = servingsAmount
        _gramsAmount = gramsAmount
        self.canLogByGrams = canLogByGrams
        self.gramsPerServing = gramsPerServing
        self.gramLoggingMessage = gramLoggingMessage
        self.showsGramLoggingMessageOnlyInGramsMode = showsGramLoggingMessageOnlyInGramsMode
        self.isInline = isInline
    }

    var body: some View {
        Group {
            if isInline {
                quantityControls
            } else {
                Section("Quantity") { quantityControls }
            }
        }
        .onAppear {
            normalizeQuantityModeIfNeeded()
        }
        .onChange(of: canLogByGrams) { _, canLogByGrams in
            guard !canLogByGrams else { return }
            normalizeQuantityModeIfNeeded()
        }
        .onChange(of: quantityMode) { previousMode, newMode in
            FoodQuantityState.convertAmounts(
                from: previousMode,
                to: newMode,
                servingsAmount: &servingsAmount,
                gramsAmount: &gramsAmount,
                gramsPerServing: gramsPerServing
            )
        }
        .onChange(of: servingsAmount) { _, _ in
            guard quantityMode == .servings else { return }
            FoodQuantityState.syncInactiveAmount(
                for: quantityMode,
                servingsAmount: &servingsAmount,
                gramsAmount: &gramsAmount,
                gramsPerServing: gramsPerServing
            )
        }
        .onChange(of: gramsAmount) { _, _ in
            guard quantityMode == .grams else { return }
            FoodQuantityState.syncInactiveAmount(
                for: quantityMode,
                servingsAmount: &servingsAmount,
                gramsAmount: &gramsAmount,
                gramsPerServing: gramsPerServing
            )
        }
        .onChange(of: gramsPerServing) { _, _ in
            FoodQuantityState.syncInactiveAmount(
                for: quantityMode,
                servingsAmount: &servingsAmount,
                gramsAmount: &gramsAmount,
                gramsPerServing: gramsPerServing
            )
        }
    }

    private var quantityControls: some View {
        Group {
            Picker("Mode", selection: guardedQuantityMode) {
                Text("Servings").tag(QuantityMode.servings)
                Text("Grams").tag(QuantityMode.grams)
            }
            .pickerStyle(.segmented)

            if quantityMode == .grams || !isInline {
                quantityStepper
            }

            if shouldShowGramLoggingMessage {
                Text(gramLoggingMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func normalizeQuantityModeIfNeeded() {
        if !canLogByGrams && quantityMode == .grams {
            quantityMode = .servings
        }
    }

    private var guardedQuantityMode: Binding<QuantityMode> {
        Binding(
            get: {
                canLogByGrams || quantityMode != .grams ? quantityMode : .servings
            },
            set: { newMode in
                guard canLogByGrams || newMode != .grams else { return }
                finishTyping()
                quantityMode = newMode
            }
        )
    }

    private var shouldShowGramLoggingMessage: Bool {
        guard !canLogByGrams else { return false }
        return !showsGramLoggingMessageOnlyInGramsMode || quantityMode == .grams
    }

    private var activeAmount: Double { quantityMode == .servings ? servingsAmount : gramsAmount }

    private func setActiveAmount(_ amount: Double) {
        if quantityMode == .servings {
            servingsAmount = amount
        } else {
            gramsAmount = amount
        }
    }

    /// Ends typing before a stepper or the mode picker acts, so they never work from a half-typed or invalid amount.
    @discardableResult
    private func finishTyping() -> Double {
        if let kept = typedEditor.finish(mode: quantityMode) {
            setActiveAmount(kept)
            isAmountFocused = false
            return kept
        }
        return activeAmount
    }

    private var quantityStepper: some View {
        let title = quantityMode == .servings ? "Servings" : "Grams"
        let field = QuantityAmountField(
            mode: quantityMode,
            amount: activeAmount,
            editor: $typedEditor,
            isFocused: $isAmountFocused,
            onChange: setActiveAmount
        )
        let stepper = Stepper(
            title,
            onIncrement: { step(by: 1) },
            onDecrement: { step(by: -1) }
        )
        .labelsHidden()
        return VStack(alignment: .leading, spacing: 6) {
            if dynamicTypeSize.isAccessibilitySize {
                Text(title)
                HStack(spacing: 12) {
                    field
                    stepper
                }
            } else {
                HStack(spacing: 12) {
                    Text(title)
                    Spacer(minLength: 8)
                    field
                    stepper
                }
            }
            if let issue = typedEditor.issue {
                QuantityAmountIssueText(issue: issue, mode: quantityMode)
            }
        }
    }

    private func step(by direction: Double) {
        let current = finishTyping()
        switch quantityMode {
        case .servings:
            if direction > 0 {
                servingsAmount = current < 0.25 ? 0.25 : current + 0.25
            } else if current > 0.25 {
                servingsAmount = max(0.25, current - 0.25)
            }
        case .grams:
            if direction > 0 {
                gramsAmount = current < 1 ? 1 : current + 5
            } else if current > 1 {
                gramsAmount = max(1, current - 5)
            }
        }
    }

}

enum FoodQuantityState {
    static func initialAmounts(for entry: LogEntry) -> (servings: Double, grams: Double) {
        (
            servings: initialServingsAmount(for: entry),
            grams: initialGramsAmount(for: entry)
        )
    }

    static func convertAmounts(
        from previousMode: QuantityMode,
        to newMode: QuantityMode,
        servingsAmount: inout Double,
        gramsAmount: inout Double,
        gramsPerServing: Double?
    ) {
        guard previousMode != newMode else { return }
        guard let gramsPerServing = validGramsPerServing(from: gramsPerServing) else { return }

        switch (previousMode, newMode) {
        case (.servings, .grams):
            gramsAmount = servingsAmount * gramsPerServing
        case (.grams, .servings):
            servingsAmount = gramsAmount / gramsPerServing
        case (.servings, .servings), (.grams, .grams):
            break
        }
    }

    static func syncInactiveAmount(
        for quantityMode: QuantityMode,
        servingsAmount: inout Double,
        gramsAmount: inout Double,
        gramsPerServing: Double?
    ) {
        guard let gramsPerServing = validGramsPerServing(from: gramsPerServing) else { return }

        switch quantityMode {
        case .servings:
            gramsAmount = servingsAmount * gramsPerServing
        case .grams:
            servingsAmount = gramsAmount / gramsPerServing
        }
    }

    private static func validGramsPerServing(from gramsPerServing: Double?) -> Double? {
        guard let gramsPerServing, gramsPerServing > 0 else { return nil }
        return gramsPerServing
    }

    private static func initialServingsAmount(for entry: LogEntry) -> Double {
        if entry.quantityModeKind == .servings {
            return positiveValue(entry.servingsConsumed) ?? 1
        }

        guard
            let gramsConsumed = entry.gramsConsumed,
            let gramsPerServing = validGramsPerServing(from: entry.gramsPerServing)
        else {
            return 1
        }

        return positiveValue(gramsConsumed / gramsPerServing) ?? 1
    }

    private static func initialGramsAmount(for entry: LogEntry) -> Double {
        if entry.quantityModeKind == .grams {
            return positiveValue(entry.gramsConsumed) ?? 1
        }

        guard
            let servingsConsumed = entry.servingsConsumed,
            let gramsPerServing = validGramsPerServing(from: entry.gramsPerServing)
        else {
            return positiveValue(entry.gramsPerServing) ?? 100
        }

        return positiveValue(servingsConsumed * gramsPerServing) ?? 100
    }

    private static func positiveValue(_ value: Double?) -> Double? {
        guard let value, value > 0 else { return nil }
        return value
    }
}
