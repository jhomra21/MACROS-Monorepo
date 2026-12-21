import Foundation

/// The install week and the day-by-day progress kept on the device. Nothing here leaves the phone except the event body.
struct ActiveDayStore {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Nil for an install that began before 1.5 and for a first launch that is not finished.
    var cohort: ActiveDayCohort? {
        get {
            defaults.data(forKey: AppStorageKeys.retentionCohort)
                .flatMap { try? JSONDecoder().decode(ActiveDayCohort.self, from: $0) }
        }
        nonmutating set {
            defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: AppStorageKeys.retentionCohort)
        }
    }

    /// Set at the first launch of 1.5 whether or not a cohort was stored, so a later launch cannot start one.
    var hasDecidedCohort: Bool {
        get { defaults.bool(forKey: AppStorageKeys.retentionCohortDecided) }
        nonmutating set { defaults.set(newValue, forKey: AppStorageKeys.retentionCohortDecided) }
    }

    var pendingDays: Set<Int> {
        get { days(forKey: AppStorageKeys.pendingActiveDays) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: AppStorageKeys.pendingActiveDays) }
    }

    var reportedDays: Set<Int> {
        get { days(forKey: AppStorageKeys.reportedActiveDays) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: AppStorageKeys.reportedActiveDays) }
    }

    private func days(forKey key: String) -> Set<Int> {
        Set((defaults.array(forKey: key) as? [Int]) ?? [])
    }
}

struct ActiveDayCohort: Codable, Equatable, Sendable {
    /// Local calendar day of the first launch, `yyyy-MM-dd`. Never leaves the phone.
    let installDay: String
    /// UTC Monday of the install week, `yyyy-MM-dd`. This is the only date that is sent.
    let cohortWeek: String
}
