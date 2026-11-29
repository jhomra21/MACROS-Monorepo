import Foundation

nonisolated enum StreakBadge: Int, CaseIterable, Identifiable {
    case oneWeek = 7
    case oneMonth = 30
    case threeMonths = 90
    case sixMonths = 180
    case oneYear = 365

    var id: Int { rawValue }
    var days: Int { rawValue }

    var title: String {
        switch self {
        case .oneWeek: "One Week"
        case .oneMonth: "One Month"
        case .threeMonths: "Three Months"
        case .sixMonths: "Six Months"
        case .oneYear: "One Year"
        }
    }

    /// Concentric rings drawn on the medallion.
    var ringCount: Int {
        switch self {
        case .oneWeek: 1
        case .oneMonth: 2
        case .threeMonths, .sixMonths, .oneYear: 3
        }
    }

    /// Badges are permanent: `highestEarnedDays` is the persisted threshold, so a lower recomputed best never removes one.
    static func earned(best: Int, highestEarnedDays: Int) -> [StreakBadge] {
        let reached = max(best, highestEarnedDays)
        return allCases.filter { $0.days <= reached }
    }
}
