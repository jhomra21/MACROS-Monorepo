import Foundation

/// Last week at a glance, shown on Mondays. Built from the days that have food, so a quiet week is not a failing one.
struct WeeklyRecap: Equatable {
    let weekStart: CalendarDay
    let daysLogged: Int
    let averageCalories: Double
    let calorieGoal: Double
    let proteinGoalDays: Int

    /// `dayTotals` holds one entry per day with food. Returns nil when the week has none.
    static func make(weekStart: CalendarDay, dayTotals: [NutritionSnapshot], goals: MacroGoalsSnapshot) -> WeeklyRecap? {
        guard !dayTotals.isEmpty else { return nil }
        let calories = dayTotals.reduce(0) { $0 + $1.calories }
        return WeeklyRecap(
            weekStart: weekStart,
            daysLogged: dayTotals.count,
            averageCalories: calories / Double(dayTotals.count),
            calorieGoal: goals.calorieGoal,
            proteinGoalDays: dayTotals.filter { MacroGoalRange.proteinGoalReached(totals: $0, goals: goals) }.count
        )
    }

    /// Monday of the week before `today`'s week. Weeks run Monday to Sunday, as in the streak card.
    static func lastWeekStart(before today: CalendarDay) -> CalendarDay? {
        let calendar = today.resolvedCalendar
        let sinceMonday = (calendar.component(.weekday, from: today.startDate) + 5) % 7
        return today.advanced(byDays: -(sinceMonday + 7))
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
