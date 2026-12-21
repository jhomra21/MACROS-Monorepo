import Foundation

/// The optional Monday notification that opens last week's recap. It is not a meal reminder: it has its own ids and
/// never takes one of the reminder slots. Pure, so the schedule is testable.
enum WeeklyRecapReminder {
    static let identifierPrefix = "recap.weekly."
    static let title = "Your week"
    /// Static on purpose: numbers could be stale by the time the notification fires.
    static let body = "Your week in MACROS is ready."
    static let defaultHour = 9
    static let openRequestValue = "weekly-recap"

    struct Occurrence: Equatable {
        /// Monday of the week the recap covers, the same week key the Today card uses.
        let weekStart: CalendarDay
        let fireDate: Date
        var identifier: String { identifierPrefix + weekStart.sharingDayKey }
    }

    /// Mondays still ahead whose previous week has at least one log by `now`. Only this week's Monday and the next are
    /// candidates: a Monday two weeks out follows a week that has not happened, so it can have no logs yet.
    static func upcoming(now: Date, hour: Int, minute: Int, loggedDates: [Date], calendar: Calendar) -> [Occurrence] {
        let today = CalendarDay(date: now, calendar: calendar)
        guard let thisMonday = WeeklyRecap.mondayOfWeek(containing: today) else { return [] }
        let loggedDays = Set(loggedDates.filter { $0 <= now }.map { CalendarDay(date: $0, calendar: calendar) })
        return (0...1).compactMap { weeks -> Occurrence? in
            guard let weekEnd = thisMonday.advanced(byDays: 7 * weeks), let weekStart = weekEnd.advanced(byDays: -7) else { return nil }
            var parts = calendar.dateComponents([.year, .month, .day], from: weekEnd.startDate)
            parts.hour = hour
            parts.minute = minute
            guard let fire = calendar.date(from: parts), fire > now else { return nil }
            let hasLog = (0..<7).contains { weekStart.advanced(byDays: $0).map(loggedDays.contains) ?? false }
            return hasLog ? Occurrence(weekStart: weekStart, fireDate: fire) : nil
        }
    }
}
