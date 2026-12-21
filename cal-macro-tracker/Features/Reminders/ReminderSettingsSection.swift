import SwiftUI
import UserNotifications

struct ReminderSettingsSection: View {
    @AppStorage(AppStorageKeys.reminderEnabled) private var isEnabled = false
    @AppStorage(AppStorageKeys.reminderHour) private var hour = ReminderLimits.defaultDailyHour
    @AppStorage(AppStorageKeys.reminderMinute) private var minute = 0
    @AppStorage(AppStorageKeys.reminderBreakfastEnabled) private var breakfastEnabled = false
    @AppStorage(AppStorageKeys.reminderBreakfastHour) private var breakfastHour = 8
    @AppStorage(AppStorageKeys.reminderBreakfastMinute) private var breakfastMinute = 0
    @AppStorage(AppStorageKeys.reminderLunchEnabled) private var lunchEnabled = false
    @AppStorage(AppStorageKeys.reminderLunchHour) private var lunchHour = 12
    @AppStorage(AppStorageKeys.reminderLunchMinute) private var lunchMinute = 0
    @AppStorage(AppStorageKeys.reminderDinnerEnabled) private var dinnerEnabled = false
    @AppStorage(AppStorageKeys.reminderDinnerHour) private var dinnerHour = 18
    @AppStorage(AppStorageKeys.reminderDinnerMinute) private var dinnerMinute = 0
    @AppStorage(AppStorageKeys.reminderSmartEveningEnabled) private var smartEveningEnabled = false
    @AppStorage(AppStorageKeys.weeklyRecapReminderEnabled) private var recapEnabled = false
    @AppStorage(AppStorageKeys.weeklyRecapReminderHour) private var recapHour = WeeklyRecapReminder.defaultHour
    @AppStorage(AppStorageKeys.weeklyRecapReminderMinute) private var recapMinute = 0
    @Environment(AppEntitlements.self) private var entitlements
    @Environment(\.openURL) private var openURL
    @State private var isDenied = false
    #if DEBUG
    @State private var scheduledRecapIds: [String] = []
    #endif

    var body: some View {
        Section {
            Toggle("Daily log reminder", isOn: $isEnabled)
                .onChange(of: isEnabled) { _, enabled in
                    handleReminderChange(enabled, binding: $isEnabled)
                }
            if isEnabled {
                DatePicker(
                    "Reminder time",
                    selection: Binding(
                        get: { Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? .now },
                        set: {
                            hour = Calendar.current.component(.hour, from: $0)
                            minute = Calendar.current.component(.minute, from: $0)
                            NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                        }
                    ),
                    displayedComponents: .hourAndMinute
                )
            }
            if entitlements.canUse(.multipleReminders) {
                reminderToggle("Breakfast", enabled: $breakfastEnabled, hour: $breakfastHour, minute: $breakfastMinute)
                reminderToggle("Lunch", enabled: $lunchEnabled, hour: $lunchHour, minute: $lunchMinute)
                reminderToggle("Dinner", enabled: $dinnerEnabled, hour: $dinnerHour, minute: $dinnerMinute)
                Toggle("Evening check-in if nothing is logged", isOn: $smartEveningEnabled)
                    .onChange(of: smartEveningEnabled) { _, enabled in
                        handleReminderChange(enabled, binding: $smartEveningEnabled)
                    }
            } else {
                ProLockedRow(title: "Multiple reminders", context: .reminders)
            }
            Toggle("Weekly recap on Mondays", isOn: $recapEnabled)
                .accessibilityIdentifier("weekly-recap-toggle")
                .onChange(of: recapEnabled) { _, enabled in
                    handleReminderChange(enabled, binding: $recapEnabled)
                }
            if recapEnabled {
                DatePicker(
                    "Weekly recap time",
                    selection: Binding(
                        get: { Calendar.current.date(from: DateComponents(hour: recapHour, minute: recapMinute)) ?? .now },
                        set: {
                            recapHour = Calendar.current.component(.hour, from: $0)
                            recapMinute = Calendar.current.component(.minute, from: $0)
                            refreshSchedule()
                        }
                    ),
                    displayedComponents: .hourAndMinute
                )
            }
            #if DEBUG
            if UITestFixture.current != nil {
                Text("Scheduled recaps: \(scheduledRecapIds.count)")
                    .accessibilityIdentifier("weekly-recap-scheduled")
                    .accessibilityValue(scheduledRecapIds.sorted().joined(separator: ","))
            }
            #endif
            if isDenied, let settingsURL = AppSettingsURL.url {
                Button("Open Notification Settings") {
                    openURL(settingsURL)
                }
            }
        } header: {
            Text("Reminders")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text("The weekly recap is one notification on Monday that opens last week's summary. It is off until you turn it on.")
                if isDenied {
                    Text("Notifications are off for MACROS. Turn them on in Settings to get reminders.")
                }
            }
        }
        .task {
            isDenied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
            #if DEBUG
            await loadScheduledRecaps()
            #endif
        }
        #if DEBUG
        .onReceive(NotificationCenter.default.publisher(for: .remindersDidRefresh)) { _ in
            Task { await loadScheduledRecaps() }
        }
        #endif
    }

    private func reminderToggle(
        _ title: String,
        enabled: Binding<Bool>,
        hour: Binding<Int>,
        minute: Binding<Int>
    ) -> some View {
        VStack(alignment: .leading) {
            Toggle(title, isOn: enabled)
                .onChange(of: enabled.wrappedValue) { _, value in handleReminderChange(value, binding: enabled) }
            if enabled.wrappedValue {
                DatePicker(
                    "\(title) reminder time",
                    selection: Binding(
                        get: { Calendar.current.date(from: DateComponents(hour: hour.wrappedValue, minute: minute.wrappedValue)) ?? .now },
                        set: {
                            hour.wrappedValue = Calendar.current.component(.hour, from: $0)
                            minute.wrappedValue = Calendar.current.component(.minute, from: $0)
                        }
                    ),
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: hour.wrappedValue) { _, _ in refreshSchedule() }
                .onChange(of: minute.wrappedValue) { _, _ in refreshSchedule() }
                .padding(.leading, 12)
            }
        }
    }

    private func handleReminderChange(_ enabled: Bool, binding: Binding<Bool>) {
        refreshSchedule()
        guard enabled else { return }
        Task {
            let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
            isDenied = !granted
            if !granted { binding.wrappedValue = false }
            refreshSchedule()
        }
    }

    #if DEBUG
    private func loadScheduledRecaps() async {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        scheduledRecapIds = pending.map(\.identifier).filter { $0.hasPrefix(WeeklyRecapReminder.identifierPrefix) }
    }
    #endif

    private func refreshSchedule() {
        NotificationCenter.default.post(name: .remindersDidChange, object: nil)
    }
}

extension Notification.Name {
    static let remindersDidChange = Notification.Name("remindersDidChange")
    #if DEBUG
    /// Posted when a schedule refresh ends, so a UI test can read the pending list without waiting a guessed time.
    static let remindersDidRefresh = Notification.Name("remindersDidRefresh")
    #endif
}
