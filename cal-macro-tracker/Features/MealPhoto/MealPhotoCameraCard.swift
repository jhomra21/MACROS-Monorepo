import SwiftData
import SwiftUI

enum MealPhotoPickerTarget: Identifiable {
    case replace(UUID)
    case add

    var id: String {
        switch self {
        case let .replace(id): id.uuidString
        case .add: "add"
        }
    }
}

/// The meal photo result inside the camera's result card: a compact summary that expands in place into the per-food editor.
struct MealPhotoCameraCard: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(SharingSyncService.self) private var sharingSyncService

    @Bindable var session: MealPhotoSession
    @Binding var isExpanded: Bool
    let loggingDay: CalendarDay?
    let maxCompactHeight: CGFloat
    let expandedHeight: CGFloat
    let onPickFood: (MealPhotoPickerTarget) -> Void
    let onFoodLogged: () -> Void
    let onLogFailed: (String) -> Void

    @Namespace private var morph
    @State private var summaryHeight: CGFloat = 0
    @State private var actionRowHeight: CGFloat = 0
    @State private var isOilPromptPresented = false
    @State private var fatOnOffer: [MealPhotoItem] = []
    @State private var fatRowToReveal: UUID?
    @State private var logFeedbackToken = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var focusedItemID: UUID?

    private var matcher: MealPhotoMatcher { MealPhotoMatcher(modelContext: modelContext) }

    private var total: LoggedFoodNutrients {
        session.items.reduce(into: .zero) { total, item in
            let nutrients = item.nutrients
            total.calories += nutrients.calories
            total.protein += nutrients.protein
            total.carbs += nutrients.carbs
            total.fat += nutrients.fat
        }
    }

    private var foodNames: String {
        let names = session.items.compactMap { item -> String? in
            guard !item.isUneditedFatEstimate else { return nil }
            return item.mealNameComponent ?? item.food?.name
        }
        return names.isEmpty ? "No foods yet" : names.formatted(.list(type: .and, width: .narrow))
    }

    private var fatSummary: String? {
        let fats = session.items.compactMap { item -> (String, Double)? in
            guard item.isUneditedFatEstimate, case let .estimatedFat(kind, teaspoons) = item.origin else { return nil }
            return (kind.summaryName, teaspoons)
        }
        guard !fats.isEmpty else { return nil }
        return "Includes about "
            + fats.map { "\($0.1.roundedForDisplay) tsp \($0.0) (estimate)" }
            .formatted(.list(type: .and, width: .narrow))
    }

    private var oilPromptMessage: String {
        let amounts = fatOnOffer.compactMap { item -> String? in
            guard case let .estimatedFat(kind, teaspoons) = item.origin else { return nil }
            return "\(teaspoons.roundedForDisplay) tsp \(kind.summaryName)"
        }
        let addition =
            amounts.isEmpty ? "a tablespoon of olive oil" : "about \(amounts.formatted(.list(type: .and)))"
        return "Cooking fat is hard to see in a photo. Yes adds \(addition) you can edit."
    }

    var body: some View {
        Group {
            if isExpanded { expanded } else { compact }
        }
        .alert("Did you add oil, butter or dressing?", isPresented: $isOilPromptPresented) {
            Button("Yes") {
                session.addFat(fatOnOffer)
                fatRowToReveal = fatOnOffer.first?.id
                isExpanded = true
            }
            Button("No") {
                session.declineFat(.no)
                logMeal()
            }
            Button("Skip") {
                session.declineFat(.skipped)
                logMeal()
            }
        } message: {
            Text(oilPromptMessage)
        }
        .sensoryFeedback(.success, trigger: logFeedbackToken)
        .onChange(of: isExpanded) { _, expanded in
            if !expanded { focusedItemID = nil }
        }
    }

    // MARK: Compact

    private var compact: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Only the summary scrolls, so Log Meal stays reachable at the largest text sizes.
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Button {
                        isExpanded = true
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(session.items.count >= 2 ? session.effectiveMealName : foodNames)
                                .font(.headline)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .matchedGeometryEffect(id: "title", in: morph)
                            MealPhotoNutritionRow(nutrients: total)
                            if session.items.count >= 2 {
                                Text(foodNames)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                if let fatSummary {
                                    Text(fatSummary)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Review and edit foods")
                    .accessibilityIdentifier("meal-photo-summary")
                    if !session.canLog {
                        Text("Edit foods to choose an amount for each item.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    if session.items.count >= 2 {
                        Toggle("Save to Meals", isOn: $session.saveToMeals)
                    }
                }
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    summaryHeight = $0
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(summaryHeight, max(0, maxCompactHeight - actionRowHeight - 44)))
            actionRow
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    actionRowHeight = $0
                }
        }
        .padding(16)
    }

    private var actionRow: some View {
        let edit = Button("Edit foods") { isExpanded = true }
            .buttonStyle(.glass)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                edit.fixedSize(horizontal: true, vertical: false)
                logButton
            }
            VStack(spacing: 12) {
                logButton
                edit.frame(maxWidth: .infinity)
            }
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        // Both actions stay on screen at the largest text sizes; their accessible names are unchanged.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var logButton: some View {
        // The card's primary foreground would turn the label black on the accent fill in light mode.
        Button(action: requestLog) { Text("Log Meal").frame(maxWidth: .infinity).foregroundStyle(.white) }
            .buttonStyle(.glassProminent)
            .disabled(!session.canLog)
    }

    // MARK: Expanded

    private var expanded: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in
                editor
                    .onChange(of: focusedItemID) { _, id in
                        guard let id else { return }
                        withAnimation { proxy.scrollTo(MealPhotoItemSection.amountRowID(id), anchor: .center) }
                    }
                    // `initial` covers Yes from the compact card, where this editor is only now being created.
                    .onChange(of: fatRowToReveal, initial: true) { _, id in
                        guard let id else { return }
                        proxy.scrollTo(MealPhotoItemSection.titleRowID(id), anchor: .top)
                        fatRowToReveal = nil
                    }
            }
            // Done in the header is the only action while typing, so the button never sits above the keyboard.
            if focusedItemID == nil {
                logButton
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(16)
            }
        }
        .frame(height: expandedHeight)
    }

    private var header: some View {
        HStack {
            Text("Your meal")
                .font(.headline)
                .matchedGeometryEffect(id: "title", in: morph)
            Spacer()
            if focusedItemID != nil {
                Button("Done") { focusedItemID = nil }
                    .bold()
            } else {
                Button("Less") { isExpanded = false }
                    .accessibilityLabel("Show less")
            }
        }
        .buttonStyle(.glass)
        // The list needs the room at the largest text sizes; the header and Log Meal keep a fixed ceiling.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // Not LabeledContent: it merges the label into the field's tap target, and a centre tap misses.
    private var mealNameRow: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout =
            isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            // The field already reads as "Meal name".
            Text("Name").accessibilityHidden(true)
            TextField("Meal name", text: $session.mealNameText, prompt: Text(session.mealNamePrompt))
                .multilineTextAlignment(isStacked ? .leading : .trailing)
                .accessibilityLabel("Meal name")
        }
    }

    private var editor: some View {
        List {
            if session.items.count >= 2 {
                Section {
                    mealNameRow
                }
                .listRowBackground(PlatformColors.cameraCardRowBackground)
            }
            ForEach($session.items) { $item in
                let id = item.id
                MealPhotoItemSection(
                    item: $item,
                    amountFocus: $focusedItemID,
                    onChangeFood: { onPickFood(.replace(id)) },
                    onRemove: { session.items.removeAll { $0.id == id } }
                )
            }
            Section {
                Button("Add Food", systemImage: "plus") { onPickFood(.add) }
            }
            .listRowBackground(PlatformColors.cameraCardRowBackground)
            if session.items.count >= 2 {
                Section {
                    Toggle("Save to Meals", isOn: $session.saveToMeals)
                } footer: {
                    Text("Find it in Add Food under Meals.")
                }
                .listRowBackground(PlatformColors.cameraCardRowBackground)
            }
            Section {
                MealPhotoNutritionRow(nutrients: total)
                    .accessibilityIdentifier("meal-photo-total")
            } header: {
                Text("Total")
            } footer: {
                Text(footer)
            }
            .listRowBackground(PlatformColors.cameraCardRowBackground)
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private var footer: String {
        if !session.canLog { return "Choose a food and an amount for each item to continue. Remove anything that isn't on your plate." }
        return "Check each food and amount. Calories come from the matched food, not from the photo."
    }

    // MARK: Logging

    private func requestLog() {
        if session.hiddenFatAnswer == nil {
            fatOnOffer = session.fatItemsToAdd(matcher: matcher)
            isOilPromptPresented = true
        } else {
            logMeal()
        }
    }

    private func logMeal() {
        let repository = LogEntryRepository(
            modelContext: modelContext, onDailyTotalsChanged: sharingSyncService.syncAfterDailyTotalsChange)
        do {
            try session.log(using: repository, at: loggingDay?.date(matchingTimeOf: .now) ?? .now)
            logFeedbackToken += 1
            onFoodLogged()
        } catch {
            onLogFailed(error.localizedDescription)
        }
    }
}

/// Covers the frozen photo while it is checked on the phone and then estimated, so the camera never goes blank.
struct MealPhotoLoadingOverlay: View {
    /// False while only the phone is looking at the photo: the text must not suggest it has been sent.
    let isEstimating: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweeping = false

    var body: some View {
        ZStack {
            if !reduceMotion { shimmer }
            VStack(spacing: 12) {
                ProgressView()
                    .controlSize(.large)
                // The hidden longer text sizes the card, so it keeps one size when the message changes.
                Text(Self.estimatingMessage + "…")
                    .hidden()
                    .overlay { Text(message + "…") }
                    .font(.headline)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .padding(24)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(message)
    }

    private static let estimatingMessage = "Finding foods in your photo"
    private var message: String { isEstimating ? Self.estimatingMessage : "Reading photo" }

    // A single state-driven sweep; it stops when the overlay leaves the hierarchy.
    private var shimmer: some View {
        GeometryReader { proxy in
            LinearGradient(
                colors: [.clear, .white.opacity(0.18), .clear], startPoint: .leading, endPoint: .trailing
            )
            .frame(width: proxy.size.width * 0.6)
            .offset(x: sweeping ? proxy.size.width : -proxy.size.width * 0.6)
            .onAppear {
                withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) { sweeping = true }
            }
        }
        .allowsHitTesting(false)
    }
}
