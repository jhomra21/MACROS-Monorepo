import Foundation

/// What the widget and the Control Center control need beyond the day's totals: the logging streak and the last food.
/// The app writes it whenever it refreshes widget data. Neither extension computes streaks or reads food names itself,
/// so flex days and the 48-hour rule stay in one place.
nonisolated struct WidgetHabitRecord: Codable, Equatable, Sendable {
    static let currentVersion = 1

    let version: Int
    let streakDays: Int
    /// Day key (`yyyy-MM-dd`) of the newest day that counts toward the streak.
    let lastCountedDay: String?
    let lastFoodName: String?

    init(streakDays: Int, lastCountedDay: String?, lastFoodName: String?) {
        version = Self.currentVersion
        self.streakDays = streakDays
        self.lastCountedDay = lastCountedDay
        self.lastFoodName = lastFoodName
    }

    /// A streak stays open through the day after its last counted day, so the count is shown for today and yesterday.
    /// An older value is hidden rather than guessed, because the app has not refreshed it since the streak could have ended.
    func displayedStreakDays(on date: Date, calendar: Calendar = .current) -> Int {
        guard let lastCountedDay, streakDays > 0,
            let yesterday = calendar.date(byAdding: .day, value: -1, to: date)
        else { return 0 }
        let openDays = [date, yesterday].map { SharedPersonWidgetClock.dayKey(for: $0, calendar: calendar) }
        return openDays.contains(lastCountedDay) ? streakDays : 0
    }
}

nonisolated struct WidgetHabitStorage {
    static let key = "widgetHabit.v1"
    static let maximumRecordBytes = 1_024

    static var shared: WidgetHabitStorage {
        WidgetHabitStorage(defaults: UserDefaults(suiteName: SharedAppConfiguration.appGroupIdentifier))
    }

    private let defaults: UserDefaults?

    init(defaults: UserDefaults?) {
        self.defaults = defaults
    }

    var record: WidgetHabitRecord? {
        guard let data = defaults?.data(forKey: Self.key), data.count <= Self.maximumRecordBytes,
            let record = try? JSONDecoder().decode(WidgetHabitRecord.self, from: data),
            record.version == WidgetHabitRecord.currentVersion
        else { return nil }
        return record
    }

    func write(_ record: WidgetHabitRecord) {
        guard let data = try? JSONEncoder().encode(record), data.count <= Self.maximumRecordBytes else { return }
        defaults?.set(data, forKey: Self.key)
    }
}
