import SwiftUI

/// The packaged results morph runs in two steps so two states never draw over each other: the content that is about to leave fades out first,
/// then one spring swaps the content and grows or shrinks the row.
enum PackagedMorph {
    static let exitFade = Animation.easeOut(duration: 0.1)

    /// Content that arrives with the spring fades in after the rows have moved out of its way.
    static let enterFade = Animation.easeIn(duration: 0.18).delay(0.16)
    static let enter = AnyTransition.asymmetric(insertion: .opacity.animation(enterFade), removal: .opacity)

    /// What fades during the first step: everything but the tapped result, or the selected row's detail.
    enum Exit: Equatable {
        case keeping(String)
        case detail
    }
}

struct FoodCameraResultPanel: View {
    enum Content: Equatable {
        case message(String)
        case hint(String)
        case packagedSearch(String, [RemoteSearchResult])
        case remoteFood(
            String,
            [RemoteSearchResult],
            RemoteSearchResult,
            FoodDraft,
            servings: Double,
            logged: Bool
        )
        case barcode(FoodDraft, servings: Double, logged: Bool)
        case label(
            FoodDraft,
            notes: [String],
            missingNutrients: [RequiredNutritionReviewNutrient],
            servings: Double,
            logged: Bool
        )
        /// The meal photo result; its foods live in the camera's `MealPhotoSession` and render in `MealPhotoCameraCard`.
        case meal
        case error(String)

        enum Kind: Hashable {
            case message, hint, packagedSearch, remoteFood, remoteFoodLogged, barcode, barcodeLogged, label, labelLogged, meal, error
        }

        /// Packaged results and a selected match morph into each other in place, so they share one panel identity.
        var transitionKind: Kind { kind == .packagedSearch ? .remoteFood : kind }

        var kind: Kind {
            switch self {
            case .message: .message
            case .hint: .hint
            case .packagedSearch: .packagedSearch
            case .remoteFood(_, _, _, _, _, let logged): logged ? .remoteFoodLogged : .remoteFood
            case .barcode(_, _, let logged): logged ? .barcodeLogged : .barcode
            case .label(_, _, _, _, let logged): logged ? .labelLogged : .label
            case .meal: .meal
            case .error: .error
            }
        }
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .footnote) private var servingFootnoteHeight: CGFloat = 18
    /// Drops the ring from the headline's line top to its cap height, measured on the 44 pt ring at the default size.
    @ScaledMetric(relativeTo: .headline) private var ringCapInset: CGFloat = 6
    @State private var typedServings = QuantityTypedEditor()
    @FocusState private var isServingsFocused: Bool

    let content: Content
    let goals: MacroGoalsSnapshot
    let onChangeServings: (Double) -> Void
    let onChangeName: (String) -> Void
    let onLog: () -> Void
    let onDetails: () -> Void
    let onManual: () -> Void
    let onSearch: () -> Void
    var onSelectRemote: (RemoteSearchResult) -> Void = { _ in }
    var onResults: () -> Void = {}
    var onScanAgain: () -> Void = {}
    var showSettings: Bool = false
    var onSettings: () -> Void = {}
    var showsMealPhotoPaywallOffer = false
    var onMealPhotoPaywall: () -> Void = {}
    var showsActions = true
    var showsServings = true
    var showsActionButtons = true
    /// The compact footer sits right below this content, so its servings row leaves out the gap that buttons inside the panel would need.
    var footerFollows = false
    var gramsAmount: Double? = nil
    var headerTrailingInset: CGFloat = 0
    var packagedExit: PackagedMorph.Exit? = nil

    var body: some View {
        Group {
            switch content {
            case let .message(message):
                status(message)
            case .packagedSearch, .remoteFood:
                // One branch for both states: separate branches would crossfade as two whole views.
                packagedPanel(content)
            case let .hint(message):
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: "viewfinder").foregroundStyle(.secondary)
                    Text(message).font(.subheadline)
                }
            case let .barcode(draft, servings, logged):
                foodPanel(
                    draft,
                    servings: servings,
                    logged: logged,
                    isLabel: false,
                    showsActionButtons: self.showsActionButtons
                )
            case let .label(draft, notes, missingNutrients, servings, logged):
                foodPanel(
                    draft,
                    servings: servings,
                    logged: logged,
                    isLabel: true,
                    showsActionButtons: self.showsActionButtons,
                    notes: notes,
                    missingNutrients: missingNutrients
                )
            case let .error(message):
                errorPanel(message)
            case .meal:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }

    private func status(_ message: String) -> some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(message).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func wideButton(_ title: LocalizedStringKey, prominent: Bool = true, action: @escaping () -> Void)
        -> some View
    {
        let button = Button(action: action) {
            Text(title).frame(maxWidth: .infinity).foregroundStyle(prominent ? .white : .primary)
        }
        return Group {
            if prominent {
                button.buttonStyle(.glassProminent)
            } else {
                button.buttonStyle(.glass)
            }
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
    }

    @ViewBuilder
    private func foodPanel(
        _ draft: FoodDraft,
        servings: Double,
        logged: Bool,
        isLabel: Bool,
        showsActions: Bool = true,
        showsActionButtons: Bool = true,
        notes: [String] = [],
        missingNutrients: [RequiredNutritionReviewNutrient] = []
    ) -> some View {
        let totals = Self.totals(draft, servings: servings)
        if logged {
            VStack(alignment: .leading, spacing: 4) {
                Label {
                    Text("Logged")
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
                .font(.headline)
                Text(draft.name).foregroundStyle(.secondary)
                let quantity = "\(servings.roundedForDisplay) \(servings == 1 ? "serving" : "servings")"
                let summary =
                    ([quantity, servingDescription(draft, servings: servings)].compactMap { $0 }
                    + ["\(totals.calories.roundedForDisplay) kcal"]).joined(separator: " · ")
                Text(summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                foodNutritionRow(draft, isLabel: isLabel, totals: totals)
                    .accessibilityElement(children: isLabel ? .contain : .combine)
                    .padding(.bottom, 14)
                ForEach(Array((showsActions ? notes : []).enumerated()), id: \.offset) { _, note in
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                }
                Divider()
                    .padding(.top, notes.isEmpty ? 0 : 6)
                    .padding(.bottom, 12)
                if showsServings {
                    Group {
                        if let gramsAmount {
                            LabeledContent("Grams", value: "\(gramsAmount.formatted(.number.precision(.fractionLength(0...2)))) g")
                        } else {
                            servingsRow(draft, servings: servings)
                        }
                    }
                    .padding(.bottom, footerFollows && missingNutrients.isEmpty ? 0 : 16)
                }
                if showsActions, missingNutrients.isEmpty == false {
                    Label(
                        NutritionLabelParser.reviewRequiredNutrientsMessage(missingNutrients),
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.footnote).foregroundStyle(.orange)
                }
                if showsActions && showsActionButtons { actionButtons }
            }
        }
    }

    private static func totals(_ draft: FoodDraft, servings: Double) -> NutritionSnapshot {
        NutritionSnapshot(
            calories: draft.caloriesPerServing * servings,
            protein: draft.proteinPerServing * servings,
            fat: draft.fatPerServing * servings,
            carbs: draft.carbsPerServing * servings
        )
    }

    @ViewBuilder
    var actionButtons: some View {
        switch content {
        case let .barcode(draft, servings, false):
            actionRow(draft, servings: servings, isLabel: false)
        case let .label(draft, _, missing, servings, false):
            if missing.isEmpty {
                actionRow(draft, servings: servings, isLabel: true)
            } else {
                wideButton("Edit details", action: onDetails)
            }
        default:
            EmptyView()
        }
    }

    private func macroRing(_ totals: NutritionSnapshot) -> some View {
        MacroRingSetView(
            totals: totals,
            goals: goals,
            ringDiameter: 44,
            centerValueFontSize: nil,
            minimumLineWidth: 3.5,
            showsGoalSubtitle: false
        )
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func foodNutritionRow(
        _ draft: FoodDraft,
        isLabel: Bool,
        totals: NutritionSnapshot
    ) -> some View {
        nutritionHeader(draft, isLabel: isLabel, totals: totals)
    }

    @ViewBuilder
    private func nutritionHeader(
        _ draft: FoodDraft,
        isLabel: Bool,
        totals: NutritionSnapshot,
        showsNutrition: Bool = true
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                foodTitle(draft, isLabel: isLabel)
                if let brand = FoodBrandDisplay.format(draft.brand) {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if showsNutrition {
                    Text("\(totals.calories.roundedForDisplay) kcal")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                    VStack(alignment: .leading, spacing: 6) {
                        Text("P \(totals.protein.roundedForDisplay)")
                        Text("C \(totals.carbs.roundedForDisplay)")
                        Text("F \(totals.fat.roundedForDisplay)")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                }
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                macroRing(totals)
                    .padding(.top, ringCapInset)
                VStack(alignment: .leading, spacing: 4) {
                    // A multi-line TextField reports its last line's baseline, so editable names align on the top edge.
                    HStack(alignment: isLabel && showsActions ? .top : .firstTextBaseline, spacing: 8) {
                        foodTitle(draft, isLabel: isLabel)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if showsNutrition {
                            Text("\(totals.calories.roundedForDisplay) kcal")
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .fixedSize()
                                .padding(.top, isLabel && showsActions ? 2 : 0)
                        }
                    }
                    if let brand = FoodBrandDisplay.format(draft.brand) {
                        Text(brand)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if showsNutrition {
                        HStack(spacing: 12) {
                            Text("P \(totals.protein.roundedForDisplay)")
                            Text("C \(totals.carbs.roundedForDisplay)")
                            Text("F \(totals.fat.roundedForDisplay)")
                        }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    }
                }
            }
            .padding(.trailing, headerTrailingInset)
        }
    }

    @ViewBuilder
    private func foodTitle(_ draft: FoodDraft, isLabel: Bool) -> some View {
        if isLabel && showsActions {
            TextField("Food name", text: Binding(get: { draft.name }, set: onChangeName), axis: .vertical)
                .font(.headline)
                .lineLimit(2)
                .submitLabel(.done)
        } else {
            Text(draft.name)
                .font(.headline)
                .lineLimit(2)
        }
    }

    private func servingDescription(_ draft: FoodDraft, servings: Double) -> String? {
        let cleaned = draft.servingDescription.replacingOccurrences(
            of: #"^\s*serving\s*size\b[:\s-]*"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )
        let description =
            cleaned.isEmpty || cleaned == FoodDraft.defaultServingDescription ? nil : cleaned
        let grams = draft.gramsPerServing
        let oneServing: String?
        switch (description, grams) {
        case let (description?, grams?):
            let embedded = NutritionLabelParser.firstMatch(
                in: description,
                pattern: "\\b\(NutritionLabelParser.capturedNumberPattern)\\s*g\\b"
            )
            let includesGrams = embedded.map { abs($0 - grams) < 0.05 } ?? false
            oneServing = includesGrams ? description : "\(description) (\(grams.roundedForDisplay) g)"
        case let (nil, grams?):
            oneServing = "\(grams.roundedForDisplay) g"
        case let (description?, nil):
            oneServing = description
        case (nil, nil):
            oneServing = nil
        }
        guard let oneServing else { return nil }
        guard servings != 1 else { return oneServing }
        let each = "\(oneServing) each"
        guard let grams else { return each }
        return "\(each) · \((grams * servings).roundedForDisplay) g total"
    }

    private func servingsRow(_ draft: FoodDraft, servings: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            let field = QuantityAmountField(
                mode: .servings,
                amount: servings,
                editor: $typedServings,
                isFocused: $isServingsFocused,
                onChange: onChangeServings,
                minHeight: 32
            )
            let stepper = Stepper(
                "Servings",
                onIncrement: { stepServings(from: finishTypingServings(servings), by: 0.25) },
                onDecrement: { stepServings(from: finishTypingServings(servings), by: -0.25) }
            )
            .labelsHidden()
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Servings")
                    HStack(spacing: 12) {
                        field
                        stepper
                    }
                }
            } else {
                HStack(spacing: 12) {
                    Text("Servings")
                    Spacer(minLength: 8)
                    field
                    stepper
                }
            }
            if let issue = typedServings.issue {
                QuantityAmountIssueText(issue: issue, mode: .servings)
            }
            let serving = servingDescription(draft, servings: 1).map { "\($0) each" }
            let total = draft.gramsPerServing.map { "\(($0 * servings).roundedForDisplay) g total" }
            if serving != nil || total != nil {
                HStack(spacing: 0) {
                    if let serving {
                        Text(serving)
                    }
                    if serving != nil && total != nil {
                        Text(" · ")
                    }
                    if let total {
                        Text(total)
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(height: servingFootnoteHeight, alignment: .leading)
            }
        }
    }

    private func finishTypingServings(_ servings: Double) -> Double {
        guard let kept = typedServings.finish(mode: .servings) else { return servings }
        isServingsFocused = false
        onChangeServings(kept)
        return kept
    }

    /// The card's stepper runs from 0.25 to 20, but a typed amount may sit above that; stepping then moves it by 0.25 without jumping back.
    private func stepServings(from current: Double, by delta: Double) {
        if delta > 0 {
            guard current < 20 else { return }
            onChangeServings(min(20, current + delta))
        } else {
            guard current > 0.25 else { return }
            onChangeServings(max(0.25, current + delta))
        }
    }

    private func actionRow(_ draft: FoodDraft, servings: Double, isLabel: Bool) -> some View {
        let canLog = draft.loggingAction(initialDraft: draft, quantityMode: .servings, quantityAmount: servings).canLog
        let details = Button(isLabel ? "Edit details" : "Details", action: onDetails)
            .buttonStyle(.glass)
        let log = Button(action: onLog) { Text("Log").frame(maxWidth: .infinity).foregroundStyle(.white) }
            .buttonStyle(.glassProminent)
            .disabled(isLabel && canLog == false)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                details.fixedSize(horizontal: true, vertical: false)
                log
            }
            VStack(spacing: 12) {
                log
                details.frame(maxWidth: .infinity)
            }
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
    }

    private func errorPanel(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(message).font(.subheadline)
            if showSettings {
                wideButton("Open Settings", action: onSettings)
            }
            if showsMealPhotoPaywallOffer {
                wideButton("Meal Photo with Pro", prominent: false, action: onMealPhotoPaywall)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    wideButton("Search", prominent: false, action: onSearch)
                    wideButton("Enter manually", prominent: false, action: onManual)
                }
                VStack(spacing: 12) {
                    wideButton("Search", prominent: false, action: onSearch)
                    wideButton("Enter manually", prominent: false, action: onManual)
                }
            }
            Text("Or scan a barcode or nutrition label with the camera.").font(.footnote).foregroundStyle(.secondary)
        }
    }

    private struct SelectedRemote {
        let result: RemoteSearchResult
        let draft: FoodDraft
        let servings: Double
        let logged: Bool
    }

    /// One call for both states: separate view-builder branches would give the list two identities and crossfade it as a whole.
    private func packagedPanel(_ content: Content) -> some View {
        let title: String
        let results: [RemoteSearchResult]
        let selected: SelectedRemote?
        switch content {
        case let .packagedSearch(searchTitle, searchResults):
            (title, results, selected) = (searchTitle, searchResults, nil)
        case let .remoteFood(searchTitle, searchResults, result, draft, servings, logged):
            (title, results) = (searchTitle, searchResults)
            selected = SelectedRemote(result: result, draft: draft, servings: servings, logged: logged)
        default:
            (title, results, selected) = ("", [], nil)
        }
        return packagedList(title, results: results, selected: selected)
    }

    private func packagedList(_ title: String, results: [RemoteSearchResult], selected: SelectedRemote?) -> some View {
        let isSelected = selected != nil
        let keptID: String? = if case let .keeping(id) = packagedExit { id } else { nil }
        let showsBack = isSelected && packagedExit != .detail
        return VStack(alignment: .leading, spacing: 12) {
            // Both lines swap by opacity; the hidden title gives up its height once a result is selected, so only the back button is left.
            ZStack(alignment: .topLeading) {
                Text(dynamicTypeSize.isAccessibilitySize ? "Looks like \(results.first?.brand ?? "a packaged product")" : title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .frame(maxHeight: isSelected ? 0 : nil, alignment: .top)
                    .opacity(isSelected || keptID != nil ? 0 : 1)
                    .accessibilityHidden(isSelected)
                Button(action: onResults) {
                    Label("Results", systemImage: "chevron.backward")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.plain)
                .opacity(showsBack ? 1 : 0)
                .allowsHitTesting(showsBack)
                .accessibilityHidden(!isSelected)
                .accessibilityIdentifier("packaged-search-back")
            }
            // One view per result keeps its identity through selection: the others leave, the chosen row grows in place.
            ForEach(results.filter { selected == nil || selected?.result.id == $0.id }) { result in
                packagedCell(result, selected: selected)
                    .id(result.id)
                    .opacity(keptID == nil || keptID == result.id ? 1 : 0)
                    .transition(PackagedMorph.enter)
            }
            if !isSelected {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        wideButton("Scan barcode or label", prominent: false, action: onScanAgain)
                        wideButton("Enter manually", prominent: false, action: onManual)
                    }
                    VStack(spacing: 12) {
                        wideButton("Scan barcode or label", prominent: false, action: onScanAgain)
                        wideButton("Enter manually", prominent: false, action: onManual)
                    }
                }
                .opacity(keptID == nil ? 1 : 0)
                .transition(PackagedMorph.enter)
            }
        }
    }

    @ViewBuilder
    private func packagedCell(_ result: RemoteSearchResult, selected: SelectedRemote?) -> some View {
        if let selected, selected.logged {
            foodPanel(selected.draft, servings: selected.servings, logged: true, isLabel: false)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                packagedHeader(result, selected: selected)
                if let selected {
                    packagedDetail(selected)
                }
            }
            .padding(selected == nil ? 12 : 0)
            .modifier(PackagedRowSurface(isTappable: selected == nil))
            .contentShape(.rect(cornerRadius: selected == nil ? 16 : 0))
            .onTapGesture { if selected == nil { onSelectRemote(result) } }
        }
    }

    @ViewBuilder
    private func packagedHeader(_ result: RemoteSearchResult, selected: SelectedRemote?) -> some View {
        if let selected {
            nutritionHeader(
                selected.draft,
                isLabel: false,
                totals: Self.totals(selected.draft, servings: selected.servings),
                showsNutrition: selected.result.nutritionPreview != nil
            )
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("packaged-search-selected")
        } else {
            let isAccessibility = dynamicTypeSize.isAccessibilitySize
            let name = result.name
            // Rows that share a truncated name must still differ, so the list adds the serving to the brand.
            let secondary = [
                FoodBrandDisplay.format(result.brand),
                Self.rowServing(result.servingDescription)
            ]
            .compactMap { $0 }.joined(separator: " · ")
            let calories = result.nutritionPreview?.calories
            let hasNutrition = result.nutritionPreview != nil
            let layout =
                isAccessibility
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                HStack(spacing: 12) {
                    if !isAccessibility {
                        FoodThumbnailView(imageKey: result.imageKey, name: result.name)
                            .transition(PackagedMorph.enter)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.headline)
                            .lineLimit(isAccessibility ? nil : 2)
                            .multilineTextAlignment(.leading)
                            // Cross-fading a re-wrapped name draws its old and new lines over each other.
                            .contentTransition(.identity)
                        if !secondary.isEmpty {
                            Text(secondary)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(isAccessibility ? nil : 2)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 8) {
                    if let calories, hasNutrition {
                        Text("\(calories.roundedForDisplay) kcal")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .fixedSize()
                    } else {
                        Text("Add nutrition")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("packaged-search-result-\(result.id)")
        }
    }

    private static func rowServing(_ description: String) -> String? {
        let trimmed = description.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == FoodDraft.defaultServingDescription ? nil : trimmed
    }

    private func packagedDetail(_ selected: SelectedRemote) -> some View {
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(selected.result.reviewNotes.enumerated()), id: \.offset) { _, note in
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }
            Divider()
                .padding(.vertical, 12)
            if showsServings {
                Group {
                    if let gramsAmount {
                        LabeledContent("Grams", value: "\(gramsAmount.formatted(.number.precision(.fractionLength(0...2)))) g")
                    } else {
                        servingsRow(selected.draft, servings: selected.servings)
                    }
                }
            }
            if !selected.result.requiredReviewNutrients.isEmpty {
                Label(
                    NutritionLabelParser.reviewRequiredNutrientsMessage(selected.result.requiredReviewNutrients),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.footnote).foregroundStyle(.orange)
                .padding(.top, 12)
            }
        }
        .opacity(packagedExit == .detail ? 0 : 1)
        // A short drop rather than a full move from the row's top edge, which would slide the detail over the header.
        .transition(
            reduceMotion
                ? .opacity
                : .asymmetric(insertion: .opacity.combined(with: .offset(y: -12)).animation(PackagedMorph.enterFade), removal: .opacity))
    }
}

/// A result row: a filled surface that darkens while pressed, so the list reads as tappable rows rather than static text.
private struct PackagedRowSurface: ViewModifier {
    let isTappable: Bool
    @State private var isPressed = false

    func body(content: Content) -> some View {
        if isTappable {
            content
                .background(isPressed ? AnyShapeStyle(.fill.secondary) : AnyShapeStyle(.fill.tertiary), in: .rect(cornerRadius: 16))
                .clipShape(.rect(cornerRadius: 16))
                // Never completes, so it only reports the press; the tap gesture still selects the row.
                .onLongPressGesture(minimumDuration: .infinity, maximumDistance: 24, pressing: { isPressed = $0 }, perform: {})
        } else {
            content
        }
    }
}
