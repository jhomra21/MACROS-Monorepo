import SwiftData
import SwiftUI
import TipKit
import UserNotifications

extension EnvironmentValues {
    /// True while Today is quiet: no tutorial, sheet, pushed screen, What's New, badge sheet or paywall.
    /// Set once by the app root so a moment never lands on top of another presentation.
    @Entry var canShowTodayMoments = false
}

extension Notification.Name {
    /// Posted with a Bool object when a moment card appears or leaves Today. TipKit parameters cannot drive SwiftUI updates.
    static let todayMomentVisibilityDidChange = Notification.Name("todayMomentVisibilityDidChange")
}

/// The streak line, plus the logic that decides which moment is due. The moment itself is published through
/// `moment` and drawn by the dashboard as its own list row (`TodayMomentRow`): inside the ring row, its height change
/// made the collection view resize the cell at once while the content inside it animated, so the rings jumped down.
/// One streak query feeds both.
struct TodayStreakSection: View {
    @Binding var moment: TodayMoment?
    let today: CalendarDay
    let isViewingToday: Bool
    let goals: MacroGoalsSnapshot
    let onOpenInsights: () -> Void
    /// Called when a goal moment lands. `shinesProtein` is true when the protein goal itself was reached.
    let onGoalMoment: (_ shinesProtein: Bool) -> Void
    /// Called once, for a user who never saw the onboarding page, when no moment is due and Today is quiet.
    let onShowHomeScreenGuide: () -> Void

    var body: some View {
        LoggingStreakReader(today: today) { summary, earnedBadges in
            VStack(spacing: 0) {
                LoggingStreakLine(summary: summary, earnedBadges: earnedBadges, onOpenInsights: onOpenInsights)
                LogEntryDaySnapshotReader(day: today) { snapshot in
                    if isViewingToday { DayCompleteLine(totals: snapshot.totals, goals: goals) }
                    TodayMomentSlot(
                        moment: $moment,
                        today: today,
                        isViewingToday: isViewingToday,
                        totals: snapshot.totals,
                        goals: goals,
                        summary: summary,
                        onGoalMoment: onGoalMoment,
                        onShowHomeScreenGuide: onShowHomeScreenGuide
                    )
                }
            }
        }
    }
}

/// The moment card as its own dashboard list row, so inserting or dismissing it moves only the rows below.
struct TodayMomentRow: View {
    let moment: TodayMoment
    @Binding var current: TodayMoment?
    let onOpenInsights: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppStorageKeys.weeklyRecapReminderEnabled) private var recapReminderOn = false
    @State private var showsHowStreaksWork = false

    /// One transaction for the card and the rows below it, so they glide together instead of the list jumping.
    static func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.4)
    }

    private var recapReminderOffer: (() -> Void)? {
        guard !recapReminderOn else { return nil }
        return { offerRecapReminder() }
    }

    var body: some View {
        TodayMomentCard(
            moment: moment,
            onDismiss: { withAnimation(Self.animation(reduceMotion: reduceMotion)) { current = nil } },
            onShowHowStreaksWork: { showsHowStreaksWork = true },
            onOpenInsights: onOpenInsights,
            onOfferRecapReminder: recapReminderOffer
        )
        .sheet(isPresented: $showsHowStreaksWork) { HowStreaksWorkSheet() }
        #if DEBUG
        .overlay(alignment: .bottomLeading) {
            Color.clear.frame(width: 1, height: 1)
            .accessibilityElement()
            .accessibilityLabel("Moment sound log")
            .accessibilityValue("moment-sound-count: \(CelebrationSound.debugPlayCount)")
            .accessibilityIdentifier("moment-sound-log")
        }
        #endif
    }
}

extension TodayMomentRow {
    /// The system permission prompt appears only here, after the person taps. Declining leaves the setting off.
    private func offerRecapReminder() {
        Task {
            let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
            recapReminderOn = true
            NotificationCenter.default.post(name: .remindersDidChange, object: nil)
        }
    }
}

/// Draws nothing. It owns when a moment becomes due and publishes it through the binding.
private struct TodayMomentSlot: View {
    @Binding var moment: TodayMoment?
    let today: CalendarDay
    let isViewingToday: Bool
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let summary: LoggingStreakSummary
    let onGoalMoment: (Bool) -> Void
    let onShowHomeScreenGuide: () -> Void

    @Environment(\.canShowTodayMoments) private var isTodayQuiet
    @Environment(\.todayTipGroup) private var tipGroup
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppStorageKeys.todayMomentsSeen) private var seenStored = ""
    @AppStorage(AppStorageKeys.hasSeenHomeScreenGuide) private var hasSeenHomeScreenGuide = false
    @AppStorage(AppStorageKeys.weeklyRecapRequested) private var recapRequested = false
    @State private var didBaselineGoals = false

    /// Everything that can make a new moment due. The slot re-checks when any of it changes.
    private struct Trigger: Equatable {
        let canShow: Bool
        let totals: NutritionSnapshot
        let streak: TodayMomentContext.Streak
        let seen: String
        let isShowingMoment: Bool
        let recapRequested: Bool
    }

    /// A tip that is up has the screen; the moment waits for it. A moment is about today, so it also waits while another day is shown.
    private var canShow: Bool { isTodayQuiet && isViewingToday && tipGroup?.currentTip == nil }

    private var streak: TodayMomentContext.Streak {
        TodayMomentContext.Streak(
            current: summary.current,
            best: summary.best,
            totalLoggedDays: summary.totalLoggedDays,
            loggedToday: summary.lastCountedDay == today
        )
    }

    var body: some View {
        Color.clear
            .frame(height: 0)
            .accessibilityHidden(true)
            .onAppear(perform: baselineGoalMoments)
            .onChange(of: isViewingToday && moment != nil, initial: true) { _, isShowing in
                TodayTipGate.isMomentShowing = isShowing
                NotificationCenter.default.post(name: .todayMomentVisibilityDidChange, object: isShowing)
            }
            .onChange(of: today) { _, _ in moment = nil }
            .task(
                id: Trigger(
                    canShow: canShow, totals: totals, streak: streak, seen: seenStored, isShowingMoment: moment != nil,
                    recapRequested: recapRequested)
            ) {
                await presentWhenDue()
            }
    }

    /// A goal already met when Today first opens was not reached just now, so it is remembered without a card.
    private func baselineGoalMoments() {
        guard !didBaselineGoals else { return }
        didBaselineGoals = true
        let keys = TodayMomentPlanner.goalKeysAlreadyReached(makeContext(recap: nil))
        guard !keys.isEmpty else { return }
        seenStored = TodayMomentSeen(stored: seenStored).inserting(keys).stored
    }

    /// One bounded wait, cancelled with the task whenever the inputs change or Today stops being quiet. It lets the
    /// ring finish moving and the badge sheet, which appears one second after a log, go first.
    private func presentWhenDue() async {
        if recapRequested {
            presentRequestedRecap()
            return
        }
        guard canShow, moment == nil else { return }
        do { try await Task.sleep(for: .milliseconds(1_200)) } catch { return }
        guard canShow, moment == nil else { return }
        let context = makeContext(recap: dueRecap())
        guard let next = TodayMomentPlanner.next(context) else {
            presentHomeScreenGuideIfDue()
            return
        }
        show(next, in: context)
    }

    /// A tapped recap notification skips the quiet wait and the Monday check, but not the seen check, so the card
    /// never shows twice for a week. It still waits for a quiet Today: the app root closes sheets before it asks.
    private func presentRequestedRecap() {
        guard canShow else { return }
        recapRequested = false
        let context = makeContext(recap: dueRecap(ignoringDay: true))
        guard let recap = context.recap else { return }
        show(.weeklyRecap(recap), in: context)
    }

    private func show(_ next: TodayMoment, in context: TodayMomentContext) {
        seenStored =
            TodayMomentSeen(stored: seenStored)
            .inserting(TodayMomentPlanner.keysToMarkSeen(next, in: context)).stored
        withAnimation(TodayMomentRow.animation(reduceMotion: reduceMotion)) { moment = next }
        announce(next)
        switch next {
        case .dayComplete:
            onGoalMoment(TodayMomentPlanner.reachesProteinGoal(next, in: context))
            CelebrationSound.play(.streak)
        case .balancedDay, .proteinGoal:
            onGoalMoment(TodayMomentPlanner.reachesProteinGoal(next, in: context))
        case .streakNote:
            CelebrationSound.play(.streak)
        default:
            break
        }
    }

    /// Existing users get the guide once, after three logged days. Marked seen first so it can never repeat.
    private func presentHomeScreenGuideIfDue() {
        guard !hasSeenHomeScreenGuide, summary.totalLoggedDays >= 3, allowsHomeScreenGuide else { return }
        hasSeenHomeScreenGuide = true
        onShowHomeScreenGuide()
    }

    /// UI fixtures keep it off unless a test asks, so the sheet never covers unrelated checks.
    private var allowsHomeScreenGuide: Bool {
        #if DEBUG
        return UITestFixture.current?.showsHomeScreenGuide ?? true
        #else
        return true
        #endif
    }

    private func announce(_ moment: TodayMoment) {
        AccessibilityNotification.Announcement("\(moment.title) \(moment.detail)").post()
    }

    private func makeContext(recap: WeeklyRecap?) -> TodayMomentContext {
        TodayMomentContext(
            today: today,
            totals: totals,
            goals: goals,
            streak: streak,
            recap: recap,
            seen: TodayMomentSeen(stored: seenStored)
        )
    }

    /// Last week's recap on Mondays, once, when the week has any food in it.
    private func dueRecap(ignoringDay: Bool = false) -> WeeklyRecap? {
        guard ignoringDay || isRecapDay, let start = WeeklyRecap.lastWeekStart(before: today), let end = start.advanced(byDays: 7) else {
            return nil
        }
        let seen = TodayMomentSeen(stored: seenStored)
        guard !seen.contains("recap:\(start.sharingDayKey)") else { return nil }
        let entries = (try? modelContext.fetch(LogEntryQuery.descriptor(start: start.startDate, end: end.startDate))) ?? []
        return WeeklyRecap.make(
            weekStart: start,
            dayTotals: WeeklyRecap.dayTotals(of: entries, calendar: today.resolvedCalendar),
            goals: goals,
            streakDays: summary.current
        )
    }

    private var isRecapDay: Bool {
        #if DEBUG
        if let fixture = UITestFixture.current { return fixture.forcesMondayRecap }
        #endif
        return WeeklyRecap.isMonday(today)
    }
}
