import Foundation

/// The rules for which days count. Pure: every input is explicit.
nonisolated enum ActiveDayRule {
    static let countedDays: Set<Int> = [0, 1, 7, 30]
    /// Matches the worker, which accepts a day up to 37 days after the Monday of the install week.
    static let retryDaysAfterCohortWeek = 37

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// The UTC Monday of the week that holds `date`.
    static func cohortWeek(forInstallAt date: Date) -> String {
        let sinceMonday = (utc.component(.weekday, from: date) + 5) % 7
        let monday = utc.date(byAdding: .day, value: -sinceMonday, to: utc.startOfDay(for: date)) ?? date
        return dayKey(monday, calendar: utc)
    }

    /// Local calendar days from the install day to today. Negative when the clock is before the install day.
    static func dayNumber(installDay: String, now: Date, calendar: Calendar) -> Int? {
        let parts = installDay.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let install = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        return calendar.dateComponents([.day], from: install, to: calendar.startOfDay(for: now)).day
    }

    static func isExpired(cohortWeek: String, now: Date) -> Bool {
        let parts = cohortWeek.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let monday = utc.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
            let last = utc.date(byAdding: .day, value: retryDaysAfterCohortWeek, to: monday)
        else { return true }
        return dayKey(now, calendar: utc) > dayKey(last, calendar: utc)
    }
}

/// Reports one anonymous count on the first log of day 0, 1, 7 and 30 after an install that began on 1.5 or later.
/// Logging and launch never wait for it: callers use `logInBackground()` and `runInBackground()`. It must never read
/// entitlements or purchases.
@MainActor
final class ActiveDayReporter {
    private let store: ActiveDayStore
    private let send: (ActiveDayEvent) async -> SendResult
    private let hasCompletedOnboarding: () -> Bool
    private let now: () -> Date
    private let calendar: Calendar
    private var runTask: Task<Void, Never>?
    private var needsAnotherRun = false
    private var logObserver: NSObjectProtocol?

    init(
        store: ActiveDayStore = ActiveDayStore(),
        send: @escaping (ActiveDayEvent) async -> SendResult = AttributionEventClient.send,
        hasCompletedOnboarding: @escaping () -> Bool,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current
    ) {
        self.store = store
        self.send = send
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.now = now
        self.calendar = calendar
    }

    /// Call at every launch, before onboarding can finish. Only a first launch that has not finished onboarding starts a
    /// cohort, so a user who upgrades from 1.4.x is never counted.
    func recordFirstRunIfNeeded() {
        guard !store.hasDecidedCohort else { return }
        store.hasDecidedCohort = true
        guard !hasCompletedOnboarding() else { return }
        let date = now()
        store.cohort = ActiveDayCohort(
            installDay: ActiveDayRule.dayKey(date, calendar: calendar),
            cohortWeek: ActiveDayRule.cohortWeek(forInstallAt: date))
    }

    /// Only a single-entry log reaches here (`.didSuccessfullyLogFood`), never a backup import.
    func observeLogs(center: NotificationCenter = .default) {
        guard logObserver == nil else { return }
        logObserver = center.addObserver(forName: .didSuccessfullyLogFood, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.logInBackground() }
        }
    }

    func recordLog() {
        guard hasCompletedOnboarding(), let cohort = store.cohort,
            let day = ActiveDayRule.dayNumber(installDay: cohort.installDay, now: now(), calendar: calendar),
            ActiveDayRule.countedDays.contains(day),
            !store.reportedDays.contains(day)
        else { return }
        store.pendingDays.insert(day)
    }

    /// Sends pending days oldest first. A 2xx or 400 is final; anything else leaves the day pending for the next trigger.
    func flushPending() async {
        guard hasCompletedOnboarding(), let cohort = store.cohort else { return }
        if ActiveDayRule.isExpired(cohortWeek: cohort.cohortWeek, now: now()) {
            store.pendingDays = []
            return
        }
        for day in store.pendingDays.sorted() {
            let event = ActiveDayEvent(day: day, cohortWeek: cohort.cohortWeek)
            switch await send(event) {
            case .accepted, .rejected:
                store.pendingDays.remove(day)
                store.reportedDays.insert(day)
            case .retryLater:
                return
            }
        }
    }

    /// A call that arrives while a run is going asks it to go round once more.
    @discardableResult
    func runInBackground() -> Task<Void, Never> {
        if let runTask {
            needsAnotherRun = true
            return runTask
        }
        let task = Task {
            repeat {
                needsAnotherRun = false
                await flushPending()
            } while needsAnotherRun && !Task.isCancelled
            runTask = nil
        }
        runTask = task
        return task
    }

    func logInBackground() {
        recordLog()
        runInBackground()
    }
}
