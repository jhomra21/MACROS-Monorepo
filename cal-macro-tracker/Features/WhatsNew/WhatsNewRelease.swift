import Foundation

struct WhatsNewItem: Identifiable {
    let symbol: String
    let title: String
    let detail: String

    var id: String { title }
}

/// One What's New card. `version` is "major.minor" (or a full "major.minor.patch" for a patch with its own card).
struct WhatsNewRelease {
    let version: String
    let items: [WhatsNewItem]

    /// Every card, newest first. `tools/release/whats_new_check.py` reads the `version:` literals below.
    static let all: [WhatsNewRelease] = [
        WhatsNewRelease(
            version: "1.6",
            items: [
                WhatsNewItem(
                    symbol: "camera",
                    title: "One photo, one meal",
                    detail: "Log a meal photo as one meal, then change any food or amount."
                ),
                WhatsNewItem(
                    symbol: "fork.knife",
                    title: "Save meals you repeat",
                    detail: "Keep a meal and log it again from the new Meals tab in Add Food."
                ),
                WhatsNewItem(
                    symbol: "hand.raised",
                    title: "Your photo, your choice",
                    detail: "MACROS asks before sending a meal photo to Google. Change it in Settings."
                )
            ]
        ),
        WhatsNewRelease(
            version: "1.5",
            items: [
                WhatsNewItem(
                    symbol: "calendar",
                    title: "Your week, recapped",
                    detail: "Every Monday, see how many days you logged and how many hit your goals."
                ),
                WhatsNewItem(
                    symbol: "checkmark.circle",
                    title: "A clear finish line",
                    detail: "When calories and protein are both on target, Today tells you the day is done."
                ),
                WhatsNewItem(
                    symbol: "bell",
                    title: "Optional weekly reminder",
                    detail: "Turn on a weekly recap reminder in Settings. It is off until you do."
                )
            ]
        ),
        WhatsNewRelease(
            version: "1.4",
            items: [
                WhatsNewItem(
                    symbol: "arrow.clockwise",
                    title: "Log again in one tap",
                    detail: "Swipe right on a food you logged before to add it again. Undo is right there."
                ),
                WhatsNewItem(
                    symbol: "chart.pie",
                    title: "See what's left today",
                    detail: "Tap the center of the ring to switch between eaten and left."
                ),
                WhatsNewItem(
                    symbol: "chart.bar",
                    title: "Insights free for 7 days",
                    detail: "Look back at your last 7 days of calories and macros."
                ),
                WhatsNewItem(
                    symbol: "medal",
                    title: "Level up your streak",
                    detail: "Badges go from bronze to supernova at 7, 30, 90, 180 and 365 days."
                )
            ]
        ),
        WhatsNewRelease(
            version: "1.3",
            items: [
                WhatsNewItem(
                    symbol: "camera",
                    title: "Log a meal photo",
                    detail: "Review calories and macros before logging."
                ),
                WhatsNewItem(
                    symbol: "flame",
                    title: "Keep a logging streak",
                    detail: "Log by the next day. One flex day each week."
                ),
                WhatsNewItem(
                    symbol: "rosette",
                    title: "Show friend badges",
                    detail: "Choose your badge and streak to share."
                )
            ]
        )
    ]

    /// Releases that intentionally ship without a card. The release guard accepts these ("major.minor" or full version).
    static let silentVersions: Set<String> = []

    /// The card the app shows by itself for `appVersion`: an exact entry, else the "major.minor" entry, else nothing.
    static func automatic(
        for appVersion: String,
        releases: [WhatsNewRelease] = all,
        silentVersions: Set<String> = silentVersions
    ) -> WhatsNewRelease? {
        guard let parsed = ReleaseVersion(appVersion) else { return nil }
        if appVersion != parsed.majorMinor, let exact = releases.first(where: { $0.version == appVersion }) {
            return exact
        }
        if silentVersions.contains(appVersion) || silentVersions.contains(parsed.majorMinor) { return nil }
        return releases.first { $0.version == parsed.majorMinor }
    }

    /// The card Settings opens: the automatic one, else the newest entry at or below `appVersion`.
    static func forSettings(
        appVersion: String,
        releases: [WhatsNewRelease] = all,
        silentVersions: Set<String> = silentVersions
    ) -> WhatsNewRelease? {
        if let automatic = automatic(for: appVersion, releases: releases, silentVersions: silentVersions) {
            return automatic
        }
        guard let current = ReleaseVersion(appVersion) else { return nil }
        return
            releases
            .compactMap { release in ReleaseVersion(release.version).map { (release, $0) } }
            .filter { $0.1 <= current }
            .max { $0.1 < $1.1 }?
            .0
    }

    /// The running app's version, which picks its card; UI-test fixtures may pin it.
    static var currentAppVersion: String {
        #if DEBUG
        if let pinned = UITestFixture.current?.appVersion { return pinned }
        #endif
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

struct ReleaseVersion: Comparable {
    let components: [Int]

    init?(_ string: String) {
        let parts = string.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.isEmpty, !parts.contains(nil) else { return nil }
        components = parts.compactMap { $0 }
    }

    var majorMinor: String {
        components.prefix(2).map(String.init).joined(separator: ".")
    }

    static func < (lhs: ReleaseVersion, rhs: ReleaseVersion) -> Bool {
        let length = max(lhs.components.count, rhs.components.count)
        for index in 0..<length {
            let left = index < lhs.components.count ? lhs.components[index] : 0
            let right = index < rhs.components.count ? rhs.components[index] : 0
            if left != right { return left < right }
        }
        return false
    }

    static func == (lhs: ReleaseVersion, rhs: ReleaseVersion) -> Bool {
        !(lhs < rhs) && !(rhs < lhs)
    }
}

enum WhatsNewPresentation {
    /// `release` is the card for the running version; a version without a card never presents or marks anything.
    static func shouldPresent(
        release: WhatsNewRelease?,
        lastSeenVersion: String,
        isExistingUser: Bool,
        isOtherPresentationActive: Bool
    ) -> Bool {
        guard let release else { return false }
        return lastSeenVersion != release.version && isExistingUser && !isOtherPresentationActive
    }
}
