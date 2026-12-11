import SwiftData
import SwiftUI

struct DashboardScreen: View {
    @Environment(AppDayContext.self) var dayContext
    @Environment(AppEntitlements.self) var entitlements
    @Environment(SharingSyncService.self) var sharingSyncService
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(DashboardTutorial.self) var tutorial
    @AppStorage(AppStorageKeys.customProteinRingColor, store: .macroRingColors) private var customProteinRingColor =
        MacroRingColorStorage.defaultProteinHex
    @AppStorage(AppStorageKeys.customCarbRingColor, store: .macroRingColors) private var customCarbRingColor =
        MacroRingColorStorage.defaultCarbHex
    @AppStorage(AppStorageKeys.customFatRingColor, store: .macroRingColors) private var customFatRingColor =
        MacroRingColorStorage.defaultFatHex
    @AppStorage(AppStorageKeys.todayShowsRemaining) private var showsRemaining = false

    let transitionNamespace: Namespace.ID
    let onOpenAddFood: (CalendarDay) -> Void
    let onOpenFoodCamera: (CalendarDay) -> Void
    let onEditEntry: (LogEntry) -> Void
    let onOpenHistory: () -> Void
    let onOpenInsights: () -> Void
    let onOpenSettings: () -> Void
    let onOpenSharing: () -> Void
    let onOpenSharingSetup: () -> Void
    let onShareUIStateChange: (Bool) -> Void
    let onOpenLogFood: (PrefilledFoodLog, CalendarDay) -> Void

    @Query private var goals: [DailyGoals]

    @State var daySelection = AppDaySelection(today: CalendarDay(date: .now))
    @State private var errorMessage: String?
    @State private var logAgainFeedbackToken = 0
    @State private var deleteFeedbackToken = 0
    @State private var showsCompactSummary = false
    @State private var isAddFoodButtonCompact = false
    @State private var selectedMacro: MacroMetric?
    @State private var isMacroRingExpanded = false
    @State private var goalFeedbackToken = 0
    @State private var proteinShineToken = 0
    #if os(iOS)
    @State var isShareSheetPresented = false
    #endif

    private static let ringRowID = "dashboard-ring-row"
    private let compactSummaryTopPadding: CGFloat = 8
    var currentGoals: MacroGoalsSnapshot { MacroGoalsSnapshot(goals: DailyGoals.activeRecord(from: goals)) }

    private var isShareUIUp: Bool {
        #if os(iOS)
        isShareSheetPresented
        #else
        false
        #endif
    }

    private var customRingPalette: MacroRingPalette? {
        guard entitlements.canUse(.customMacroRingColors) else { return nil }
        return MacroRingColorStorage(
            proteinHex: customProteinRingColor,
            carbHex: customCarbRingColor,
            fatHex: customFatRingColor
        )
        .customPalette
    }

    var body: some View {
        LogEntryDaySnapshotReader(day: daySelection.selectedDay) { snapshot in
            let customRingPalette = customRingPalette

            ZStack(alignment: .top) {
                dashboardList(snapshot: snapshot, customRingPalette: customRingPalette)

                if daySelection.selectedDay != dayContext.today {
                    todayReturnRow
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                        .zIndex(2)
                }

                if showsCompactSummary {
                    pinnedCompactSummaryView(totals: snapshot.totals, customRingPalette: customRingPalette)
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .navigationTitle("")
            .inlineNavigationTitle()
            .tutorialTarget(.contentArea, in: tutorial)
            .onChange(of: daySelection.selectedDay) { _, day in
                tutorial.didChangeDay(isToday: day == dayContext.today)
            }
            .onChange(of: isMacroRingExpanded) { _, isExpanded in
                if isExpanded { tutorial.didExpandRing() }
            }
            .onChange(of: selectedMacro) { _, metric in
                if let metric { tutorial.didSelectMacro(metric) }
            }
            .onChange(of: tutorial.step) { _, step in
                normalizeState(for: step)
            }
            .animation(.easeOut(duration: 0.18), value: showsCompactSummary)
            .onAppear {
                guard daySelection.followsCurrentDay else { return }
                daySelection.resetToToday(dayContext.today)
            }
            .onChange(of: dayContext.today) { oldToday, newToday in
                daySelection.syncToday(from: oldToday, to: newToday)
            }
            .onChange(of: isShareUIUp, initial: true) { _, isUp in
                onShareUIStateChange(isUp)
            }
            .toolbar {
                AppTopBarLeadingTitle(
                    daySelection.selectedDay.topBarTitle,
                    compactTitle: daySelection.selectedDay.dayTitle
                )
                dashboardToolbarTrailing()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                dashboardBottomBar
                    .tutorialTarget(.bottomBar, in: tutorial)
            }
            .sensoryFeedback(.success, trigger: logAgainFeedbackToken)
            .sensoryFeedback(.success, trigger: goalFeedbackToken)
            .sensoryFeedback(.impact(weight: .medium), trigger: deleteFeedbackToken)
            .sensoryFeedback(.selection, trigger: daySelection.selectedDay)
            .errorBanner(message: $errorMessage)
            #if os(iOS)
            .sheet(isPresented: $isShareSheetPresented) {
                ShareScreen(
                    day: daySelection.selectedDay,
                    snapshot: snapshot,
                    goals: currentGoals
                )
            }
            #endif
        }
    }

    private var logEntryRepository: LogEntryRepository {
        LogEntryRepository(modelContext: modelContext, onDailyTotalsChanged: sharingSyncService.syncAfterDailyTotalsChange)
    }

    private var emptyLogDescription: String {
        daySelection.selectedDay.isToday
            ? "Tap Add Food to search, or Camera to scan. Your first food starts the day."
            : "Tap Add Food to search, or Camera to scan, to log food for this day."
    }

    private var dayNavigationGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                handleDaySwipe(value.translation)
            }
    }

    private var todayReturnRow: some View {
        HStack {
            Button(action: returnToToday) {
                Text("Today")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .appGlassRoundedRect(cornerRadius: 18)
            .accessibilityLabel("Return to today")
            .tutorialTarget(.todayPill, in: tutorial)

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func dashboardList(snapshot: LogEntryDaySnapshot, customRingPalette: MacroRingPalette?) -> some View {
        ScrollViewReader { proxy in
            List {
                dashboardContent(snapshot: snapshot, customRingPalette: customRingPalette)
            }
            .onChange(of: tutorial.step) { _, step in
                if step == .openSharing {
                    proxy.scrollTo(Self.ringRowID, anchor: .top)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .scrollDisabled(tutorial.isRunning && !dynamicTypeSize.isAccessibilitySize)
        .contentMargins(.top, 0, for: .scrollContent)
        .background(PlatformColors.groupedBackground)
        .onScrollGeometryChange(for: CGFloat.self) { scrollGeometry in
            max(0, scrollGeometry.contentOffset.y)
        } action: { _, newOffset in
            updateCompactSummaryVisibility(for: newOffset)
            updateAddFoodButtonDisplay(for: newOffset)
        }
    }

    @ViewBuilder
    private func dashboardContent(snapshot: LogEntryDaySnapshot, customRingPalette: MacroRingPalette?) -> some View {
        macroRows(snapshot: snapshot, customRingPalette: customRingPalette)

        if !tutorial.isRunning {
            // Above the empty message so the foods are not hidden behind the bottom buttons.
            if snapshot.entries.isEmpty {
                TodayEmptySuggestions(day: daySelection.selectedDay, onOpen: onOpenLogFood)
                    .dashboardListRow(bottom: 8)
            }

            LogEntryListSection(
                title: "Food",
                emptyTitle: "No food logged yet",
                emptySystemImage: "fork.knife.circle",
                emptyDescription: emptyLogDescription,
                entries: snapshot.entries,
                emptyVerticalPadding: 12,
                emptyStyle: .plain,
                layout: .list,
                onHeaderSwipeTranslation: handleDaySwipe,
                onHeaderDayStep: handleHeaderDayStep,
                onDeleteEntry: deleteEntry,
                onEditEntry: onEditEntry,
                onLogAgain: logEntryAgain
            )
        }
    }

    @ViewBuilder
    private func macroRows(snapshot: LogEntryDaySnapshot, customRingPalette: MacroRingPalette?) -> some View {
        VStack(spacing: 0) {
            if tutorial.step == .macros, dynamicTypeSize.isAccessibilitySize {
                macroLegend(snapshot: snapshot, customRingPalette: customRingPalette)
                macroRingPanel(snapshot: snapshot, customRingPalette: customRingPalette)
            } else {
                macroRingPanel(snapshot: snapshot, customRingPalette: customRingPalette)
                if tutorial.step != .done {
                    macroLegend(snapshot: snapshot, customRingPalette: customRingPalette)
                }
            }

            if tutorial.step != .macros && tutorial.step != .done {
                TodayStreakSection(
                    today: dayContext.today,
                    isViewingToday: daySelection.selectedDay == dayContext.today,
                    goals: currentGoals,
                    onOpenInsights: onOpenInsights,
                    onGoalMoment: celebrateGoalMoment
                )
                .disabled(tutorial.isRunning)

                RevealLayout(progress: isMacroRingExpanded ? 1 : 0) {
                    SecondaryNutritionDetailsView(snapshot: snapshot.secondaryTotals)
                        .padding(.top, 12)
                        .opacity(isMacroRingExpanded ? 1 : 0)
                        .accessibilityHidden(!isMacroRingExpanded)
                }
                .clipped()
            }
        }
        .id(Self.ringRowID)
        .padding(.top, 8)
        .dashboardListRow(bottom: 12)
        .dashboardDaySwipe(dayNavigationGesture)
    }

    private func macroRingPanel(
        snapshot: LogEntryDaySnapshot,
        customRingPalette: MacroRingPalette?
    ) -> some View {
        MacroDashboardRingPanel(
            totals: snapshot.totals,
            goals: currentGoals,
            selectedMacro: selectedMacro,
            isExpanded: isMacroRingExpanded,
            colorStyle: customRingPalette.map(MacroRingColorStyle.custom) ?? .standard,
            showsRemaining: showsRemaining,
            proteinShineToken: proteinShineToken,
            onToggleExpansion: toggleMacroRingExpansion,
            onToggleRemaining: toggleRemaining,
            onOpenSharing: onOpenSharing,
            onShowYesterday: { moveSelection(by: -1) }
        )
    }

    private func macroLegend(snapshot: LogEntryDaySnapshot, customRingPalette: MacroRingPalette?) -> some View {
        MacroLegendView(
            totals: snapshot.totals,
            goals: currentGoals,
            selectedMacro: $selectedMacro,
            palette: customRingPalette,
            canCustomizeColors: entitlements.canUse(.customMacroRingColors),
            showsRemaining: showsRemaining,
            onChangeColor: presentColorPicker
        )
        .tutorialTarget(.legend, in: tutorial)
    }

    private var pinnedCompactSummaryDayNavigationGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                guard showsCompactSummary else { return }
                handleDaySwipe(value.translation)
            }
    }

    private func deleteEntry(_ entry: LogEntry) {
        do {
            try withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
                try logEntryRepository.delete(entry: entry, operation: "Delete dashboard entry")
            }
            errorMessage = nil
            deleteFeedbackToken += 1
        } catch {
            errorMessage = error.localizedDescription
            assertionFailure(error.localizedDescription)
        }
    }

    private func logEntryAgain(_ entry: LogEntry) {
        do {
            try withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
                try logEntryRepository.logAgain(
                    entry: entry,
                    loggedAt: daySelection.selectedDay.date(matchingTimeOf: .now),
                    operation: "Log food again"
                )
            }
            errorMessage = nil
            logAgainFeedbackToken += 1
        } catch {
            errorMessage = error.localizedDescription
            assertionFailure(error.localizedDescription)
        }
    }

    private func handleDaySwipe(_ translation: CGSize) {
        let horizontalThreshold: CGFloat = 70
        guard abs(translation.width) > abs(translation.height), abs(translation.width) >= horizontalThreshold else {
            return
        }

        if tutorial.isRunning {
            switch tutorial.step {
            case .openSharing?:
                guard translation.width < 0 else { return }
                onOpenSharing()
            case .previousDay?:
                guard translation.width > 0 else { return }
                showYesterdayFromRing()
            default:
                break
            }
            return
        }

        if translation.width > 0 {
            moveSelection(by: -1)
        } else {
            moveSelection(by: 1)
        }
    }

    private func handleHeaderDayStep(_ offset: Int) {
        if tutorial.isRunning {
            guard tutorial.step == .previousDay, offset < 0 else { return }
        } else {
            guard offset < 0 || daySelection.selectedDay.isToday == false else { return }
        }
        moveSelection(by: offset)
    }

    private var dashboardBottomBar: some View {
        BottomPinnedDualActionBar(
            leadingAction: BottomPinnedDualAction(
                title: "Camera",
                systemImage: "camera",
                action: { onOpenFoodCamera(daySelection.selectedDay) },
                transitionSourceID: FoodCameraSheet.zoomTransitionID
            ),
            trailingAction: BottomPinnedDualAction(
                title: "Add Food",
                systemImage: "plus",
                action: { onOpenAddFood(daySelection.selectedDay) },
                transitionSourceID: AddFoodScreen.zoomTransitionID
            ),
            transitionNamespace: transitionNamespace,
            displayMode: isAddFoodButtonCompact ? .compactIcon : .expanded,
            compactActionsAreHorizontal: true,
            topPadding: 0,
            bottomOffset: 6
        )
        .frame(maxWidth: .infinity)
        .opacity(tutorial.isRunning ? 0 : 1)
        .disabled(tutorial.isRunning)
        .accessibilityHidden(tutorial.isRunning)
    }

    private func pinnedCompactSummaryView(totals: NutritionSnapshot, customRingPalette: MacroRingPalette?) -> some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: compactSummaryTopPadding)

            CompactMacroSummaryView(totals: totals, goals: currentGoals, ringColorPalette: customRingPalette)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .gesture(pinnedCompactSummaryDayNavigationGesture)
    }

    private func moveSelection(by dayOffset: Int) {
        guard let candidateDay = daySelection.selectedDay.advanced(byDays: dayOffset) else { return }
        guard candidateDay.startDate <= dayContext.today.startDate else {
            withAnimation(.easeInOut(duration: 0.18)) {
                daySelection.resetToToday(dayContext.today)
            }
            onOpenSharing()
            return
        }

        withAnimation(.easeInOut(duration: 0.18)) {
            daySelection.select(candidateDay, today: dayContext.today)
        }
    }

    private func updateCompactSummaryVisibility(for offset: CGFloat) {
        let visibilityThreshold: CGFloat = showsCompactSummary ? 180 : 220
        let shouldShowCompactSummary = offset > visibilityThreshold
        guard shouldShowCompactSummary != showsCompactSummary else { return }

        showsCompactSummary = shouldShowCompactSummary
    }

    private func updateAddFoodButtonDisplay(for offset: CGFloat) {
        let compactThreshold: CGFloat = isAddFoodButtonCompact ? 2 : 12
        let shouldCompact = offset > compactThreshold
        guard shouldCompact != isAddFoodButtonCompact else { return }

        withAnimation(.smooth(duration: 0.22)) {
            isAddFoodButtonCompact = shouldCompact
        }
    }

    private func toggleRemaining() {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.25)) { showsRemaining.toggle() }
    }

    /// The haptic is ours (the rings are not a system control). The shine is skipped with Reduce Motion inside the ring.
    private func celebrateGoalMoment(shinesProtein: Bool) {
        goalFeedbackToken += 1
        if shinesProtein { proteinShineToken += 1 }
    }

    private func toggleMacroRingExpansion() {
        withTransaction(expansionTransaction) {
            isMacroRingExpanded.toggle()
        }
    }

    private var expansionTransaction: Transaction {
        var transaction = Transaction(animation: reduceMotion ? nil : .smooth(duration: 0.35))
        transaction.disablesAnimations = reduceMotion
        return transaction
    }

    /// Brings private dashboard state to what the step expects, whatever the user did while it was not current.
    private func normalizeState(for step: DashboardTutorial.Step?) {
        if step != .backToToday {
            daySelection.resetToToday(dayContext.today)
        }

        switch step {
        case .openSharing?, .previousDay?, .expandRing?:
            withTransaction(expansionTransaction) {
                isMacroRingExpanded = false
                selectedMacro = nil
            }
        case .macros?:
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { selectedMacro = nil }
        case .returnFromSharing?, .backToToday?, .done?, nil:
            break
        }
    }

    private func showYesterdayFromRing() {
        moveSelection(by: -1)
    }

    private func returnToToday() {
        withAnimation(.easeInOut(duration: 0.18)) {
            daySelection.resetToToday(dayContext.today)
        }
    }

    private func presentColorPicker(for metric: MacroMetric) {
        #if os(iOS)
        MacroRingColorPickerPresenter.present(for: metric, hex: hex(for: metric))
        #endif
    }

    private func hex(for metric: MacroMetric) -> Binding<String> {
        switch metric {
        case .protein:
            $customProteinRingColor
        case .carbs:
            $customCarbRingColor
        case .fat:
            $customFatRingColor
        }
    }
}

/// Reports its single child's height scaled by `progress`, so the hero grows in the same animated layout pass as the ring.
private struct RevealLayout: Layout {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // Measure the full content with the same proposal used for placement, not the current reveal height.
        let size = subviews.first?.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) ?? .zero
        return CGSize(width: size.width, height: size.height * progress)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: nil))
    }
}
