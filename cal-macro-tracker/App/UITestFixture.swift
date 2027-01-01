#if DEBUG
import Combine
import Foundation
import TipKit

#if os(iOS)
import UIKit
#endif

/// Launch-time fixture for XCUITest. DEBUG only. It swaps in an in-memory store with the demo dataset,
/// a scripted entitlement and a scripted sharing remote, so UI runs never touch real data, Convex or StoreKit.
struct UITestFixture {
    let isPro: Bool
    let whatsNewMode: String?
    /// Pins the app version that picks the What's New card, so UI tests do not depend on the build's marketing version.
    let appVersion: String?
    let resetsWhatsNewVersion: Bool
    let isSharingOn: Bool
    let isRemoteOffline: Bool
    let exportDirectory: URL?
    /// A still the camera sheet imports on appear, standing in for the Photos picker, which the simulator cannot script.
    let cameraImagePath: String?
    /// A still the shutter captures, standing in for the live scanner, which the simulator does not have.
    let cameraCapturePath: String?
    /// Rendering a share image takes milliseconds, too fast for a test to see the busy state.
    let holdsShareRender: Bool
    /// Meal photo trial scans already used, so a test can reach the paywall without five scans.
    let mealPhotoTrialScansUsed: Int
    /// Photo tests start with meal photos allowed; `MACROS_FIXTURE_MEAL_PHOTO_CONSENT=ask` starts like someone never asked.
    let asksMealPhotoConsent: Bool
    /// Optional camera-panel appearance override for screenshot coverage.
    let cameraColorScheme: String?
    /// Optional app appearance override for UI screenshot coverage.
    let colorScheme: String?
    /// Highest earned streak badge, in days, so a test can show earned badges without logging a year of food.
    let highestBadgeDays: Int
    /// Replaces the app with a badge gallery, milestone sheet or onboarding screen, for material screenshots.
    let badgeGallery: String?
    /// Publishes isolated shared-widget state for SpringBoard widget UI tests.
    let seedsSharedWidget: Bool
    /// Logs one Today food with fractional nutrients, so row rounding can be checked on the real list.
    let seedsFractionalFood: Bool
    /// Logs two extra chicken bowls on Today, which pushes protein and carbs past 100% to show the ring overlap.
    let seedsOverGoal: Bool
    /// Today's protein, carbs and fat as multiples of their goals (for example "1.25,2,3.4"), to check ring overlap at exact amounts.
    /// An optional fourth value sets calories the same way.
    let ringMultiples: [Double]?
    /// Sweeps the Today rings from empty to their totals, so a recording can watch a ring cross 100%.
    let sweepsRings: Bool
    /// Holds the What's New ring at this fraction of its totals instead of animating, to inspect a frame near 100%.
    let whatsNewRingProgress: Double?
    /// Lets a test see TipKit tips; `keepsTipState` carries tip history and the flex day across a relaunch.
    let showsTips: Bool
    let keepsTipState: Bool
    /// Starts like a first launch: no demo data, goal setup and tutorial not done, and first-run preferences cleared.
    let isFreshInstall: Bool
    /// Lets the Today ring and macro tips show; they would otherwise cover controls in unrelated tip tests.
    let showsDashboardTips: Bool
    /// Lets the one-time Home Screen guide sheet show on Today. Other fixtures keep it off.
    let showsHomeScreenGuide: Bool
    /// Keeps the guide's seen flag across a relaunch, to check that it never comes back.
    let keepsHomeScreenGuideState: Bool
    /// Stands in for the Worker image route and food search: photos named by key, plus an optional `search.json`.
    let foodImages: FoodImageFixture?
    /// Holds every food search this long, so a test can check what stays on screen while one runs.
    let searchDelay: Duration?
    /// Today's history is a streak of this many days ending today (for example 3), instead of the 90-day demo history.
    let streakDays: Int?
    /// No food ever logged: empty history and an empty Today, to log a first food through the real screens.
    let firstLogEver: Bool
    /// A seven-day streak ending nine days ago, then a new day 1 today, for the welcome-back note.
    let brokenStreak: Bool
    /// The normal demo history with nothing logged today, to see the empty state and the recent-food suggestions.
    let emptyToday: Bool
    /// Treats today as a Monday for the weekly recap. Without it the recap never shows in UI tests.
    let forcesMondayRecap: Bool
    /// Carries the shown-moment memory and the left-today choice across a relaunch.
    let keepsMomentState: Bool
    /// Applied once at launch like a notification tap, for example `calmacrotracker://weekly-recap`.
    let openURL: URL?
    /// Opens Today on the day before, so a check can leave a moment due while another day is shown.
    let startsOnPreviousDay: Bool
    /// Turns the anonymous return counts on against `PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE`; without it fixtures send nothing.
    /// "installed" starts an install `retentionInstallDaysAgo` local days ago; "upgraded" is a 1.4.x user at their first 1.5 launch.
    let retentionCounts: String?
    let retentionInstallDaysAgo: Int
    let keepsRetentionState: Bool

    static let current: UITestFixture? = {
        let environment = ProcessInfo.processInfo.environment
        guard environment["MACROS_UI_FIXTURE"] == "1" else { return nil }
        return UITestFixture(
            isPro: environment["MACROS_FIXTURE_PRO"] == "1",
            whatsNewMode: environment["MACROS_FIXTURE_WHATS_NEW"],
            appVersion: environment["MACROS_FIXTURE_APP_VERSION"],
            resetsWhatsNewVersion: environment["MACROS_FIXTURE_WHATS_NEW_RESET"] == "1",
            isSharingOn: environment["MACROS_FIXTURE_SHARING"] == "on",
            isRemoteOffline: environment["MACROS_FIXTURE_REMOTE"] == "offline",
            exportDirectory: environment["MACROS_EXPORT_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) },
            cameraImagePath: environment["MACROS_FIXTURE_CAMERA_IMAGE"],
            cameraCapturePath: environment["MACROS_FIXTURE_CAMERA_CAPTURE_IMAGE"],
            holdsShareRender: environment["MACROS_FIXTURE_HOLD_RENDER"] == "1",
            mealPhotoTrialScansUsed: environment["MACROS_FIXTURE_MEAL_TRIAL_USED"].flatMap(Int.init) ?? 0,
            asksMealPhotoConsent: environment["MACROS_FIXTURE_MEAL_PHOTO_CONSENT"] == "ask",
            cameraColorScheme: environment["MACROS_FIXTURE_CAMERA_COLOR_SCHEME"],
            colorScheme: environment["MACROS_FIXTURE_COLOR_SCHEME"],
            highestBadgeDays: environment["MACROS_FIXTURE_BADGE_DAYS"].flatMap(Int.init) ?? 0,
            badgeGallery: environment["MACROS_FIXTURE_BADGE_GALLERY"],
            seedsSharedWidget: environment["MACROS_FIXTURE_WIDGET_DATA"] == "1",
            seedsFractionalFood: environment["MACROS_FIXTURE_FRACTIONAL_FOOD"] == "1",
            seedsOverGoal: environment["MACROS_FIXTURE_OVER_GOAL"] == "1",
            ringMultiples: environment["MACROS_FIXTURE_RING_MULTIPLES"].map {
                $0.split(separator: ",").compactMap { Double($0) }
            },
            sweepsRings: environment["MACROS_FIXTURE_RING_SWEEP"] == "1",
            whatsNewRingProgress: environment["MACROS_FIXTURE_WHATS_NEW_RING_PROGRESS"].flatMap(Double.init),
            showsTips: environment["MACROS_FIXTURE_SHOW_TIPS"] == "1",
            keepsTipState: environment["MACROS_FIXTURE_KEEP_TIPS"] == "1",
            isFreshInstall: environment["MACROS_FIXTURE_FRESH_INSTALL"] == "1",
            showsDashboardTips: environment["MACROS_FIXTURE_DASHBOARD_TIPS"] == "1",
            showsHomeScreenGuide: environment["MACROS_FIXTURE_HOME_GUIDE"] != nil,
            keepsHomeScreenGuideState: environment["MACROS_FIXTURE_HOME_GUIDE"] == "keep",
            foodImages: FoodImageFixture(environment: environment),
            searchDelay: environment["MACROS_FIXTURE_SEARCH_DELAY_MS"].flatMap(Int.init).map { .milliseconds($0) },
            streakDays: environment["MACROS_FIXTURE_STREAK_DAYS"].flatMap(Int.init),
            firstLogEver: environment["MACROS_FIXTURE_FIRST_LOG"] == "1",
            brokenStreak: environment["MACROS_FIXTURE_BROKEN_STREAK"] == "1",
            emptyToday: environment["MACROS_FIXTURE_EMPTY_TODAY"] == "1",
            forcesMondayRecap: environment["MACROS_FIXTURE_MONDAY_RECAP"] == "1",
            keepsMomentState: environment["MACROS_FIXTURE_KEEP_MOMENTS"] == "1",
            openURL: environment["MACROS_FIXTURE_OPEN_URL"].flatMap(URL.init(string:)),
            startsOnPreviousDay: environment["MACROS_FIXTURE_START_PREVIOUS_DAY"] == "1",
            retentionCounts: environment["MACROS_FIXTURE_RETENTION"],
            retentionInstallDaysAgo: environment["MACROS_FIXTURE_RETENTION_DAYS_AGO"].flatMap(Int.init) ?? 0,
            keepsRetentionState: environment["MACROS_FIXTURE_KEEP_RETENTION"] == "1"
        )
    }()

    func holdSearch() async {
        if let searchDelay { try? await Task.sleep(for: searchDelay) }
    }

    /// Call first in app init, before anything reads `hasCompletedGoalSetup`.
    func resetFirstRunStateIfNeeded() {
        guard isFreshInstall else { return }
        let keys = [
            AppStorageKeys.hasCompletedGoalSetup, AppStorageKeys.hasCompletedDashboardTutorial,
            AppStorageKeys.celebrationSoundsEnabled, AppStorageKeys.reminderEnabled, AppStorageKeys.reminderHour,
            AppStorageKeys.reminderMinute, AppStorageKeys.whatsNewLastSeenVersion, AppStorageKeys.hasSeenHomeScreenGuide,
            AppStorageKeys.heardAbout
        ]
        for key in keys { UserDefaults.standard.removeObject(forKey: key) }
    }

    /// Call in app init, after `resetFirstRunStateIfNeeded`. Onboarding counts as done in both modes, so "upgraded" runs the real
    /// first-launch rule for a user who already finished it.
    func prepareRetentionCounts() {
        guard let retentionCounts, !keepsRetentionState else { return }
        let defaults = UserDefaults.standard
        let store = ActiveDayStore(defaults: defaults)
        defaults.set(true, forKey: AppStorageKeys.hasCompletedGoalSetup)
        store.hasDecidedCohort = false
        store.cohort = nil
        store.pendingDays = []
        store.reportedDays = []
        guard retentionCounts == "installed" else { return }
        let calendar = Calendar.current
        let installed = calendar.date(byAdding: .day, value: -retentionInstallDaysAgo, to: .now) ?? .now
        store.hasDecidedCohort = true
        store.cohort = ActiveDayCohort(
            installDay: ActiveDayRule.dayKey(installed, calendar: calendar),
            cohortWeek: ActiveDayRule.cohortWeek(forInstallAt: installed))
    }

    func apply(to entitlements: AppEntitlements) {
        UserDefaults.standard.set(isSharingOn, forKey: AppStorageKeys.isSharingDeviceEnabled)
        UserDefaults.standard.set(mealPhotoTrialScansUsed, forKey: AppStorageKeys.mealPhotoTrialScansUsed)
        if asksMealPhotoConsent {
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.mealPhotoEstimatesAllowed)
        } else {
            UserDefaults.standard.set(true, forKey: AppStorageKeys.mealPhotoEstimatesAllowed)
        }
        UserDefaults.standard.set(highestBadgeDays, forKey: AppStorageKeys.streakHighestBadgeDays)
        if showsHomeScreenGuide, !keepsHomeScreenGuideState {
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.hasSeenHomeScreenGuide)
        }
        // A real review prompt would cover Today mid-test and make unrelated scenarios depend on run order.
        if ProcessInfo.processInfo.environment["MACROS_FIXTURE_REVIEW_PROMPT"] != "1" {
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
            UserDefaults.standard.set(version, forKey: AppStorageKeys.reviewPromptedAppVersion)
        }
        if !keepsMomentState {
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.todayMomentsSeen)
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.todayShowsRemaining)
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.weeklyRecapRequested)
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.weeklyRecapReminderEnabled)
        }
        entitlements.update(
            EntitlementResolution(
                source: isPro ? .lifetime : nil, expiration: nil, hasActiveSubscription: false
            )
        )
        if seedsSharedWidget {
            seedSharedWidget()
        }
    }

    /// Call before `Tips.configure()`. A tip popover would cover controls in unrelated UI tests, so tips stay hidden unless
    /// a test opts in, and opted-in tests start from a clean tip store and no flex day.
    func prepareTips() {
        if !keepsTipState {
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.streakFlexDays)
            try? Tips.resetDatastore()
        }
        if !showsTips { Tips.hideAllTipsForTesting() }
    }

    private func seedSharedWidget() {
        let storage = SharedPersonWidgetStorage.shared
        let people = [
            SharedWidgetPerson(id: "fixtureAlex", name: "Alex"),
            SharedWidgetPerson(id: "fixtureSam", name: "Sam")
        ]
        var control = SharedPersonWidgetControl(enabled: isSharingOn)
        control.defaultProfileId = people.first?.id
        control.people = people
        try? storage.writeControl(control)

        let snapshot = SharedWidgetSnapshot(
            day: SharedPersonWidgetClock.dayKey(for: .now),
            calories: 1_840,
            protein: 132,
            carbs: 176,
            fat: 58,
            entryCount: 4,
            updatedAt: Date.now.timeIntervalSince1970 * 1_000,
            calorieGoal: 2_100,
            proteinGoal: 145,
            carbsGoal: 230,
            fatGoal: 65
        )
        for (person, badgeDays, streakDays) in [(people[0], 30, 34), (people[1], 7, 12)] {
            let recognition = SharedRecognition(
                day: snapshot.day, badgeDays: badgeDays, streakDays: streakDays
            )
            try? storage.writeCache(
                SharedPersonWidgetCache(snapshot: snapshot, fetchedAt: .now, recognition: recognition),
                generation: control.generation,
                profileId: person.id,
                day: snapshot.day
            )
        }
        WidgetTimelineReloader.reloadSharedPersonWidgets()
    }

    func makeSharingSyncService() -> SharingSyncService {
        SharingSyncService(
            remoteClient: FixtureSharingRemote(isOffline: isRemoteOffline),
            credentialCleanup: FixtureCredentialCleanup()
        )
    }

    #if os(iOS)
    /// Lets the UI test inspect exactly what the Share button rendered.
    func recordExport(_ image: UIImage, name: String) {
        write(image.pngData(), named: "\(name).png")
    }

    /// The UI test runner blocks on the iOS paste permission when it reads the pasteboard, so the app reads it back instead.
    func recordPasteboard() {
        write(UIPasteboard.general.string?.data(using: .utf8), named: "pasteboard.txt")
    }

    private func write(_ data: Data?, named name: String) {
        guard let exportDirectory, let data else { return }
        try? FileManager.default.createDirectory(at: exportDirectory, withIntermediateDirectories: true)
        try? data.write(to: exportDirectory.appending(path: name))
    }
    #endif
}

/// Food photos for UI tests. `MACROS_FIXTURE_FOOD_IMAGE_DIR` holds `<key with / as ->.jpg` files and a `search.json`;
/// `MACROS_FIXTURE_FOOD_IMAGE_ROOT` keeps the pinned and cached files, so a relaunch can prove offline behavior.
/// The network counts as off when `MACROS_FIXTURE_FOOD_IMAGES=offline` or the flag file named by
/// `MACROS_FIXTURE_FOOD_IMAGE_OFFLINE_FLAG` exists.
struct FoodImageFixture {
    let directory: URL
    let searchPage: URL?
    let root: URL
    let offlineFlag: URL?
    let isOffline: Bool
    let searchesExactQueryOnly: Bool

    init?(environment: [String: String]) {
        guard let directory = environment["MACROS_FIXTURE_FOOD_IMAGE_DIR"] else { return nil }
        self.directory = URL(fileURLWithPath: directory, isDirectory: true)
        searchPage = environment["MACROS_FIXTURE_FOOD_SEARCH_PAGE"].map { URL(fileURLWithPath: $0) }
        root = URL(
            fileURLWithPath: environment["MACROS_FIXTURE_FOOD_IMAGE_ROOT"] ?? NSTemporaryDirectory() + "FoodImageFixture",
            isDirectory: true)
        offlineFlag = environment["MACROS_FIXTURE_FOOD_IMAGE_OFFLINE_FLAG"].map { URL(fileURLWithPath: $0) }
        isOffline = environment["MACROS_FIXTURE_FOOD_IMAGES"] == "offline"
        searchesExactQueryOnly = environment["MACROS_FIXTURE_FOOD_SEARCH_EXACT"] == "1"
    }

    var searchPageURL: URL { searchPage ?? directory.appending(path: "search.json") }

    var client: FoodImageClient {
        let directory = directory
        let offlineFlag = offlineFlag
        let isOffline = isOffline
        return FoodImageClient { key, _ in
            if isOffline || offlineFlag.map({ FileManager.default.fileExists(atPath: $0.path) }) == true {
                throw URLError(.notConnectedToInternet)
            }
            let file = directory.appending(path: key.rawValue.replacingOccurrences(of: "/", with: "-") + ".jpg")
            return try Data(contentsOf: file)
        }
    }
}

extension UITestFixture {
    func makeFoodImageStore() -> FoodImageStore? {
        guard let foodImages else { return nil }
        return FoodImageStore(
            locations: .init(
                pinned: foodImages.root.appending(path: "pinned", directoryHint: .isDirectory),
                cache: foodImages.root.appending(path: "cache", directoryHint: .isDirectory)),
            client: foodImages.client
        )
    }
}

private struct FixtureCredentialCleanup: SharingCredentialCleanup {
    func clearLocalIdentity() async throws {}
}

private struct FixtureSharingRemote: SharingRemote {
    let isOffline: Bool

    private var dashboardValue: SharingDashboard {
        SharingDashboard(
            people: ["Alex", "Sam"].map { name in
                let today = CalendarDay(date: .now)
                // Alex synced today. Sam last synced two days ago, to show a streak dated "as of".
                let recognition =
                    name == "Alex"
                    ? SharedRecognition(day: today.sharingDayKey, badgeDays: 30, streakDays: 34)
                    : SharedRecognition(
                        day: today.advanced(byDays: -2)?.sharingDayKey ?? today.sharingDayKey, badgeDays: 7, streakDays: 12)
                return SharingPerson(
                    relationshipId: "fixture-\(name)",
                    profileId: "fixture-profile-\(name)",
                    displayName: name,
                    incomingActive: true,
                    outgoingActive: true,
                    scope: SharingScope(macros: true),
                    snapshot: nil,
                    foodsShared: false,
                    outgoingScope: .macros,
                    connectionPaused: false,
                    recognition: recognition
                )
            }
        )
    }

    func authenticate(displayName: String) async throws {
        if isOffline { throw URLError(.notConnectedToInternet) }
    }

    func dashboard(for day: CalendarDay) -> AnyPublisher<SharingDashboard, Error> {
        Just(dashboardValue).setFailureType(to: Error.self).eraseToAnyPublisher()
    }

    func personDay(profileId: String, day: CalendarDay) -> AnyPublisher<SharingPersonDay, Error> {
        let value = SharingPersonDay(
            snapshot: SharedDailySnapshot(
                day: day.sharingDayKey,
                timeZoneId: TimeZone.current.identifier,
                calories: 1_840,
                protein: 132,
                fat: 58,
                carbs: 176,
                entryCount: 4,
                updatedAt: Date.now.timeIntervalSince1970 * 1_000,
                calorieGoal: 2_100,
                proteinGoal: 145,
                carbsGoal: 230,
                fatGoal: 65
            ),
            foods: [],
            recognition: SharedRecognition(day: day.sharingDayKey, badgeDays: 30, streakDays: 34)
        )
        return Just(value).setFailureType(to: Error.self).eraseToAnyPublisher()
    }

    func updateDisplayName(_ displayName: String) async throws {}
    func upsertDailySnapshot(_ payload: SharingDailySnapshotPayload) async throws {}
    func createInvite(tokenHash: String) async throws -> (inviteId: String, expiresAt: Date) {
        throw URLError(.notConnectedToInternet)
    }
    func revokeInvite(id: String) async throws {}
    func acceptInvite(tokenHash: String, ownerDay: CalendarDay) async throws {}
    func setOutgoingSharing(to profileId: String, enabled: Bool, ownerDay: CalendarDay) async throws {}
    func stopSharingMyData(ownerDay: CalendarDay) async throws {}
    func removePerson(_ profileId: String, ownerDay: CalendarDay) async throws {}
    func deleteSharingProfile() async throws {}
}
#endif
