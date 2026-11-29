import ConvexMobile
import CryptoKit
import Foundation
import SwiftData

/// Which earned badge the circle sees. Stored as a string so it survives new badges and backups.
enum SharingBadgeChoice: Equatable, Hashable {
    /// The default: whatever the highest earned badge is now, so a newly earned badge shows without a visit to settings.
    case highest
    case none
    case badge(StreakBadge)

    init(storedValue: String?) {
        switch storedValue {
        case "none": self = .none
        case let value?: self = Int(value).flatMap(StreakBadge.init(rawValue:)).map(Self.badge) ?? .highest
        case nil: self = .highest
        }
    }

    var storedValue: String {
        switch self {
        case .highest: "highest"
        case .none: "none"
        case let .badge(badge): String(badge.days)
        }
    }

    /// A chosen badge that is not earned (restored settings, an edited preference) falls back to the highest earned one,
    /// never to a badge the person has not reached.
    func resolve(earned: [StreakBadge]) -> StreakBadge? {
        switch self {
        case .none: nil
        case .highest: earned.last
        case let .badge(badge): earned.contains(badge) ? badge : earned.last
        }
    }
}

/// What this device tells the server to show people who can see its macros. Computed from the local logs only.
struct SharingRecognitionPayload: Equatable {
    let day: String
    let badgeDays: Int?
    let streakDays: Int?

    var isEmpty: Bool { badgeDays == nil && streakDays == nil }

    /// A streak of one day is not shown, matching the Today streak line.
    static func make(
        day: String,
        summary: LoggingStreakSummary,
        highestEarnedDays: Int,
        choice: SharingBadgeChoice,
        hidesStreak: Bool
    ) -> Self {
        let earned = StreakBadge.earned(best: summary.best, highestEarnedDays: highestEarnedDays)
        let streak = summary.current > 1 && !hidesStreak ? min(summary.current, SharedRecognition.maximumStreakDays) : nil
        return Self(day: day, badgeDays: choice.resolve(earned: earned)?.days, streakDays: streak)
    }

    /// Self when it differs from what was sent or tried and either has something to show or must clear something sent earlier.
    func ifNeedsSending(sent: Self?, attempted: Self?, mayBeOnServer: Bool) -> Self? {
        guard self != sent, self != attempted else { return nil }
        let somethingToClear = sent.map { !$0.isEmpty } ?? mayBeOnServer
        return !isEmpty || somethingToClear ? self : nil
    }

    var convexArguments: [String: ConvexEncodable?] {
        var arguments: [String: ConvexEncodable?] = ["day": day]
        if let badgeDays { arguments["badgeDays"] = Double(badgeDays) }
        if let streakDays { arguments["streakDays"] = Double(streakDays) }
        return arguments
    }

    var stableHash: String {
        let input = [day, badgeDays.map(String.init) ?? "-", streakDays.map(String.init) ?? "-"].joined(separator: "|")
        return SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
