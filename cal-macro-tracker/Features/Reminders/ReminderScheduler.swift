import Foundation
import SwiftData
import UserNotifications

struct ReminderDefinition: Equatable {
    let title: String
    let hour: Int
    let minute: Int
    let onlyIfNothingLogged: Bool
}

enum ReminderLimits {
    /// Most reminders a user can enable, including the daily reminder.
    static let maxCount = 3
    /// Evening, so the nudge lands after most people have eaten something worth logging.
    static let defaultDailyHour = 19
    /// iOS keeps at most 64 pending local notifications, so the horizon shrinks as reminders are added.
    static let maxPendingNotifications = 60
    static let maxHorizonDays = 28

    static func horizonDays(reminderCount: Int) -> Int {
        min(maxHorizonDays, maxPendingNotifications / max(1, reminderCount))
    }
}

enum ReminderScheduler {
    static func resolveReminders(
        free: ReminderDefinition?,
        pro: [ReminderDefinition],
        hasPro: Bool
    ) -> [ReminderDefinition] {
        var scheduledTimes: Set<Int> = []
        let candidates = hasPro ? pro + [free].compactMap { $0 } : [free].compactMap { $0 }
        let scheduled =
            candidates.filter { reminder in
                let minuteOfDay = reminder.hour * 60 + reminder.minute
                return scheduledTimes.insert(minuteOfDay).inserted
            }
            .prefix(hasPro ? ReminderLimits.maxCount : 1)
            .map { $0 }
        // The evening check-in is also an "only if nothing is logged" nudge, so keeping the daily one too would ping twice in one evening.
        // The daily reminder only gives way when the check-in is really scheduled, not when time dedup or the cap dropped it.
        let eveningCheckInIsScheduled = scheduled.contains { reminder in
            reminder.onlyIfNothingLogged && pro.contains(reminder)
        }
        guard eveningCheckInIsScheduled, let free else { return scheduled }
        return scheduled.filter { $0 != free }
    }

    /// Before 1.4 the daily reminder fell back to 20:00 when no hour was stored; the fallback is now 19:00. Someone who
    /// turned the reminder on and never picked a time keeps 20:00. Runs once, so a reminder enabled later keeps the new default.
    static func migrateLegacyDailyHour(defaults: UserDefaults) {
        guard !defaults.bool(forKey: AppStorageKeys.reminderHourMigrated) else { return }
        defaults.set(true, forKey: AppStorageKeys.reminderHourMigrated)
        if defaults.bool(forKey: AppStorageKeys.reminderEnabled), defaults.object(forKey: AppStorageKeys.reminderHour) == nil {
            defaults.set(20, forKey: AppStorageKeys.reminderHour)
        }
    }

    static func upcomingDays(
        from date: Date,
        count: Int,
        loggedDates: [Date],
        calendar: Calendar = .current
    ) -> [Date] {
        guard count > 0 else { return [] }
        let loggedDays = Set(loggedDates.map(calendar.startOfDay(for:)))
        return (0..<count).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: date)) else {
                return nil
            }
            return loggedDays.contains(day) ? nil : day
        }
    }

    @MainActor
    static func refresh(container: ModelContainer, hasPro: Bool, calendar: Calendar = .current) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let defaults = UserDefaults.standard
        let old = await center.pendingNotificationRequests()
        for request in old where request.identifier.hasPrefix("reminder.daily.") {
            center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
        }
        for request in old where request.identifier.hasPrefix("reminder.pro.") {
            center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
        }
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
        let context = container.mainContext
        let entries = (try? context.fetch(FetchDescriptor<LogEntry>())) ?? []
        let freeReminder =
            defaults.bool(forKey: AppStorageKeys.reminderEnabled)
            ? ReminderDefinition(
                title: "Log today’s meals",
                hour: Self.hour(forKey: AppStorageKeys.reminderHour, default: ReminderLimits.defaultDailyHour),
                minute: Self.minute(forKey: AppStorageKeys.reminderMinute),
                onlyIfNothingLogged: true
            )
            : nil
        let proReminders = [
            defaults.bool(forKey: AppStorageKeys.reminderBreakfastEnabled)
                ? ReminderDefinition(
                    title: "Breakfast",
                    hour: Self.hour(forKey: AppStorageKeys.reminderBreakfastHour, default: 8),
                    minute: Self.minute(forKey: AppStorageKeys.reminderBreakfastMinute),
                    onlyIfNothingLogged: false
                ) : nil,
            defaults.bool(forKey: AppStorageKeys.reminderLunchEnabled)
                ? ReminderDefinition(
                    title: "Lunch",
                    hour: Self.hour(forKey: AppStorageKeys.reminderLunchHour, default: 12),
                    minute: Self.minute(forKey: AppStorageKeys.reminderLunchMinute),
                    onlyIfNothingLogged: false
                ) : nil,
            defaults.bool(forKey: AppStorageKeys.reminderDinnerEnabled)
                ? ReminderDefinition(
                    title: "Dinner",
                    hour: Self.hour(forKey: AppStorageKeys.reminderDinnerHour, default: 18),
                    minute: Self.minute(forKey: AppStorageKeys.reminderDinnerMinute),
                    onlyIfNothingLogged: false
                ) : nil,
            defaults.bool(forKey: AppStorageKeys.reminderSmartEveningEnabled)
                ? ReminderDefinition(title: "Evening check-in", hour: 20, minute: 0, onlyIfNothingLogged: true)
                : nil
        ].compactMap { $0 }

        let reminders = Self.resolveReminders(free: freeReminder, pro: proReminders, hasPro: hasPro)
        let horizon = ReminderLimits.horizonDays(reminderCount: reminders.count)
        let days = Self.upcomingDays(from: .now, count: horizon, loggedDates: [], calendar: calendar)
        let unloggedDays = Self.upcomingDays(
            from: .now,
            count: horizon,
            loggedDates: entries.map(\.dateLogged),
            calendar: calendar
        )
        let streak = LoggingStreakSummary.make(
            entries: entries.map { LoggingStreakEntry(dateLogged: $0.dateLogged, createdAt: $0.createdAt) },
            today: CalendarDay(date: .now, calendar: calendar),
            flexDays: FlexDayMarks.days(from: defaults.string(forKey: AppStorageKeys.streakFlexDays) ?? "", calendar: calendar)
        )
        for reminder in reminders {
            let scheduledDays = reminder.onlyIfNothingLogged ? unloggedDays : days
            await schedule(
                title: reminder.title,
                hour: reminder.hour,
                minute: reminder.minute,
                prefix: hasPro ? "reminder.pro.\(reminder.title.lowercased())" : "reminder.daily",
                days: scheduledDays,
                calendar: calendar,
                center: center,
                body: { day in
                    guard reminder.onlyIfNothingLogged else { return ReminderCopy.mealBody }
                    return ReminderCopy.body(
                        streakDay: ReminderCopy.streakDay(for: CalendarDay(date: day, calendar: calendar), summary: streak),
                        dayOrdinal: ReminderCopy.dayOrdinal(for: day, calendar: calendar)
                    )
                })
        }
    }

    private static func schedule(
        title: String,
        hour: Int,
        minute: Int,
        prefix: String,
        days: [Date],
        calendar: Calendar,
        center: UNUserNotificationCenter,
        body: (Date) -> String
    ) async {
        for day in days {
            var components = calendar.dateComponents([.year, .month, .day], from: day)
            components.hour = hour
            components.minute = minute
            guard let fireDate = calendar.date(from: components), fireDate > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body(day)
            content.sound = .default
            content.userInfo = ["openRequest": "add-food"]
            let request = UNNotificationRequest(
                identifier: "\(prefix).\(CalendarDay(date: day, calendar: calendar).sharingDayKey)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            )
            try? await center.add(request)
        }
    }

    private static func hour(forKey key: String, default defaultHour: Int) -> Int {
        UserDefaults.standard.object(forKey: key) as? Int ?? defaultHour
    }

    private static func minute(forKey key: String) -> Int {
        UserDefaults.standard.object(forKey: key) as? Int ?? 0
    }
}
