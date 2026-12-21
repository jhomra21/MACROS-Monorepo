import SwiftData
import SwiftUI

/// A food and amount ready for the Log Food screen. The amount is one the user confirmed before, or the food's own default.
struct PrefilledFoodLog: Hashable, Identifiable {
    let draft: FoodDraft
    let quantityMode: QuantityMode
    let quantityAmount: Double?

    var id: UUID { draft.id }
}

private enum AppRootSheetDestination: Identifiable, Hashable {
    case addFood(AddFoodEntryPoint, CalendarDay?)
    case dashboardAddFood(CalendarDay)
    case foodCamera(CalendarDay?)
    case editLogEntry(PersistentIdentifier)
    case logFood(PrefilledFoodLog, CalendarDay)

    var isCameraPresentation: Bool {
        switch self {
        case .foodCamera:
            true
        case let .addFood(entryPoint, _):
            entryPoint == .scanBarcode || entryPoint == .scanLabel
        case .dashboardAddFood, .editLogEntry, .logFood:
            false
        }
    }

    var id: String {
        switch self {
        case let .dashboardAddFood(loggingDay):
            "dashboard-add-food:\(String(describing: loggingDay))"
        case let .addFood(entryPoint, loggingDay):
            "add-food:\(entryPoint.rawValue):\(String(describing: loggingDay))"
        case let .foodCamera(loggingDay):
            "food-camera:\(String(describing: loggingDay))"
        case let .editLogEntry(entryID):
            "edit-log-entry:\(String(describing: entryID))"
        case let .logFood(food, loggingDay):
            "log-food:\(food.id.uuidString):\(String(describing: loggingDay))"
        }
    }
}

struct AppRootView: View {
    @Environment(SharingSyncService.self) private var sharing
    @Environment(\.modelContext) private var modelContext
    private enum Route: Hashable {
        case history
        case insights
        case settings
        case sharingDashboard
        case sharingPerson(String)
        case sharing(inviteInput: String?, requestId: Int)
    }

    @Binding private var pendingOpenRequest: AppOpenRequest?

    @AppStorage(AppStorageKeys.hasCompletedDashboardTutorial) private var hasCompletedDashboardTutorial = false
    @AppStorage(AppStorageKeys.whatsNewLastSeenVersion) private var whatsNewLastSeenVersion = ""
    @AppStorage(AppStorageKeys.reviewLastRequestedAt) private var reviewLastRequestedAt = 0.0
    @AppStorage(AppStorageKeys.isProPaywallPresented) private var isPaywallPresented = false
    @AppStorage(AppStorageKeys.weeklyRecapRequested) private var weeklyRecapRequested = false
    @Namespace private var dashboardTransition
    @State private var tutorial = DashboardTutorial()
    @State private var path: [Route] = []
    @State private var sheetDestination: AppRootSheetDestination?
    @State private var isDashboardShareUIUp = false
    @State private var isWhatsNewPresented = false
    @State private var isHomeScreenGuidePresented = false
    @State private var streakCelebration: StreakBadge?
    @State private var isStreakCheckPending = false
    @State private var openRequestToken = 0
    /// Bumped by a Today route so the dashboard leaves any other day it was showing.
    @State private var todayResetToken = 0
    @State private var launchTimestamp = Date.now.timeIntervalSince1970
    private let wasExistingUserAtLaunch: Bool

    init(
        pendingOpenRequest: Binding<AppOpenRequest?> = .constant(nil),
        wasExistingUserAtLaunch: Bool = false
    ) {
        _pendingOpenRequest = pendingOpenRequest
        self.wasExistingUserAtLaunch = wasExistingUserAtLaunch
    }

    var body: some View {
        NavigationStack(path: $path) {
            DashboardScreen(
                transitionNamespace: dashboardTransition,
                todayResetToken: todayResetToken,
                onOpenAddFood: { loggingDay in
                    presentSheet(.dashboardAddFood(loggingDay))
                },
                onOpenFoodCamera: { loggingDay in
                    presentSheet(.foodCamera(loggingDay))
                },
                onEditEntry: { entry in
                    presentSheet(.editLogEntry(entry.persistentModelID))
                },
                onOpenHistory: { open(.history) },
                onOpenInsights: { open(.insights) },
                onOpenSettings: { open(.settings) },
                onOpenSharing: { open(.sharingDashboard) },
                onOpenSharingSetup: { open(.sharing(inviteInput: nil, requestId: 0)) },
                onShareUIStateChange: { isDashboardShareUIUp = $0 },
                onShowHomeScreenGuide: { isHomeScreenGuidePresented = true }
            )
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .history:
                    HistoryScreen()
                case .insights:
                    InsightsScreen()
                case .settings:
                    SettingsScreen()
                case .sharingDashboard:
                    SharingDashboardScreen {
                        open(.sharing(inviteInput: nil, requestId: 0))
                    }
                case let .sharing(inviteInput, _):
                    SharingScreen(initialInviteInput: inviteInput)
                case let .sharingPerson(profileId):
                    SharingPersonLinkDestination(profileId: profileId)
                }
            }
        }
        .overlay {
            // Stays in the tree for the whole run and fades when something covers Today, so nothing pops in or out.
            if let step = tutorial.step {
                GeometryReader { safeAreaProxy in
                    GeometryReader { proxy in
                        DashboardTutorialOverlay(
                            step: step,
                            origin: proxy.frame(in: .global).origin,
                            size: proxy.size,
                            safeAreaInsets: safeAreaProxy.safeAreaInsets,
                            isPresented: path.isEmpty && sheetDestination == nil,
                            onSkip: { tutorial.finish() }
                        )
                    }
                    .ignoresSafeArea()
                }
            }
        }
        .environment(tutorial)
        .environment(\.canShowTodayMoments, canShowTodayMoments)
        .task(id: isTodayUncoveredAfterFirstLog) {
            guard isTodayUncoveredAfterFirstLog else { return }
            await tutorial.playFirstLogReveal()
        }
        .onChange(of: canStartTutorial, initial: true) { _, canStart in
            if canStart { tutorial.start() }
        }
        .onChange(of: tutorial.step) { oldStep, newStep in
            if oldStep != nil, newStep == nil { hasCompletedDashboardTutorial = true }
        }
        .onChange(of: hasCompletedDashboardTutorial) { _, hasCompleted in
            if !hasCompleted { path.removeAll() }
        }
        .onChange(of: shouldPresentWhatsNew, initial: true) { _, shouldPresent in
            guard shouldPresent else { return }
            isWhatsNewPresented = true
        }
        .sheet(item: nonCameraSheetDestination) { destination in
            sheetPresentation(for: destination)
        }
        .fullScreenCover(item: cameraSheetDestination) { destination in
            sheetPresentation(for: destination)
        }
        .sheet(isPresented: $isWhatsNewPresented, onDismiss: markWhatsNewSeen) {
            NavigationStack {
                WhatsNewSheet(release: automaticWhatsNewRelease ?? .all[0]) {
                    markWhatsNewSeen()
                    isWhatsNewPresented = false
                }
            }
            .presentationDetents([.large])
        }
        .sheet(isPresented: $isHomeScreenGuidePresented) {
            AddWidgetGuideSheet()
        }
        .onChange(of: pendingOpenRequest) { _, newValue in
            applyPendingOpenRequest(newValue)
        }
        .task {
            applyPendingOpenRequest(pendingOpenRequest ?? fixtureOpenRequest)
        }
        .modifier(
            StreakCelebrationModifier(
                isTodayIdle: isTodayIdle, celebration: $streakCelebration, isPending: $isStreakCheckPending)
        )
        // The review prompt waits while the milestone sheet is up, so the two never stack.
        .modifier(
            ReviewPromptModifier(
                celebration: streakCelebration,
                isTodayIdle: isTodayIdle && streakCelebration == nil && !isStreakCheckPending && !isWhatsNewPresented
                    && !isHomeScreenGuidePresented
            )
        )
    }

    @ViewBuilder
    private func sheetPresentation(for destination: AppRootSheetDestination) -> some View {
        switch destination {
        case .foodCamera:
            AppRootSheetContent(destination: destination)
                .navigationTransition(.zoom(sourceID: FoodCameraSheet.zoomTransitionID, in: dashboardTransition))
                .presentationBackground(.clear)
        case let .addFood(entryPoint, _) where entryPoint == .scanBarcode || entryPoint == .scanLabel:
            AppRootSheetContent(destination: destination)
                .presentationBackground(.clear)
        case .dashboardAddFood:
            navigationStackSheet(for: destination)
                .navigationTransition(.zoom(sourceID: AddFoodScreen.zoomTransitionID, in: dashboardTransition))
        default:
            navigationStackSheet(for: destination)
        }
    }

    private func navigationStackSheet(for destination: AppRootSheetDestination) -> some View {
        NavigationStack {
            AppRootSheetContent(destination: destination)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var isTodayIdle: Bool {
        path.isEmpty && sheetDestination == nil && tutorial.step == nil && !isDashboardShareUIUp
    }

    private var isTodayUncoveredAfterFirstLog: Bool {
        tutorial.didLogFirstFood && path.isEmpty && sheetDestination == nil
    }

    private var canShowTodayMoments: Bool {
        isTodayIdle && !tutorial.isRevealingFirstLog && streakCelebration == nil && !isStreakCheckPending && !isWhatsNewPresented
            && !isPaywallPresented && !isHomeScreenGuidePresented
    }

    private var canStartTutorial: Bool {
        !hasCompletedDashboardTutorial && path.isEmpty && sheetDestination == nil && tutorial.isDashboardReady
    }

    private var shouldPresentWhatsNew: Bool {
        let suppressesWhatsNewAsOtherPresentation: Bool
        #if DEBUG
        suppressesWhatsNewAsOtherPresentation =
            UITestFixture.current != nil && UITestFixture.current?.whatsNewMode == nil
        #else
        suppressesWhatsNewAsOtherPresentation = false
        #endif

        #if DEBUG
        let forceFromUITest =
            UITestFixture.current != nil
            && ProcessInfo.processInfo.arguments.contains("-ForceWhatsNew")
        if forceFromUITest {
            return true
        }
        #endif

        let isReviewPromptActive = reviewLastRequestedAt >= launchTimestamp
        let hasOtherPresentation =
            path.isEmpty == false
            || pendingOpenRequest != nil
            || sheetDestination != nil
            || tutorial.step != nil
            || isDashboardShareUIUp
            || streakCelebration != nil
            || isPaywallPresented
            || isReviewPromptActive
            || isWhatsNewPresented
            || suppressesWhatsNewAsOtherPresentation
        return WhatsNewPresentation.shouldPresent(
            release: automaticWhatsNewRelease,
            lastSeenVersion: whatsNewLastSeenVersion,
            isExistingUser: wasExistingUserAtLaunch,
            isOtherPresentationActive: hasOtherPresentation
        )
    }

    private var automaticWhatsNewRelease: WhatsNewRelease? {
        WhatsNewRelease.automatic(for: WhatsNewRelease.currentAppVersion)
    }

    private func markWhatsNewSeen() {
        guard let release = automaticWhatsNewRelease else { return }
        whatsNewLastSeenVersion = release.version
    }

    private func open(_ route: Route) {
        path.append(route)
    }

    private func presentSheet(_ destination: AppRootSheetDestination) {
        sheetDestination = destination
    }

    private var nonCameraSheetDestination: Binding<AppRootSheetDestination?> {
        Binding(
            get: {
                guard sheetDestination?.isCameraPresentation == false else { return nil }
                return sheetDestination
            },
            set: { destination in
                if destination == nil, sheetDestination?.isCameraPresentation == true {
                    return
                }
                sheetDestination = destination
            }
        )
    }

    private var cameraSheetDestination: Binding<AppRootSheetDestination?> {
        Binding(
            get: {
                guard sheetDestination?.isCameraPresentation == true else { return nil }
                return sheetDestination
            },
            set: { destination in
                if destination == nil, sheetDestination?.isCameraPresentation == true {
                    sheetDestination = nil
                }
            }
        )
    }

    private func resetPresentedState() {
        path.removeAll()
        sheetDestination = nil
    }

    /// UI tests stand in for a notification tap with a launch-time request.
    private var fixtureOpenRequest: AppOpenRequest? {
        #if DEBUG
        UITestFixture.current?.openURL.flatMap(AppOpenRequest.init(url:))
        #else
        nil
        #endif
    }

    private func applyPendingOpenRequest(_ request: AppOpenRequest?) {
        guard let request else { return }

        switch request {
        case let .addFood(entryPoint):
            presentSheet(.addFood(entryPoint, nil))
        case .today:
            resetPresentedState()
            todayResetToken += 1
        case .weeklyRecap:
            resetPresentedState()
            todayResetToken += 1
            weeklyRecapRequested = true
        case .logAgain:
            // With nothing to repeat, a tap on the control still lands where logging starts.
            if let entry = LastLoggedFood.entry(in: modelContext) {
                let food = PrefilledFoodLog(
                    draft: FoodDraft(logEntry: entry, saveAsCustomFood: false),
                    quantityMode: entry.quantityModeKind,
                    quantityAmount: LastLoggedFood.confirmedAmount(of: entry)
                )
                presentSheet(.logFood(food, CalendarDay(date: .now)))
            } else {
                presentSheet(.addFood(.addFood, nil))
            }
        case let .sharing(inviteInput):
            resetPresentedState()
            openRequestToken += 1
            let requestId = openRequestToken
            DispatchQueue.main.async {
                path.append(.sharing(inviteInput: inviteInput, requestId: requestId))
            }
        case let .sharingPerson(profileId):
            sheetDestination = nil
            path =
                sharing.isDeviceSharingEnabled
                ? [.sharingDashboard, .sharingPerson(profileId)]
                : [.sharing(inviteInput: nil, requestId: openRequestToken)]
        }

        pendingOpenRequest = nil
    }
}

private struct AppRootSheetContent: View {
    @Environment(\.dismiss) private var dismiss

    let destination: AppRootSheetDestination

    var body: some View {
        switch destination {
        case let .dashboardAddFood(loggingDay):
            AddFoodScreen(loggingDay: loggingDay)
        case let .addFood(entryPoint, loggingDay):
            switch entryPoint {
            case .addFood:
                AddFoodScreen(loggingDay: loggingDay)
            case .scanBarcode:
                FoodCameraSheet(loggingDay: loggingDay, onFoodLogged: dismissSheet)
            case .scanLabel:
                FoodCameraSheet(loggingDay: loggingDay, onFoodLogged: dismissSheet)
            case .manualEntry:
                AddFoodScreen(initialMode: .manual, loggingDay: loggingDay)
            }
        case let .foodCamera(loggingDay):
            FoodCameraSheet(loggingDay: loggingDay, onFoodLogged: dismissSheet)
        case let .editLogEntry(entryID):
            EditLogEntrySheetContent(entryID: entryID)
        case let .logFood(food, loggingDay):
            LogFoodScreen(
                initialDraft: food.draft,
                loggingDay: loggingDay,
                initialQuantityMode: food.quantityMode,
                initialQuantityAmount: food.quantityAmount,
                showsSourceAttribution: false,
                onFoodLogged: dismissSheet
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismissSheet() }
                }
            }
        }
    }

    private func dismissSheet() {
        dismiss()
    }
}

private struct EditLogEntrySheetContent: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entryID: PersistentIdentifier

    var body: some View {
        if let entry = modelContext.model(for: entryID) as? LogEntry {
            if entry.isMealLog {
                LoggedMealDetailScreen(entry: entry)
            } else {
                EditLogEntryScreen(entry: entry)
            }
        } else {
            ContentUnavailableView(
                "Entry unavailable",
                systemImage: "fork.knife.circle",
                description: Text("This log entry is no longer available.")
            )
            .navigationTitle("Entry Unavailable")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
