import SwiftData
import SwiftUI

private enum AppRootSheetDestination: Identifiable, Hashable {
    case addFood(AddFoodEntryPoint, CalendarDay?)
    case dashboardAddFood(CalendarDay)
    case foodCamera(CalendarDay?)
    case editLogEntry(PersistentIdentifier)
    case logAgain(PersistentIdentifier)

    var isCameraPresentation: Bool {
        switch self {
        case .foodCamera:
            true
        case let .addFood(entryPoint, _):
            entryPoint == .scanBarcode || entryPoint == .scanLabel
        case .dashboardAddFood, .editLogEntry, .logAgain:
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
        case let .logAgain(entryID):
            "log-again:\(String(describing: entryID))"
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
    @Namespace private var dashboardTransition
    @State private var tutorial = DashboardTutorial()
    @State private var path: [Route] = []
    @State private var sheetDestination: AppRootSheetDestination?
    @State private var isDashboardShareUIUp = false
    @State private var isWhatsNewPresented = false
    @State private var streakCelebration: StreakBadge?
    @State private var openRequestToken = 0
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
                onShareUIStateChange: { isDashboardShareUIUp = $0 }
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
            if let step = tutorial.step,
                (path.isEmpty && step != .returnFromSharing || path.last == .sharingDashboard && step == .returnFromSharing),
                sheetDestination == nil
            {
                GeometryReader { safeAreaProxy in
                    GeometryReader { proxy in
                        DashboardTutorialOverlay(
                            step: step,
                            origin: proxy.frame(in: .global).origin,
                            size: proxy.size,
                            safeAreaInsets: safeAreaProxy.safeAreaInsets,
                            onSkipStep: {
                                tutorial.skipStep()
                                if path.last == .sharingDashboard { path.removeLast() }
                            }
                        )
                    }
                    .ignoresSafeArea()
                }
            }
        }
        .environment(tutorial)
        .onChange(of: path) { _, newPath in
            if newPath.last == .sharingDashboard { tutorial.didOpenSharing() }
            if newPath.isEmpty { tutorial.didReturnToRoot() }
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
        .onChange(of: pendingOpenRequest) { _, newValue in
            applyPendingOpenRequest(newValue)
        }
        .task {
            applyPendingOpenRequest(pendingOpenRequest)
            await AppWarmupCoordinator.warmUpAfterFirstRender()
        }
        .modifier(StreakCelebrationModifier(isTodayIdle: isTodayIdle, celebration: $streakCelebration))
        // The review prompt waits while the milestone sheet is up, so the two never stack.
        .modifier(
            ReviewPromptModifier(
                isTodayIdle: isTodayIdle && streakCelebration == nil && !isWhatsNewPresented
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

    private func applyPendingOpenRequest(_ request: AppOpenRequest?) {
        guard let request else { return }

        switch request {
        case let .addFood(entryPoint):
            presentSheet(.addFood(entryPoint, nil))
        case .today:
            resetPresentedState()
        case .logAgain:
            // With nothing to repeat, a tap on the control still lands where logging starts.
            presentSheet(
                LastLoggedFood.entry(in: modelContext).map { .logAgain($0.persistentModelID) } ?? .addFood(.addFood, nil)
            )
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
        case let .logAgain(entryID):
            LogAgainSheetContent(entryID: entryID, onFoodLogged: dismissSheet)
        }
    }

    private func dismissSheet() {
        dismiss()
    }
}

/// Log Food prefilled from the last entry. The user confirms or edits the amount before anything is saved.
private struct LogAgainSheetContent: View {
    @Environment(\.modelContext) private var modelContext

    let entryID: PersistentIdentifier
    let onFoodLogged: () -> Void

    var body: some View {
        if let entry = modelContext.model(for: entryID) as? LogEntry, !entry.isMealLog {
            LogFoodScreen(
                initialDraft: FoodDraft(logEntry: entry, saveAsCustomFood: false),
                initialQuantityMode: entry.quantityModeKind,
                initialQuantityAmount: LastLoggedFood.confirmedAmount(of: entry),
                onFoodLogged: onFoodLogged
            )
        } else {
            AddFoodScreen()
        }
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
