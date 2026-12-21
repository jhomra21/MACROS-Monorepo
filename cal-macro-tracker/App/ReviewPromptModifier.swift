import StoreKit
import SwiftData
import SwiftUI
import os

extension Notification.Name {
    static let didSuccessfullyLogFood = Notification.Name("didSuccessfullyLogFood")
}

/// Asks for a review after two moments only: a log that completes the day's calorie or protein goal,
/// and closing the 7-day streak celebration. The request then waits for a quiet Today.
struct ReviewPromptModifier: ViewModifier {
    let celebration: StreakBadge?
    let isTodayIdle: Bool

    private static let logger = ReviewPromptLog.logger
    @Environment(\.modelContext) private var modelContext
    @Environment(AppDayContext.self) private var dayContext
    @Environment(PurchaseStore.self) private var purchaseStore
    @Environment(\.requestReview) private var requestReview
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppStorageKeys.reviewPromptedAppVersion) private var promptedVersion = ""
    @AppStorage(AppStorageKeys.reviewLastRequestedAt) private var lastRequestedAt = 0.0
    @AppStorage(AppStorageKeys.isProPaywallPresented) private var isPaywallPresented = false
    @State private var isRequestPending = false
    @State private var isMomentShowing = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                UserDefaults.standard.set(false, forKey: AppStorageKeys.isProPaywallPresented)
            }
            .onReceive(NotificationCenter.default.publisher(for: .didSuccessfullyLogFood)) { notification in
                guard completesGoal(loggedEntryID: notification.object as? String) else {
                    #if DEBUG
                    Self.logger.notice("Review moment skipped: log did not complete a goal.")
                    #endif
                    return
                }
                markPending(because: "log completed the day's goal")
            }
            .onReceive(NotificationCenter.default.publisher(for: .todayMomentVisibilityDidChange)) { notification in
                isMomentShowing = notification.object as? Bool ?? false
            }
            .onChange(of: celebration) { closed, current in
                guard current == nil, let closed, ReviewPromptEligibility.isMoment(afterClosing: closed) else { return }
                markPending(because: "7-day streak celebration closed")
            }
            .onChange(of: hasPurchaseError, initial: true) { _, hasError in
                if hasError { ReviewPromptSession.recordProblem("purchase or restore error") }
            }
            .task(id: canRequestReview) {
                guard canRequestReview else { return }
                // Wait at a natural stopping point, not in the log button's completion.
                // https://developer.apple.com/documentation/storekit/requesting-app-store-reviews
                #if DEBUG
                Self.logger.notice("Review request waiting for two seconds of idle Today.")
                #endif
                do {
                    try await Task.sleep(for: .seconds(2))
                } catch {
                    #if DEBUG
                    Self.logger.notice("Review idle wait cancelled; request remains pending.")
                    #endif
                    return
                }
                guard !Task.isCancelled, canRequestReview, isEligible else { return }
                promptedVersion = ReviewPromptEligibility.slot(forVersion: appVersion) ?? appVersion
                lastRequestedAt = Date.now.timeIntervalSince1970
                isRequestPending = false
                #if DEBUG
                Self.logger.notice("Requesting App Store review after two seconds of idle Today.")
                #endif
                requestReview()
            }
    }

    private var canRequestReview: Bool {
        ReviewPromptEligibility.canRequestNow(
            isPending: isRequestPending, isTodayIdle: isTodayIdle, isPaywallPresented: isPaywallPresented,
            isSceneActive: scenePhase == .active, isMomentShowing: isMomentShowing)
    }

    private func markPending(because moment: String) {
        let eligible = isEligible
        #if DEBUG
        Self.logger.notice("Review moment: \(moment, privacy: .public); eligible \(eligible, privacy: .public).")
        #endif
        if eligible { isRequestPending = true }
    }

    private var hasPurchaseError: Bool {
        if case .error? = purchaseStore.feedback { true } else { false }
    }

    private func completesGoal(loggedEntryID: String?) -> Bool {
        guard let loggedEntryID, let id = UUID(uuidString: loggedEntryID),
            let entries = try? modelContext.fetch(LogEntryQuery.descriptor(for: dayContext.today)),
            let goalRecords = try? modelContext.fetch(FetchDescriptor<DailyGoals>())
        else { return false }
        let added = entries.first { $0.id == id }.map { NutritionSnapshot.totals(for: [$0]) } ?? .zero
        return ReviewPromptEligibility.completesGoal(
            todayTotals: NutritionSnapshot.totals(for: entries),
            added: added,
            goals: MacroGoalsSnapshot(goals: DailyGoals.activeRecord(from: goalRecords))
        )
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private var isEligible: Bool {
        let calendar = dayContext.today.resolvedCalendar
        guard let start = calendar.date(byAdding: .day, value: -90, to: dayContext.today.startDate) else { return false }
        let descriptor = LogEntryQuery.descriptor(start: start, end: dayContext.today.dayInterval.end)
        guard let entries = try? modelContext.fetch(descriptor) else { return false }

        return ReviewPromptEligibility.isEligible(
            entryDays: entries.map { CalendarDay(date: $0.dateLogged, calendar: calendar) },
            today: dayContext.today,
            promptedVersion: promptedVersion,
            lastRequestedAt: lastRequestedAt == 0 ? nil : Date(timeIntervalSince1970: lastRequestedAt),
            appVersion: appVersion,
            now: .now,
            hadSessionProblem: ReviewPromptSession.hadProblem
        )
    }
}
