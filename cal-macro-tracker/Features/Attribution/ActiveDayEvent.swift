import Foundation

/// The anonymous return count. There is deliberately no date, country, device, app version or install ID: only which day
/// it was and the UTC Monday of the install week.
nonisolated struct ActiveDayEvent: Encodable, Equatable, Sendable {
    let v = 1
    let event = "active_day"
    let day: Int
    let cohortWeek: String
}
