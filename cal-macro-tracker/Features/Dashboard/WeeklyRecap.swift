import Foundation

/// Last week at a glance, shown on Mondays. Built from the days that have food, so a quiet week is not a failing one.
/// Every day is judged against the goals passed in, which are today's goals, not the ones that applied that week.
struct WeeklyRecap: Equatable {
    let weekStart: CalendarDay
    let daysLogged: Int
    let averageCalories: Double
    let calorieGoal: Double
    let calorieGoalDays: Int
    let proteinGoalDays: Int
    let streakDays: Int
    /// At least one of the calorie and protein goals is set, so the goal lines mean something.
    let hasGoals: Bool

    /// `dayTotals` holds one entry per day with food. Returns nil when the week has none.
    static func make(
        weekStart: CalendarDay, dayTotals: [NutritionSnapshot], goals: MacroGoalsSnapshot, streakDays: Int = 0
    ) -> WeeklyRecap? {
        guard !dayTotals.isEmpty else { return nil }
        let calories = dayTotals.reduce(0) { $0 + $1.calories }
        return WeeklyRecap(
            weekStart: weekStart,
            daysLogged: dayTotals.count,
            averageCalories: calories / Double(dayTotals.count),
            calorieGoal: goals.calorieGoal,
            calorieGoalDays: dayTotals.filter { MacroGoalRange.contains(consumed: $0.calories, goal: goals.calorieGoal) }.count,
            proteinGoalDays: dayTotals.filter { MacroGoalRange.proteinGoalReached(totals: $0, goals: goals) }.count,
            streakDays: streakDays,
            hasGoals: goals.calorieGoal > 0 || goals.proteinGoalGrams > 0
        )
    }

    /// Monday of the week before `today`'s week. Weeks run Monday to Sunday, as in the streak card.
    static func lastWeekStart(before today: CalendarDay) -> CalendarDay? {
        mondayOfWeek(containing: today)?.advanced(byDays: -7)
    }

    /// Monday of the Monday-to-Sunday week that holds `day`.
    static func mondayOfWeek(containing day: CalendarDay) -> CalendarDay? {
        let sinceMonday = (day.resolvedCalendar.component(.weekday, from: day.startDate) + 5) % 7
        return day.advanced(byDays: -sinceMonday)
    }

    static func isMonday(_ today: CalendarDay) -> Bool {
        today.resolvedCalendar.component(.weekday, from: today.startDate) == 2
    }

    /// Groups entries by local day and totals each day that has food.
    static func dayTotals(of entries: [LogEntry], calendar: Calendar) -> [NutritionSnapshot] {
        Dictionary(grouping: entries) { CalendarDay(date: $0.dateLogged, calendar: calendar) }
            .values.map(NutritionSnapshot.totals(for:))
    }
}
