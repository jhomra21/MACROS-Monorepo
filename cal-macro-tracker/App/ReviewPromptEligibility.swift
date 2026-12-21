import Foundation

/// When MACROS may ask for an App Store review. Pure: every input is explicit.
/// Rules: https://developer.apple.com/design/human-interface-guidelines/ratings-and-reviews
enum ReviewPromptEligibility {
    static let minimumGap: TimeInterval = 90 * 24 * 60 * 60
    static let minimumLoggedDays = 3
    private static let windowDays = 90

    /// "1.5.2" and "1.5" are both slot "1.5". A full version stored by an older build maps to its own minor.
    static func slot(forVersion version: String) -> String? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard let major = parts.first.flatMap({ Int($0) }) else { return nil }
        let minor = parts.count > 1 ? Int(parts[1]) : 0
        guard let minor else { return nil }
        return "\(major).\(minor)"
    }

    static func isEligible(
        entryDays: [CalendarDay],
        today: CalendarDay,
        promptedVersion: String,
        lastRequestedAt: Date?,
        appVersion: String,
        now: Date,
        hadSessionProblem: Bool
    ) -> Bool {
        guard !hadSessionProblem, let appSlot = slot(forVersion: appVersion) else { return false }
        guard slot(forVersion: promptedVersion) != appSlot else { return false }
        guard lastRequestedAt.map({ now.timeIntervalSince($0) >= minimumGap }) ?? true else { return false }

        let cutoff = today.advanced(byDays: -(windowDays - 1)) ?? today
        let loggedDays = Set(entryDays.filter { $0 >= cutoff && $0 <= today })
        return loggedDays.count >= minimumLoggedDays
    }

    /// True when the entry just logged moved today's calories or protein from below its goal to at or above it.
    /// `added` is that entry's own nutrition (zero when it belongs to another day), so edits made earlier cannot fake a crossing.
    static func completesGoal(todayTotals: NutritionSnapshot, added: NutritionSnapshot, goals: MacroGoalsSnapshot) -> Bool {
        crosses(after: todayTotals.calories, added: added.calories, goal: goals.calorieGoal)
            || crosses(after: todayTotals.protein, added: added.protein, goal: goals.proteinGoalGrams)
    }

    /// A pending request waits for a quiet Today and for any moment card to leave, so the system sheet never lands on a card.
    static func canRequestNow(
        isPending: Bool, isTodayIdle: Bool, isPaywallPresented: Bool, isSceneActive: Bool, isMomentShowing: Bool
    ) -> Bool {
        isPending && isTodayIdle && !isPaywallPresented && isSceneActive && !isMomentShowing
    }

    static func isMoment(afterClosing badge: StreakBadge) -> Bool {
        badge == .oneWeek
    }

    private static func crosses(after: Double, added: Double, goal: Double) -> Bool {
        guard goal > 0 else { return false }
        return after - added < goal && after >= goal
    }
}
