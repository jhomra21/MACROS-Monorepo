//
//  cal_macro_trackerApp.swift
//  cal-macro-tracker
//
//  Created by Juan Martinez on 4/1/26.
//

import Foundation
import SwiftData
import SwiftUI
import TipKit
import UserNotifications
#if os(iOS)
import Combine
import UIKit
#endif

private struct ProServiceEntitlements: Equatable {
    let canImportHealthWeight: Bool
    let canUseMultipleReminders: Bool
}

@main
struct cal_macro_trackerApp: App {
    private enum GoalSetupDisplayMode {
        case normal
        case forceOnLaunch
    }

    private let goalSetupDisplayMode: GoalSetupDisplayMode = .normal
    private let wasExistingUserAtLaunch: Bool

    @AppStorage(AppStorageKeys.hasCompletedGoalSetup) private var hasCompletedGoalSetup = false
    @AppStorage(AppStorageKeys.isSharingDeviceEnabled) private var isSharingDeviceEnabled = false
    @State private var entitlements: AppEntitlements
    @State private var purchaseStore: PurchaseStore
    @State private var attributionReporter = AttributionReporter(hasCompletedOnboarding: {
        UserDefaults.standard.bool(forKey: AppStorageKeys.hasCompletedGoalSetup)
    })
    @State private var activeDayReporter = ActiveDayReporter(hasCompletedOnboarding: {
        UserDefaults.standard.bool(forKey: AppStorageKeys.hasCompletedGoalSetup)
    })
    @State private var sharingAuthService: SharingAuthService
    @State private var sharingSyncService: SharingSyncService
    @State private var healthKitService = HealthKitService()
    @State private var reminderRefreshCoordinator = ReminderRefreshCoordinator()
    @State private var launchState = AppLaunchState()
    @State private var dayContext = AppDayContext()
    @State private var pendingOpenRequest: AppOpenRequest?
    @State private var didCompleteForcedGoalSetup = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(iOS)
    @UIApplicationDelegateAdaptor(HomeScreenQuickActionAppDelegate.self) private var appDelegate
    #endif

    init() {
        #if DEBUG
        let fixture = UITestFixture.current
        fixture?.resetFirstRunStateIfNeeded()
        fixture?.prepareRetentionCounts()
        if fixture?.resetsWhatsNewVersion == true {
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.whatsNewLastSeenVersion)
        }
        wasExistingUserAtLaunch =
            fixture?.whatsNewMode == "existing"
            || (fixture?.whatsNewMode != "fresh"
                && UserDefaults.standard.bool(forKey: AppStorageKeys.hasCompletedGoalSetup))
        #else
        wasExistingUserAtLaunch = UserDefaults.standard.bool(forKey: AppStorageKeys.hasCompletedGoalSetup)
        #endif
        #if DEBUG
        fixture?.prepareTips()
        #endif
        try? Tips.configure()
        MacroRingColorStorage.migrateLegacyStandardDefaultsToAppGroup()
        ReminderScheduler.migrateLegacyDailyHour(defaults: .standard)
        let entitlements = AppEntitlements()
        let sharingAuthService = SharingAuthService()
        #if DEBUG
        fixture?.apply(to: entitlements)
        #endif
        _entitlements = State(initialValue: entitlements)
        _purchaseStore = State(initialValue: PurchaseStore(entitlements: entitlements))
        _sharingAuthService = State(initialValue: sharingAuthService)
        _sharingSyncService = State(initialValue: Self.makeSharingSyncService(authService: sharingAuthService))
    }

    private static func makeSharingSyncService(authService: SharingAuthService) -> SharingSyncService {
        #if DEBUG
        if let fixture = UITestFixture.current { return fixture.makeSharingSyncService() }
        #endif
        return SharingSyncService(authService: authService)
    }

    /// UI-test fixtures script entitlements, so StoreKit must not overwrite them.
    private var usesLivePurchases: Bool {
        #if DEBUG
        UITestFixture.current == nil
        #else
        true
        #endif
    }

    /// Fixtures send return counts only when a test asks and points the worker at a loopback mock.
    private var reportsActiveDays: Bool {
        #if DEBUG
        guard let fixture = UITestFixture.current else { return true }
        return fixture.retentionCounts != nil
        #else
        true
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch launchState.phase {
                case .launching:
                    PlatformColors.groupedBackground
                case let .ready(modelContainer):
                    ZStack {
                        if shouldShowAppRoot {
                            AppRootView(
                                pendingOpenRequest: $pendingOpenRequest,
                                wasExistingUserAtLaunch: wasExistingUserAtLaunch
                            )
                            .modelContainer(modelContainer)
                            .transition(.opacity.animation(.easeOut(duration: 0.2).delay(0.12)))
                            .zIndex(0)
                        } else {
                            OnboardingFlow {
                                completeGoalSetup()
                            }
                            .modelContainer(modelContainer)
                            .transition(
                                .asymmetric(
                                    insertion: .identity,
                                    removal: reduceMotion ? .opacity : .move(edge: .bottom)
                                )
                                .animation(.easeOut(duration: 0.22))
                            )
                            .zIndex(1)
                        }
                    }
                    .background(PlatformColors.groupedBackground)
                case let .failed(message):
                    AppLaunchErrorView(message: message)
                }
            }
            #if DEBUG
            .overlay {
                if let mode = UITestFixture.current?.badgeGallery { BadgeGalleryFixture(mode: mode) }
            }
            #endif
            .environment(dayContext)
            .environment(entitlements)
            .environment(purchaseStore)
            .environment(sharingAuthService)
            .environment(sharingSyncService)
            .environment(healthKitService)
            .task {
                #if os(iOS)
                consumePendingQuickActionIfNeeded()
                consumeIntentOpenRequest()
                #endif
                if reportsActiveDays {
                    // Before onboarding can finish, so only a first launch on 1.5 or later starts a cohort. Never awaited.
                    activeDayReporter.recordFirstRunIfNeeded()
                    activeDayReporter.observeLogs()
                    activeDayReporter.runInBackground()
                }
                await launchState.start()
                refreshDayAndStartSharingDashboardSubscription()
                purchaseStore.onEntitlementsChanged = { await submitSharingEntitlementsIfEnabled() }
                if usesLivePurchases {
                    // Started, not awaited: attribution must never delay purchases or launch.
                    attributionReporter.runInBackground()
                    await purchaseStore.start()
                    await purchaseStore.loadProducts()
                }
                requestServiceRefresh()
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active else { return }
                refreshDayAndStartSharingDashboardSubscription()
                if reportsActiveDays { activeDayReporter.runInBackground() }
                guard usesLivePurchases else { return requestServiceRefresh() }
                attributionReporter.runInBackground()
                Task {
                    if purchaseStore.products.count != ProPlan.allCases.count {
                        await purchaseStore.loadProducts()
                    }
                    await purchaseStore.refreshEntitlements()
                    await purchaseStore.onEntitlementsChanged?()
                }
                requestServiceRefresh()
            }
            .onChange(of: proServiceEntitlements) { _, _ in
                requestServiceRefresh()
            }
            .onChange(of: entitlements.hasPro) { _, _ in
                if usesLivePurchases { attributionReporter.runInBackground() }
            }
            .onChange(of: hasCompletedGoalSetup) { _, _ in
                // A trial started during onboarding is held until the optional answer exists.
                if usesLivePurchases { attributionReporter.runInBackground() }
            }
            .onChange(of: isSharingDeviceEnabled) { _, _ in
                sharingSyncService.startDashboardSubscription(for: dayContext.today)
                Task { await submitSharingEntitlementsIfEnabled() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                refreshDayAndStartSharingDashboardSubscription()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemClockDidChange)) { _ in
                refreshDayAndStartSharingDashboardSubscription()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                refreshDayAndStartSharingDashboardSubscription()
            }
            .onReceive(NotificationCenter.default.publisher(for: .logEntryDidMutate)) { notification in
                Task {
                    if UserDefaults.standard.bool(forKey: AppStorageKeys.healthNutritionWriteEnabled),
                        case let .ready(container) = launchState.phase,
                        let id = notification.object as? String,
                        let uuid = UUID(uuidString: id),
                        let entry = Self.logEntry(id: uuid, in: container.mainContext)
                    {
                        await healthKitService.writeNutrition(for: entry)
                    }
                    requestServiceRefresh()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .logEntryDidDelete)) { notification in
                Task {
                    if let id = notification.object as? String, let uuid = UUID(uuidString: id) {
                        await healthKitService.deleteNutrition(for: uuid)
                    }
                    requestServiceRefresh()
                }
            }
            #if os(iOS)
            .onReceive(NotificationCenter.default.publisher(for: .appIntentOpenRequestPosted)) { _ in
                consumeIntentOpenRequest()
            }
            #endif
            .onReceive(NotificationCenter.default.publisher(for: .remindersDidChange)) { _ in
                requestServiceRefresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: .healthSettingsDidChange)) { _ in
                requestServiceRefresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: .dailyGoalsDidChange)) { _ in
                guard case let .ready(container) = launchState.phase else { return }
                sharingSyncService.syncAfterDailyTotalsChange(container: container)
            }
            .onOpenURL { url in
                pendingOpenRequest = nil
                DispatchQueue.main.async {
                    pendingOpenRequest = AppOpenRequest(url: url)
                }
            }
            #if os(iOS)
            .onReceive(appDelegate.$requestToken.dropFirst()) { _ in
                consumePendingQuickActionIfNeeded()
            }
            #endif
            .preferredColorScheme(fixtureColorScheme)
        }
    }

    private var shouldShowAppRoot: Bool {
        switch goalSetupDisplayMode {
        case .normal:
            hasCompletedGoalSetup
        case .forceOnLaunch:
            hasCompletedGoalSetup && didCompleteForcedGoalSetup
        }
    }

    private var fixtureColorScheme: ColorScheme? {
        #if DEBUG
        UITestFixture.current?.colorScheme == "dark" ? .dark : nil
        #else
        nil
        #endif
    }

    private var proServiceEntitlements: ProServiceEntitlements {
        ProServiceEntitlements(
            canImportHealthWeight: entitlements.canUse(.healthWeightImport),
            canUseMultipleReminders: entitlements.canUse(.multipleReminders)
        )
    }

    private static func logEntry(id: UUID, in context: ModelContext) -> LogEntry? {
        var descriptor = FetchDescriptor<LogEntry>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func completeGoalSetup() {
        withAnimation(.easeOut(duration: 0.22)) {
            hasCompletedGoalSetup = true
            didCompleteForcedGoalSetup = true
        }
    }

    private func refreshDayAndStartSharingDashboardSubscription() {
        dayContext.refresh()
        sharingSyncService.startDashboardSubscription(for: dayContext.today)
        if case let .ready(container) = launchState.phase {
            sharingSyncService.syncAfterDailyTotalsChange(container: container)
        }
    }

    private func submitSharingEntitlementsIfEnabled() async {
        guard sharingSyncService.isDeviceSharingEnabled else { return }
        for purchase in await purchaseStore.currentProPurchaseSubmissions() {
            do {
                try await sharingSyncService.submitPurchase(
                    signedTransaction: purchase.signedTransaction,
                    signedRenewalInfo: purchase.signedRenewalInfo,
                    transactionID: purchase.transactionID,
                    expiresAt: purchase.expiresAt
                )
            } catch {
                // Purchase state is retried after the next entitlement refresh.
            }
        }
    }

    private func refreshReminders() async {
        guard case let .ready(container) = launchState.phase else { return }
        await ReminderScheduler.refresh(container: container, hasPro: entitlements.canUse(.multipleReminders), calendar: .current)
        if entitlements.canUse(.healthWeightImport),
            UserDefaults.standard.bool(forKey: AppStorageKeys.healthWeightReadEnabled)
        {
            healthKitService.startWeightObservation(container: container)
        } else {
            healthKitService.stopWeightObservation()
        }
    }

    private func requestServiceRefresh() {
        reminderRefreshCoordinator.request { await refreshReminders() }
    }

    #if os(iOS)
    private func consumeIntentOpenRequest() {
        if let request = IntentOpenRequestMailbox.take() {
            pendingOpenRequest = request
        }
    }

    private func consumePendingQuickActionIfNeeded() {
        if let request = appDelegate.consumePendingRequest() {
            pendingOpenRequest = request
        }
    }
    #endif
}
