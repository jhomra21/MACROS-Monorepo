import XCTest
@testable import cal_macro_tracker

final class WhatsNewReleaseTests: XCTestCase {
    func testMajorMinorVersionUsesItsCard() {
        XCTAssertEqual(WhatsNewRelease.automatic(for: "1.4")?.version, "1.4")
        XCTAssertEqual(WhatsNewRelease.automatic(for: "1.3.1")?.version, "1.3")
    }

    func testPatchVersionUsesMajorMinorCard() {
        XCTAssertEqual(WhatsNewRelease.automatic(for: "1.4.1")?.version, "1.4")
    }

    func testPatchEntryWinsOverMajorMinor() {
        let patch = WhatsNewRelease(version: "1.4.1", items: [])
        let releases = [patch] + WhatsNewRelease.all
        XCTAssertEqual(WhatsNewRelease.automatic(for: "1.4.1", releases: releases)?.version, "1.4.1")
        XCTAssertEqual(WhatsNewRelease.automatic(for: "1.4.2", releases: releases)?.version, "1.4")
    }

    func testUnknownAndSilentVersionsShowNothingAutomatically() {
        XCTAssertNil(WhatsNewRelease.automatic(for: "1.7"))
        XCTAssertNil(WhatsNewRelease.automatic(for: "1.6", silentVersions: ["1.6"]))
        XCTAssertNil(WhatsNewRelease.automatic(for: "1.6.1", silentVersions: ["1.6"]))
        XCTAssertNil(WhatsNewRelease.automatic(for: ""))
        XCTAssertNil(WhatsNewRelease.automatic(for: "1.4", silentVersions: ["1.4"]))
        XCTAssertNil(WhatsNewRelease.automatic(for: "1.4.1", silentVersions: ["1.4"]))
    }

    func testSettingsFallsBackToNewestEntryAtOrBelowVersion() {
        XCTAssertEqual(WhatsNewRelease.forSettings(appVersion: "1.4")?.version, "1.4")
        XCTAssertEqual(WhatsNewRelease.forSettings(appVersion: "1.5")?.version, "1.5")
        XCTAssertEqual(WhatsNewRelease.forSettings(appVersion: "1.6")?.version, "1.6")
        XCTAssertEqual(WhatsNewRelease.forSettings(appVersion: "1.5", silentVersions: ["1.5"])?.version, "1.5")
        XCTAssertEqual(WhatsNewRelease.forSettings(appVersion: "1.3.5")?.version, "1.3")
        XCTAssertEqual(WhatsNewRelease.forSettings(appVersion: "1.10")?.version, "1.6")
        let without16 = WhatsNewRelease.all.filter { $0.version != "1.6" }
        XCTAssertEqual(
            WhatsNewRelease.forSettings(appVersion: "1.6", releases: without16, silentVersions: ["1.6"])?.version,
            "1.5")
        XCTAssertNil(WhatsNewRelease.forSettings(appVersion: "1.2"))
        XCTAssertNil(WhatsNewRelease.forSettings(appVersion: ""))
    }

    func testPresentationNeedsCardUnseenExistingUserAndNoOtherPresentation() {
        let card = WhatsNewRelease.automatic(for: "1.4")
        XCTAssertTrue(present(card, lastSeen: "1.3"))
        XCTAssertFalse(present(card, lastSeen: "1.4"))
        XCTAssertFalse(present(card, lastSeen: "", isExisting: false))
        XCTAssertFalse(present(card, lastSeen: "1.3", isOtherActive: true))
        XCTAssertFalse(present(nil, lastSeen: ""))
    }

    func testRunningAppVersionHasCardOrIsSilent() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let majorMinor = ReleaseVersion(version)?.majorMinor ?? ""
        XCTAssertFalse(majorMinor.isEmpty, "Unparseable app version \(version)")
        XCTAssertTrue(
            WhatsNewRelease.automatic(for: version) != nil
                || WhatsNewRelease.silentVersions.contains(version)
                || WhatsNewRelease.silentVersions.contains(majorMinor),
            "App version \(version) needs a WhatsNewRelease entry or a silentVersions mark"
        )
    }

    func testEveryCardHasUniqueVersionAndRows() {
        let versions = WhatsNewRelease.all.map(\.version)
        XCTAssertEqual(Set(versions).count, versions.count)
        XCTAssertTrue(WhatsNewRelease.all.allSatisfy { !$0.items.isEmpty })
    }

    func testCard14HasTheFourAgreedRowsInOrder() {
        let titles = WhatsNewRelease.automatic(for: "1.4")?.items.map(\.title)
        XCTAssertEqual(
            titles,
            ["Log again in one tap", "See what's left today", "Insights free for 7 days", "Level up your streak"]
        )
    }

    func testCard16HasTheApprovedRowsInOrder() {
        XCTAssertEqual(WhatsNewRelease.automatic(for: "1.6.1")?.version, "1.6")
        let rows = WhatsNewRelease.automatic(for: "1.6")?.items.map { [$0.title, $0.detail] }
        XCTAssertEqual(
            rows,
            [
                ["One photo, one meal", "Log a meal photo as one meal, then change any food or amount."],
                ["Save meals you repeat", "Keep a meal and log it again from the new Meals tab in Add Food."],
                ["Your photo, your choice", "MACROS asks before sending a meal photo to Google. Change it in Settings."],
            ]
        )
    }

    private func present(
        _ release: WhatsNewRelease?,
        lastSeen: String,
        isExisting: Bool = true,
        isOtherActive: Bool = false
    ) -> Bool {
        WhatsNewPresentation.shouldPresent(
            release: release,
            lastSeenVersion: lastSeen,
            isExistingUser: isExisting,
            isOtherPresentationActive: isOtherActive
        )
    }
}
