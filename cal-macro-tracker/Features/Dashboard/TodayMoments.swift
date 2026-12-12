import Foundation

/// The 90% to 110% band that counts as "in range" for a macro on the balanced-day moment.
enum MacroGoalRange {
    static let lowerRatio = 0.9
    static let upperRatio = 1.1
    private static let tolerance = 1e-9

    static func contains(consumed: Double, goal: Double) -> Bool {
        guard goal > 0 else { return false }
        let ratio = consumed / goal
        return ratio >= lowerRatio - tolerance && ratio <= upperRatio + tolerance
    }

    /// Protein, carbs and fat are each within the band. Calories are never part of a goal moment.
    static func allMacrosInRange(totals: NutritionSnapshot, goals: MacroGoalsSnapshot) -> Bool {
        MacroMetric.allCases.allSatisfy { metric in
            contains(consumed: metric.value(from: totals), goal: metric.goal(from: goals))
        }
    }

    static func proteinGoalReached(totals: NutritionSnapshot, goals: MacroGoalsSnapshot) -> Bool {
        goals.proteinGoalGrams > 0 && totals.protein >= goals.proteinGoalGrams
    }
}

/// One small note on Today. At most one is on screen at a time.
enum TodayMoment: Equatable, Identifiable {
    case balancedDay
    case proteinGoal
    case firstLog
    case welcomeBack(best: Int)
    case streakNote(days: Int)
    case weeklyRecap(WeeklyRecap)

    var id: String {
        switch self {
        case .balancedDay: "balancedDay"
        case .proteinGoal: "proteinGoal"
        case .firstLog: "firstLog"
        case let .welcomeBack(best): "welcomeBack-\(best)"
        case let .streakNote(days): "streakNote-\(days)"
        case .weeklyRecap: "weeklyRecap"
        }
    }
}

/// The moments already shown, stored as comma separated keys so they live in UserDefaults.
struct TodayMomentSeen: Equatable {
    private static let limit = 80
    private(set) var keys: [String]

    init(stored: String) {
        keys = stored.split(separator: ",").map(String.init)
    }

    var stored: String { keys.joined(separator: ",") }

    func contains(_ key: String) -> Bool { keys.contains(key) }

    func inserting(_ newKeys: [String]) -> TodayMomentSeen {
        var copy = self
        for key in newKeys where !copy.keys.contains(key) { copy.keys.append(key) }
        if copy.keys.count > Self.limit { copy.keys.removeFirst(copy.keys.count - Self.limit) }
        return copy
    }
}

struct TodayMomentContext {
    struct Streak: Equatable {
        let current: Int
        let best: Int
        let totalLoggedDays: Int
        /// A food counted toward the streak is logged today.
        let loggedToday: Bool
    }

    let today: CalendarDay
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let streak: Streak
    /// Present only on the day the recap is offered.
    let recap: WeeklyRecap?
    let seen: TodayMomentSeen
}

enum TodayMomentPlanner {
    /// Streak days that get a note. Day 1 is the first-food card and 7 is the Bronze badge sheet.
    static let streakNoteDays = [3, 5]

    /// The first unseen moment, in priority order. Goal moments come first because they happen right after a log.
    static func next(_ context: TodayMomentContext) -> TodayMoment? {
        candidates(context).first { !context.seen.contains(seenKey(for: $0, in: context)) }
    }

    /// What to remember once `moment` is shown. A balanced day also covers the protein note, so the two never repeat.
    static func keysToMarkSeen(_ moment: TodayMoment, in context: TodayMomentContext) -> [String] {
        var keys = [seenKey(for: moment, in: context)]
        if moment == .balancedDay, MacroGoalRange.proteinGoalReached(totals: context.totals, goals: context.goals) {
            keys.append(seenKey(for: .proteinGoal, in: context))
        }
        return keys
    }

    /// Goal moments that already hold when Today first appears. They are marked seen without a card,
    /// so only a goal reached while the app is open is celebrated.
    static func goalKeysAlreadyReached(_ context: TodayMomentContext) -> [String] {
        [TodayMoment.balancedDay, .proteinGoal].filter { isMet($0, in: context) }.map { seenKey(for: $0, in: context) }
    }

    /// Haptic and ring shine belong to a protein goal that is actually reached.
    static func reachesProteinGoal(_ moment: TodayMoment, in context: TodayMomentContext) -> Bool {
        switch moment {
        case .proteinGoal, .balancedDay:
            MacroGoalRange.proteinGoalReached(totals: context.totals, goals: context.goals)
        default:
            false
        }
    }

    static func seenKey(for moment: TodayMoment, in context: TodayMomentContext) -> String {
        let day = context.today.sharingDayKey
        return switch moment {
        case .balancedDay: "balanced:\(day)"
        case .proteinGoal: "protein:\(day)"
        case .firstLog: "firstLog"
        case .welcomeBack: "welcomeBack:\(day)"
        case let .streakNote(days): "streak\(days):\(day)"
        case .weeklyRecap: "recap:\(context.recap?.weekStart.sharingDayKey ?? day)"
        }
    }

    private static func candidates(_ context: TodayMomentContext) -> [TodayMoment] {
        var list: [TodayMoment] = [.balancedDay, .proteinGoal, .firstLog]
        let streak = context.streak
        if streak.loggedToday, streak.current == 1, streak.best >= 2, streak.totalLoggedDays > 1 {
            list.append(.welcomeBack(best: streak.best))
        }
        if streak.loggedToday, streakNoteDays.contains(streak.current) {
            list.append(.streakNote(days: streak.current))
        }
        if let recap = context.recap { list.append(.weeklyRecap(recap)) }
        return list.filter { isMet($0, in: context) }
    }

    private static func isMet(_ moment: TodayMoment, in context: TodayMomentContext) -> Bool {
        switch moment {
        case .balancedDay:
            MacroGoalRange.allMacrosInRange(totals: context.totals, goals: context.goals)
        case .proteinGoal:
            MacroGoalRange.proteinGoalReached(totals: context.totals, goals: context.goals)
        case .firstLog:
            context.streak.loggedToday && context.streak.totalLoggedDays == 1
        default:
            true
        }
    }
}
