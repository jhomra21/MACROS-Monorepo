import Foundation

/// Wording for the daily log reminder. Pure, so the choice of line is testable and never random.
enum ReminderCopy {
    /// Fixed line for the Pro meal reminders, which fire whether or not anything is logged.
    static let mealBody = "Take a moment to log your food."

    static let plainBodies = [
        mealBody,
        "A quick log keeps today on record.",
        "Got a minute? Add what you ate today.",
        "Log anything, even one snack. It all counts.",
        "No pressure. Add what you ate when you’re ready.",
        "Today’s log is open whenever you are.",
        "Small logs add up. Add one when you can."
    ]

    /// `day` is the day the streak would reach if the user logs.
    static func streakBodies(day: Int) -> [String] {
        [
            "Day \(day) is waiting. Log anything to keep it going.",
            "You’re on a \(day - 1)-day streak. Log anything to make it \(day).",
            "Day \(day) is one log away."
        ]
    }

    /// `streakDay` is nil unless a streak is open. `dayOrdinal` changes by one each calendar day, so the line varies day to day.
    static func body(streakDay: Int?, dayOrdinal: Int) -> String {
        let lines = streakDay.map(streakBodies(day:)) ?? plainBodies
        return lines[((dayOrdinal % lines.count) + lines.count) % lines.count]
    }

    /// The day number to mention for `day`, or nil when no streak of 2 or more days is still open for it.
    /// Only the day right after the last counted day qualifies: later days would claim a streak the user may already have lost.
    static func streakDay(for day: CalendarDay, summary: LoggingStreakSummary) -> Int? {
        guard summary.current >= 2, let last = summary.lastCountedDay, last.advanced(byDays: 1) == day else { return nil }
        return summary.current + 1
    }

    static func dayOrdinal(for date: Date, calendar: Calendar) -> Int {
        calendar.ordinality(of: .day, in: .era, for: date) ?? 0
    }
}
