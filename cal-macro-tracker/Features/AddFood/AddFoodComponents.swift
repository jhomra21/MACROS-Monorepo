import SwiftUI

enum AddFoodMode: String, CaseIterable, Identifiable {
    case search
    case manual

    var id: String { rawValue }
}

struct ManualFoodEntryScreen: View {
    let loggingDay: CalendarDay?
    let onFoodLogged: () -> Void

    @State private var draft: FoodDraft
    @State private var numericText = FoodDraftNumericText(draft: FoodDraft())
    @State private var errorMessage: String?
    @State private var isPresentingLogFood = false
    @FocusState private var focusedField: FoodDraftField?

    /// `initialName` carries the words from a search that found nothing, so the user does not type them twice.
    init(loggingDay: CalendarDay?, initialName: String = "", onFoodLogged: @escaping () -> Void) {
        self.loggingDay = loggingDay
        self.onFoodLogged = onFoodLogged
        var draft = FoodDraft()
        draft.name = initialName
        _draft = State(initialValue: draft)
    }

    var body: some View {
        FoodDraftEditorForm(
            draft: $draft,
            numericText: $numericText,
            errorMessage: $errorMessage,
            configuration: FoodDraftEditorConfiguration(
                brandPrompt: "Brand (optional)",
                gramsPrompt: "Grams per serving (optional)"
            ),
            focusedField: $focusedField,
            leadingSections: AnyView(createMealSection)
        ) {
            EmptyView()
        } footerSections: {
            EmptyView()
        }
        // Keeps "Show More" above the Continue bar on small iPhones despite the Create Meal section.
        .listSectionSpacing(.compact)
        .contentMargins(.top, 8, for: .scrollContent)
        .safeAreaInset(edge: .bottom) {
            BottomPinnedActionBar(
                title: "Continue",
                systemImage: nil,
                isDisabled: !canContinue
            ) {
                isPresentingLogFood = true
            }
        }
        .navigationDestination(isPresented: $isPresentingLogFood) {
            LogFoodScreen(
                initialDraft: numericText.finalizedDraft(from: draft) ?? draft,
                loggingDay: loggingDay,
                onFoodLogged: onFoodLogged
            )
        }
    }

    private var createMealSection: some View {
        Section {
            NavigationLink {
                MealEditorScreen(loggingDay: loggingDay, onMealLogged: onFoodLogged)
            } label: {
                Label("Create Meal", systemImage: "fork.knife")
            }
            .accessibilityIdentifier("create-meal-row")
        }
    }

    private var canContinue: Bool {
        guard let finalizedDraft = numericText.finalizedDraft(from: draft) else { return false }
        return finalizedDraft.canSaveReusableFood
    }
}
