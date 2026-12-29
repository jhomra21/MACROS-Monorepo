import SwiftData
import SwiftUI

struct AddFoodScreen: View {
    static let zoomTransitionID = "add-food"

    @Environment(\.dismiss) private var dismiss
    @Query private var recentLogEntries: [LogEntry]

    let loggingDay: CalendarDay?

    @AppStorage(AppStorageKeys.isFoodSuggestionsEnabled) private var isFoodSuggestionsEnabled = true
    @State private var selectedMode: AddFoodMode = .search
    @State private var searchText = ""
    @State private var mealSearchText = ""
    @State private var remoteSearch = FoodSearchSession()
    @State private var isScanActionBarCompact = false
    @State private var searchScrollTracking = AddFoodSearchScrollTracking()
    @State private var isFoodCameraPresented = false
    @State private var manualEntryName = ""
    @Namespace private var cameraTransition
    private let cameraTransitionSourceID = "search-camera"

    init(initialMode: AddFoodMode = .search, loggingDay: CalendarDay? = nil) {
        self.loggingDay = loggingDay
        _selectedMode = State(initialValue: initialMode)
        _recentLogEntries = Query(Self.suggestionHistoryDescriptor())
    }

    private func closeSheet() { dismiss() }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                Group {
                    switch selectedMode {
                    case .search:
                        SearchFoodListView(
                            loggingDay: loggingDay,
                            suggestions: foodSuggestions,
                            remoteSearch: remoteSearch,
                            searchText: searchText,
                            lastEntryByFoodID: lastEntryByFoodID,
                            onFoodLogged: closeSheet,
                            onScrollOffsetChange: updateScanActionBarDisplay,
                            onEnterManually: enterManually,
                            onScanInstead: { isFoodCameraPresented = true }
                        )
                        .searchable(
                            text: $searchText,
                            placement: .appNavigationDrawer,
                            prompt: "Search foods"
                        )
                        .searchPresentationToolbarBehavior(.avoidHidingContent)
                        .onSubmit(of: .search) {
                            remoteSearch.submit(query: trimmedSearchText)
                        }
                    case .meals:
                        SavedMealsListView(loggingDay: loggingDay, searchText: mealSearchText, onMealLogged: closeSheet)
                            .searchable(
                                text: $mealSearchText,
                                placement: .appNavigationDrawer,
                                prompt: "Search meals"
                            )
                            .searchPresentationToolbarBehavior(.avoidHidingContent)
                    case .manual:
                        ManualFoodEntryScreen(
                            loggingDay: loggingDay, initialName: manualEntryName, onFoodLogged: closeSheet
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .navigationTitle("Add Food")
        .inlineNavigationTitle()
        .onChange(of: selectedMode) { _, newMode in
            if newMode == .search { manualEntryName = "" }
            resetSearchScrollTracking()
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .principal) {
                modePicker
            }
        }
        .fullScreenCover(isPresented: $isFoodCameraPresented) {
            FoodCameraSheet(loggingDay: loggingDay, onFoodLogged: closeSheet)
                .navigationTransition(
                    .zoom(
                        sourceID: cameraTransitionSourceID,
                        in: cameraTransition
                    )
                )
                .presentationBackground(.clear)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if selectedMode == .search {
                scanActionBar
            }
        }
    }

    private var modePicker: some View {
        Picker("Mode", selection: $selectedMode.animation(.smooth(duration: 0.25))) {
            Text("Search").tag(AddFoodMode.search)
            Text("Meals").tag(AddFoodMode.meals)
            Text("Manual").tag(AddFoodMode.manual)
        }
        .pickerStyle(.segmented)
        .fixedSize()
    }

    var trimmedSearchText: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var foodSuggestions: [FoodSuggestion] {
        guard selectedMode == .search, trimmedSearchText.isEmpty, isFoodSuggestionsEnabled else { return [] }
        return FoodSuggestionEngine.suggestions(from: recentLogEntries)
    }

    /// The latest entry per food in the suggestion window, to repeat a recent row's last confirmed amount.
    private var lastEntryByFoodID: [UUID: LogEntry] {
        recentLogEntries.reduce(into: [:]) { latest, entry in
            guard let foodItemID = entry.foodItemID, entry.repeatableAmount != nil else { return }
            if let existing = latest[foodItemID], existing.dateLogged >= entry.dateLogged { return }
            latest[foodItemID] = entry
        }
    }

    private func enterManually(_ name: String) {
        manualEntryName = name
        withAnimation(.smooth(duration: 0.25)) { selectedMode = .manual }
    }

    private var scanActionBar: some View {
        BottomPinnedActionBar(
            title: "Camera",
            systemImage: "camera",
            isDisabled: false,
            displayMode: isScanActionBarCompact ? .compactIcon : .expanded,
            topPadding: 0,
            bottomOffset: 6,
            transitionSourceID: cameraTransitionSourceID,
            transitionNamespace: cameraTransition,
            action: {
                isFoodCameraPresented = true
            }
        )
        .accessibilityLabel("Camera")
        .accessibilityIdentifier("add-food-camera")
        .frame(maxWidth: .infinity)
    }

    private func updateScanActionBarDisplay(for offset: CGFloat) {
        let compactThreshold: CGFloat = 12
        let expandedThreshold: CGFloat = 2
        let upwardExpansionThreshold: CGFloat = 192
        let isScrollingDown = offset > searchScrollTracking.lastOffset

        if offset > searchScrollTracking.deepestOffset {
            searchScrollTracking.deepestOffset = offset
        }
        searchScrollTracking.lastOffset = offset

        if offset <= expandedThreshold {
            searchScrollTracking.deepestOffset = offset
            setScanActionBarCompact(false)
            return
        }

        if isScrollingDown, offset > compactThreshold {
            setScanActionBarCompact(true)
            return
        }

        if isScanActionBarCompact, searchScrollTracking.deepestOffset - offset >= upwardExpansionThreshold {
            searchScrollTracking.deepestOffset = offset
            setScanActionBarCompact(false)
        }
    }

    private func resetSearchScrollTracking() {
        searchScrollTracking.reset()
        setScanActionBarCompact(false)
    }

    private func setScanActionBarCompact(_ isCompact: Bool) {
        guard isCompact != isScanActionBarCompact else { return }

        withAnimation(.smooth(duration: 0.22)) {
            isScanActionBarCompact = isCompact
        }
    }

    private static func suggestionHistoryDescriptor(now: Date = .now) -> FetchDescriptor<LogEntry> {
        let calendar = Calendar.current
        let end = now
        let start = calendar.date(byAdding: .day, value: -14, to: end) ?? end
        return LogEntryQuery.descriptor(start: start, end: end)
    }

}
