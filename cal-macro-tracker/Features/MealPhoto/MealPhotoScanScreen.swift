import SwiftData
import SwiftUI
import UIKit

/// Review step for a meal photo: confirm foods and amounts, answer the oil question, then log through the normal path.
struct MealPhotoScanScreen: View {
    private enum PickerTarget: Identifiable {
        case replace(UUID)
        case add

        var id: String {
            switch self {
            case let .replace(id): id.uuidString
            case .add: "add"
            }
        }
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Environment(AppEntitlements.self) private var entitlements
    @Environment(SharingSyncService.self) private var sharingSyncService
    @AppStorage(AppStorageKeys.mealPhotoTrialScansUsed) private var trialScansUsed = 0

    let capture: MealPhotoCapture
    let loggingDay: CalendarDay?
    let onFoodLogged: () -> Void
    let onScanSucceeded: () -> Void
    let onScanUnavailable: (MealPhotoMessage, UIImage) async -> Void

    @State private var session = MealPhotoSession()
    @State private var pickerTarget: PickerTarget?
    @State private var isOilPromptPresented = false
    @State private var errorMessage: String?
    @State private var logFeedbackToken = 0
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

    var body: some View {
        content
            .navigationTitle("Scan a Meal")
            .inlineNavigationTitle()
            .task {
                await session.scan(capture.image, matcher: matcher) {
                    trialScansUsed = MealPhotoTrial.used(afterSuccessfulScan: trialScansUsed, hasPro: entitlements.hasPro)
                    onScanSucceeded()
                }
                if case let .message(message) = session.phase {
                    await onScanUnavailable(message, capture.image)
                }
            }
            .onDisappear { session.finish() }
            .errorBanner(message: $errorMessage)
            .sensoryFeedback(.success, trigger: logFeedbackToken)
    }

    @ViewBuilder
    private var content: some View {
        switch session.phase {
        case .estimating:
            ProgressView("Looking at your meal…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("meal-photo-analyzing")
        case .message:
            EmptyView()
        case .review:
            review
        }
    }

    private var review: some View {
        ScrollViewReader { proxy in
            reviewList
                .onChange(of: focusedItemID) { _, id in
                    guard let id else { return }
                    withAnimation { proxy.scrollTo(MealPhotoItemSection.amountRowID(id), anchor: .center) }
                }
        }
    }

    private var reviewList: some View {
        List {
            ForEach($session.items) { $item in
                let id = item.id
                MealPhotoItemSection(
                    item: $item,
                    amountFocus: $focusedItemID,
                    onChangeFood: { pickerTarget = .replace(id) },
                    onRemove: { remove(id) }
                )
            }
            Section {
                Button("Add Food", systemImage: "plus") { pickerTarget = .add }
            }
            Section {
                MealPhotoNutritionRow(nutrients: total)
            } header: {
                Text("Total")
            } footer: {
                Text(footer)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            if focusedItemID != nil {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { focusedItemID = nil }
                        .bold()
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            // The navigation bar's Done is the only action while typing, so the bar never floats over the rows.
            if focusedItemID == nil {
                BottomPinnedActionBar(title: "Log Meal", systemImage: nil, isDisabled: !session.canLog) {
                    if session.hiddenFatAnswer == nil {
                        isOilPromptPresented = true
                    } else {
                        logMeal()
                    }
                }
            }
        }
        .sheet(item: $pickerTarget) { target in
            NavigationStack {
                MealComponentFoodPickerScreen(excludedFoodIDs: []) { component in
                    choose(FoodDraft(foodItem: component.food, saveAsCustomFood: false), for: target)
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { pickerTarget = nil }
                    }
                }
            }
        }
        .alert("Did you add oil, butter or dressing?", isPresented: $isOilPromptPresented) {
            Button("Yes") {
                session.addOilItem(matcher: matcher)
            }
            Button("No") {
                session.hiddenFatAnswer = .no
                logMeal()
            }
            Button("Skip") {
                session.hiddenFatAnswer = .skipped
                logMeal()
            }
        } message: {
            Text("Cooking fat is hard to see in a photo. Yes adds a tablespoon of olive oil you can edit.")
        }
    }

    private var footer: String {
        if !session.canLog { return "Choose a food and an amount for each item to continue. Remove anything that isn't on your plate." }
        return "Check each food and amount. Calories come from the matched food, not from the photo."
    }

    private func choose(_ food: FoodDraft, for target: PickerTarget) {
        switch target {
        case let .replace(id):
            session.replaceFood(of: id, with: food)
        case .add:
            session.items.append(.added(food: food))
        }
    }

    private func remove(_ id: UUID) {
        session.items.removeAll { $0.id == id }
    }

    private func logMeal() {
        let repository = LogEntryRepository(
            modelContext: modelContext, onDailyTotalsChanged: sharingSyncService.syncAfterDailyTotalsChange)
        do {
            try session.log(using: repository, at: loggingDay?.date(matchingTimeOf: .now) ?? .now)
            logFeedbackToken += 1
            onFoodLogged()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
