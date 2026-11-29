import Foundation

/// The streak badge and logging streak a person chose to show, as the server returns them.
///
/// `day` is the owner-local day the values were computed for, so a viewer can say "as of" instead of implying today.
/// Decoding drops values the app cannot draw (an unknown badge, an out-of-range streak) rather than failing the
/// dashboard they arrive in.
nonisolated struct SharedRecognition: Codable, Equatable, Sendable {
    static let maximumStreakDays = 3_660

    let day: String
    let badgeDays: Int?
    let streakDays: Int?

    init(day: String, badgeDays: Int?, streakDays: Int?) {
        self.day = day
        self.badgeDays = badgeDays.flatMap { StreakBadge(rawValue: $0) }?.days
        self.streakDays = streakDays.flatMap { (0...Self.maximumStreakDays).contains($0) ? $0 : nil }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            day: try container.decode(String.self, forKey: .day),
            badgeDays: try? container.decodeIfPresent(Int.self, forKey: .badgeDays),
            streakDays: try? container.decodeIfPresent(Int.self, forKey: .streakDays)
        )
    }

    private enum CodingKeys: String, CodingKey { case day, badgeDays, streakDays }

    /// A malformed or empty value is nil, so a bad recognition never fails the dashboard or day it arrives in.
    static func decoded<Key: CodingKey>(from container: KeyedDecodingContainer<Key>, forKey key: Key) -> Self? {
        guard let value = try? container.decodeIfPresent(Self.self, forKey: key), !value.isEmpty else { return nil }
        return value
    }

    var badge: StreakBadge? { badgeDays.flatMap { StreakBadge(rawValue: $0) } }

    var isEmpty: Bool { badge == nil && streakDays == nil }

    /// A streak computed on an earlier day. The badge is permanent, so only the streak is dated.
    func isStale(today: String) -> Bool { day != today }

    /// "34-day streak", or "34-day streak as of Nov 26" when it was last synced before today.
    func streakText(today: String) -> String? {
        guard let streakDays else { return nil }
        let text = "\(streakDays)-day streak"
        guard isStale(today: today) else { return text }
        return "\(text) as of \(Self.shortDate(day))"
    }

    /// "30-day badge, 34-day streak"
    func accessibilityLabel(today: String) -> String {
        [badge.map { "\($0.days)-day badge" }, streakText(today: today)].compactMap { $0 }.joined(separator: ", ")
    }

    private static func shortDate(_ day: String) -> String {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        guard parts.count == 3,
            let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return day }
        let style = Date.FormatStyle(
            date: .omitted, time: .omitted, locale: .current, calendar: calendar, timeZone: .gmt
        ).month(.abbreviated).day()
        return date.formatted(style)
    }
}
