import SwiftUI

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
    var gramsAmount: Double? = nil
    var headerTrailingInset: CGFloat = 0

    var body: some View {
        Group {
            switch content {
            case let .message(message):
                status(message)
            case let .packagedSearch(title, results):
                packagedSearch(title, results: results)
            case let .remoteFood(_, _, result, draft, servings, logged):
                selectedRemoteFood(result, draft: draft, servings: servings, logged: logged)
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
        .id(content.transitionKind)
        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(.blurReplace))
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
            Text(title).frame(maxWidth: .infinity)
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
        let totals = NutritionSnapshot(
            calories: draft.caloriesPerServing * servings,
            protein: draft.proteinPerServing * servings,
            fat: draft.fatPerServing * servings,
            carbs: draft.carbsPerServing * servings
        )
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
                    .padding(.bottom, 16)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if dynamicTypeSize.isAccessibilitySize == false {
                    macroRing(totals)
                }
                VStack(alignment: .leading, spacing: 6) {
                    foodTitle(draft, isLabel: isLabel)
                    if isLabel == false, let brand = FoodBrandDisplay.format(draft.brand) {
                        Text(brand).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.trailing, headerTrailingInset)
            let layout =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                Text("\(totals.calories.roundedForDisplay) kcal")
                    .font(.headline.weight(.semibold))
                Group {
                    Text("P \(totals.protein.roundedForDisplay)")
                    Text("C \(totals.carbs.roundedForDisplay)")
                    Text("F \(totals.fat.roundedForDisplay)")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .monospacedDigit()
            .fixedSize(horizontal: true, vertical: true)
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
            let layout =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout())
            layout {
                HStack {
                    Text("Servings")
                    Spacer()
                    Text(servings.formatted(.number.precision(.fractionLength(0...2))))
                        .monospacedDigit()
                        .fixedSize()
                }
                Stepper("Servings", value: Binding(get: { servings }, set: onChangeServings), in: 0.25...20, step: 0.25)
                    .labelsHidden()
            }
            if let subtitle = servingDescription(draft, servings: 1) {
                Text("\(subtitle) each")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let grams = draft.gramsPerServing {
                    Text("\((grams * servings).roundedForDisplay) g total")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .fixedSize()
                }
            }
        }
    }

    private func actionRow(_ draft: FoodDraft, servings: Double, isLabel: Bool) -> some View {
        let canLog = draft.loggingAction(initialDraft: draft, quantityMode: .servings, quantityAmount: servings).canLog
        let details = Button(isLabel ? "Edit details" : "Details", action: onDetails)
            .buttonStyle(.glass)
        let log = Button(action: onLog) { Text("Log").frame(maxWidth: .infinity) }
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

    private func packagedSearch(_ title: String, results: [RemoteSearchResult]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(dynamicTypeSize.isAccessibilitySize ? "Looks like \(results.first?.brand ?? "a packaged product")" : title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 3)
                .minimumScaleFactor(0.75)
            ForEach(results) { result in
                Button {
                    onSelectRemote(result)
                } label: {
                    if reduceMotion {
                        RemoteFoodRow(result: result)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        RemoteFoodRow(result: result)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .matchedGeometryEffect(id: result.id, in: resultNamespace)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("packaged-search-result-\(result.id)")
            }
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
        }
    }

    @Namespace private var resultNamespace

    private func selectedRemoteFood(
        _ result: RemoteSearchResult,
        draft: FoodDraft,
        servings: Double,
        logged: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: onResults) {
                Label("Results", systemImage: "chevron.backward")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("packaged-search-back")
            if reduceMotion {
                foodPanel(
                    draft,
                    servings: servings,
                    logged: logged,
                    isLabel: false,
                    showsActionButtons: false,
                    notes: result.reviewNotes,
                    missingNutrients: result.requiredReviewNutrients
                )
                .transition(.opacity)
            } else {
                foodPanel(
                    draft,
                    servings: servings,
                    logged: logged,
                    isLabel: false,
                    showsActionButtons: false,
                    notes: result.reviewNotes,
                    missingNutrients: result.requiredReviewNutrients
                )
                .matchedGeometryEffect(id: result.id, in: resultNamespace, isSource: false)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
