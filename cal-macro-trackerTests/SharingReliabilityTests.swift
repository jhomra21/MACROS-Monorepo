import Combine
import Observation
import SwiftData
import XCTest
@testable import cal_macro_tracker

@MainActor
final class SharingReliabilityTests: XCTestCase {
    private func fixture() throws -> Fixture { try Fixture() }

    private func submitUpload(_ f: Fixture) async -> Task<Void, Error> {
        let submitted = expectation(description: "upload request submitted")
        let task = Task {
            submitted.fulfill()
            try await f.service.uploadTodaySnapshot(container: f.container)
        }
        await fulfillment(of: [submitted], timeout: 2)
        return task
    }

    private func observe(
        read: () -> Void,
        until condition: () -> Bool,
        action: () -> Void
    ) async {
        action()
        while !condition() {
            let changed = expectation(description: "production observable state changed")
            withObservationTracking(read) { changed.fulfill() }
            guard !condition() else { return }
            await fulfillment(of: [changed], timeout: 10)
            guard condition() else {
                XCTFail("Timed out waiting for production observable state")
                return
            }
        }
    }

    func testUploadRevertDrainsLatestSnapshotAndAcknowledgesFinalHash() async throws {
        let f = try fixture()
        try await f.service.uploadTodaySnapshot(container: f.container)
        let originalHash = f.store.lastUploadedSnapshotHash
        try f.setCalories(100)
        f.remote.delayUpload = true
        let pending = Task { try await f.service.uploadTodaySnapshot(container: f.container) }
        await f.remote.uploadStarted()
        try f.setCalories(0)
        let revert = await submitUpload(f)
        f.remote.releaseUpload()
        try await pending.value
        try await revert.value
        XCTAssertEqual(f.remote.uploads.map(\.calories), [0, 100, 0])
        XCTAssertEqual(f.remote.committed?.calories, 0)
        XCTAssertEqual(f.store.lastUploadedSnapshotHash, originalHash)
        XCTAssertEqual(f.service.lastUploadStatus, .succeeded)
    }

    // MARK: Badges and streaks

    func testRecognitionFollowsTotalsAndComesFromLocalStreakRules() async throws {
        let f = try fixture()
        try f.seedStreak(days: 40)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.calls, ["totals", "recognition"])
        XCTAssertEqual(f.remote.recognitions.first?.badgeDays, 30)
        XCTAssertEqual(f.remote.recognitions.first?.streakDays, 40)
        XCTAssertEqual(f.remote.recognitions.first?.day, CalendarDay(date: .now).sharingDayKey)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.calls.count, 2, "An unchanged day sends nothing")
    }

    func testRecognitionFailureDoesNotFailTotalsOrLoop() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        f.remote.failRecognition = QAError.injected
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.service.lastUploadStatus, .succeeded)
        XCTAssertNil(f.service.uploadErrorMessage)
        XCTAssertEqual(f.remote.calls, ["totals", "recognition"], "One try per drain, no loop")
        XCTAssertNotNil(f.store.lastUploadedSnapshotHash)
    }

    func testBackendWithoutTheFunctionIsNotAskedAgainForTheSamePayload() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        f.remote.failRecognition = NSError(
            domain: "Convex", code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Could not find public function for 'sharing:setMyRecognition'"]
        )
        try await f.service.uploadTodaySnapshot(container: f.container)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.uploads.count, 1, "Totals keep syncing against the old backend")
        XCTAssertEqual(f.remote.recognitions.count, 1)
        f.store.hidesStreak = true
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.count, 2, "A changed payload is tried again")
    }

    func testOfflineRecognitionPushesOnNextDrain() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        f.remote.failRecognition = URLError(.notConnectedToInternet)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.count, 1)
        f.remote.failRecognition = nil
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.count, 2)
        XCTAssertEqual(f.remote.uploads.count, 1, "Totals were already acknowledged")
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.count, 2)
    }

    func testHidingAndReshowingStreakPushesEachChangeWithoutATotalsChange() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.store.hidesStreak = true
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.store.hidesStreak = false
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.map(\.streakDays), [10, nil, 10])
        XCTAssertEqual(f.remote.uploads.count, 1)
    }

    func testChoosingNoneClearsTheBadgeAndLaterChoiceRestoresIt() async throws {
        let f = try fixture()
        try f.seedStreak(days: 40)
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.store.badgeChoice = .none
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.store.badgeChoice = .badge(.oneWeek)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.map(\.badgeDays), [30, nil, 7])
    }

    func testNothingToShowSendsNothingAndHidingEverythingClearsWhatWasSent() async throws {
        let quiet = try fixture()
        try await quiet.service.uploadTodaySnapshot(container: quiet.container)
        XCTAssertEqual(quiet.remote.calls, ["totals"], "Someone with no badge or streak makes no extra call")

        let f = try fixture()
        try f.seedStreak(days: 10)
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.store.hidesStreak = true
        f.store.badgeChoice = .none
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.last?.isEmpty, true)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.count, 2)
    }

    func testClearingSurvivesARelaunchAfterAFailedClear() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.store.hidesStreak = true
        f.store.badgeChoice = .none
        f.remote.failRecognition = URLError(.notConnectedToInternet)
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertTrue(f.store.mayHaveRecognitionOnServer)
        f.remote.failRecognition = nil
        let cold = SharingSyncService(remoteClient: f.remote, credentialCleanup: f.cleanup, localStateStore: f.store)
        try await cold.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.recognitions.last?.isEmpty, true)
        XCTAssertFalse(f.store.mayHaveRecognitionOnServer)
    }

    func testNewDayChangesThePayloadSoTheAsOfDayMoves() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        try await f.service.uploadTodaySnapshot(container: f.container)
        let tomorrow = try XCTUnwrap(CalendarDay(date: .now).advanced(byDays: 1))
        try await f.service.uploadTodaySnapshot(container: f.container, date: tomorrow.startDate.addingTimeInterval(3600))
        XCTAssertEqual(f.remote.recognitions.map(\.day), [CalendarDay(date: .now).sharingDayKey, tomorrow.sharingDayKey])
        XCTAssertEqual(f.remote.recognitions.last?.streakDays, 10, "Yesterday counts, so the streak carries into a new day")
    }

    func testDisableResetsRecognitionSentState() async throws {
        let f = try fixture()
        try f.seedStreak(days: 10)
        try await f.service.uploadTodaySnapshot(container: f.container)
        try await f.service.disableSharingOnDevice(ownerDay: CalendarDay(date: .now))
        XCTAssertFalse(f.store.mayHaveRecognitionOnServer)
        try await f.service.enableSharing(displayName: "QA", container: f.container)
        XCTAssertEqual(f.remote.recognitions.count, 2, "A new profile gets its own push")
    }

    func testConcurrentIdenticalRequestsAndRepeatedNoopsWriteOnce() async throws {
        let f = try fixture()
        f.remote.delayUpload = true
        let first = Task { try await f.service.uploadTodaySnapshot(container: f.container) }
        await f.remote.uploadStarted()
        let second = await submitUpload(f)
        f.remote.releaseUpload()
        try await first.value
        try await second.value
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.uploads.count, 1)
    }

    func testFailureSettlesAndExplicitRecoveryUsesLatestLocalChange() async throws {
        let f = try fixture()
        f.remote.delayUpload = true
        f.remote.failUpload = true
        let first = Task { try await f.service.uploadTodaySnapshot(container: f.container) }
        await f.remote.uploadStarted()
        try f.setCalories(250)
        let latest = await submitUpload(f)
        f.remote.releaseUpload()
        do { try await first.value; XCTFail("Expected upload failure") } catch {}
        do { try await latest.value; XCTFail("Expected joined failure") } catch {}
        XCTAssertEqual(f.service.lastUploadStatus, .failed)
        XCTAssertEqual(f.remote.uploads.count, 1)
        f.remote.failUpload = false
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.committed?.calories, 250)
        XCTAssertEqual(f.remote.uploads.count, 2)
    }

    func testNewDayPublishesZeroAndHistoricalSelectionCannotChooseSharedDay() async throws {
        let f = try fixture()
        try f.setCalories(100)
        try await f.service.uploadTodaySnapshot(container: f.container)
        let tomorrow = CalendarDay(date: .now).advanced(byDays: 1)!
        var selection = AppDaySelection(today: CalendarDay(date: .now))
        selection.select(CalendarDay(date: .now).advanced(byDays: -7)!, today: CalendarDay(date: .now))
        try await f.service.uploadTodaySnapshot(container: f.container, date: tomorrow.startDate)
        XCTAssertEqual(f.remote.committed?.day, tomorrow.sharingDayKey)
        XCTAssertEqual(f.remote.committed?.calories, 0)
        XCTAssertNotEqual(f.remote.committed?.day, selection.selectedDay.sharingDayKey)
        XCTAssertEqual(f.remote.uploads.count, 2)
    }

    func testEffectiveTimezoneParticipatesInSnapshotHash() async throws {
        let f = try fixture()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Pacific/Auckland")!
        try f.setCalories(100)
        let entries = try ModelContext(f.container).fetch(FetchDescriptor<LogEntry>())
        let selectedDay = CalendarDay(date: .now, calendar: calendar)
        XCTAssertEqual(InsightsAnalytics.points(for: entries, days: [selectedDay]).first?.snapshot.totals.calories, 100)
        let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 12))!
        try await f.service.uploadTodaySnapshot(container: f.container, date: date, calendar: calendar)
        let initialHash = f.store.lastUploadedSnapshotHash
        XCTAssertEqual(f.remote.committed?.timeZoneId, calendar.timeZone.identifier)
        XCTAssertEqual(f.remote.committed?.day, CalendarDay(date: date, calendar: calendar).sharingDayKey)
        calendar.timeZone = TimeZone(identifier: "Pacific/Honolulu")!
        try await f.service.uploadTodaySnapshot(container: f.container, date: date, calendar: calendar)
        XCTAssertNotEqual(f.store.lastUploadedSnapshotHash, initialHash)
        XCTAssertEqual(f.remote.uploads.count, 2)
    }

    func testUploadOmitsFoodsWhenNobodyHasFoodSharingEnabled() async throws {
        let f = try fixture()
        try f.setCalories(100)

        try await f.service.uploadTodaySnapshot(container: f.container)

        XCTAssertNil(f.remote.committed?.foods)
        XCTAssertNil(f.remote.committed?.convexArguments["foods"] ?? nil)
    }

    func testPausedConnectionBlocksFoodUpload() async throws {
        let f = try fixture()
        f.service.startDashboardSubscription(for: CalendarDay(date: .now))
        await f.remote.dashboardStarted(count: 1)
        await observe(read: { _ = f.service.dashboard }, until: {
            f.service.dashboard.people.contains { $0.connectionPaused }
        }) {
            f.remote.streams[0].send(SharingDashboard(people: [sharingPerson(scope: .macrosAndFoods, paused: true)]))
        }
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertNil(f.remote.committed?.foods)
    }

    func testFoodUploadHashInvalidatesWhenEligibilityEndsAndReturns() async throws {
        let f = try fixture()
        f.service.startDashboardSubscription(for: CalendarDay(date: .now))
        await f.remote.dashboardStarted(count: 1)
        await observe(read: { _ = f.service.dashboard }, until: {
            f.service.dashboard.people.contains { $0.outgoingScope == .macrosAndFoods && !$0.connectionPaused }
        }) {
            f.remote.streams[0].send(SharingDashboard(people: [sharingPerson(scope: .macrosAndFoods, paused: false)]))
        }
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertNotNil(f.store.lastUploadedSnapshotHash)

        f.remote.failUpload = true
        await observe(read: { _ = f.service.uploadErrorMessage }, until: {
            f.service.uploadErrorMessage != nil
        }) {
            f.remote.streams[0].send(SharingDashboard(people: [sharingPerson(scope: .macros, paused: false)]))
        }
        XCTAssertNil(f.store.lastUploadedSnapshotHash)

        f.remote.failUpload = false
        f.remote.delayUpload = true
        await observe(read: { _ = f.service.dashboard }, until: {
            f.service.dashboard.people.contains { $0.outgoingScope == .macrosAndFoods && !$0.connectionPaused }
        }) {
            f.remote.streams[0].send(SharingDashboard(people: [sharingPerson(scope: .macrosAndFoods, paused: false)]))
        }
        await f.remote.uploadStarted()
        f.remote.releaseUpload()
        try await f.service.uploadTodaySnapshot(container: f.container)
        XCTAssertEqual(f.remote.uploads.count, 3)
        XCTAssertNotNil(f.remote.committed?.foods)
    }

    func testPurchaseDedupeResetsAfterIdentityDisable() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        try await f.service.submitPurchase(
            signedTransaction: "transaction",
            signedRenewalInfo: "renewal",
            transactionID: 55,
            expiresAt: nil
        )
        XCTAssertEqual(f.remote.purchaseSubmissions, 1)

        try await f.service.disableSharingOnDevice(ownerDay: today)
        try await f.service.enableSharing(displayName: "QA", container: f.container)
        try await f.service.submitPurchase(
            signedTransaction: "transaction",
            signedRenewalInfo: "renewal",
            transactionID: 55,
            expiresAt: nil
        )

        XCTAssertEqual(f.remote.purchaseSubmissions, 2)
    }

    func testScopeRollbackDoesNotSubmitAnotherWrite() async throws {
        let f = try fixture()
        var selection = SharingScopeSelection(scope: .macros)
        XCTAssertTrue(selection.beginWrite(.macrosAndFoods))
        f.remote.failScopeWrite = true
        do {
            try await f.service.setOutgoingScope(
                to: "person",
                scope: .macrosAndFoods,
                ownerDay: CalendarDay(date: .now)
            )
            XCTFail("Expected scope write failure")
        } catch {}
        selection.rejectWrite()

        XCTAssertEqual(selection.selected, .macros)
        XCTAssertFalse(selection.beginWrite(selection.selected))
        XCTAssertEqual(f.remote.scopeWrites, 1)
    }

    func testSuccessfulScopeWriteWaitsForDashboardAndUploadsOnce() async throws {
        let f = try fixture()
        try f.setCalories(30)
        f.service.startDashboardSubscription(for: CalendarDay(date: .now))
        await f.remote.dashboardStarted(count: 1)
        f.remote.setScopeDashboard = SharingDashboard(people: [sharingPerson(scope: .macrosAndFoods, paused: false)])
        try await f.service.setOutgoingScope(
            to: "person",
            scope: .macrosAndFoods,
            ownerDay: CalendarDay(date: .now),
            container: f.container
        )
        XCTAssertTrue(f.remote.uploads.isEmpty)

        await observe(read: { _ = f.service.dashboard }, until: {
            f.service.dashboard == f.remote.setScopeDashboard
        }) {
            f.remote.streams[0].send(f.remote.setScopeDashboard!)
        }
        try await f.service.uploadTodaySnapshot(container: f.container)

        XCTAssertEqual(f.remote.uploads.count, 1)
        XCTAssertNotNil(f.remote.committed?.foods)
    }

    private func sharingPerson(scope: SharingOutgoingScope, paused: Bool) -> SharingPerson {
        SharingPerson(
            relationshipId: "relationship",
            profileId: "person",
            displayName: "Alex",
            incomingActive: true,
            outgoingActive: scope != .off,
            scope: SharingScope(macros: true),
            snapshot: nil,
            foodsShared: false,
            outgoingScope: scope,
            connectionPaused: paused
        )
    }

    func testDeletionDuringCommittedDelayedUploadCannotRepopulateMetadata() async throws {
        let f = try fixture()
        f.remote.delayUpload = true
        let upload = Task { try await f.service.uploadTodaySnapshot(container: f.container) }
        await f.remote.uploadStarted()
        try await f.service.deleteSharingProfile()
        f.remote.releaseUpload()
        _ = try? await upload.value
        XCTAssertFalse(f.service.isDeviceSharingEnabled)
        XCTAssertNil(f.store.lastUploadedSnapshotHash)
        XCTAssertNil(f.service.lastUploadDate)
        XCTAssertEqual(f.service.lastUploadStatus, .idle)
        XCTAssertEqual(f.cleanup.calls, 1)
    }

    func testCommittedDeletionCleanupFailureRetriesLocallyAcrossColdLaunch() async throws {
        let f = try fixture()
        try await f.service.uploadTodaySnapshot(container: f.container)
        f.cleanup.shouldFail = true
        do { try await f.service.deleteSharingProfile(); XCTFail("Expected credential cleanup failure") } catch {}
        XCTAssertFalse(f.service.isDeviceSharingEnabled)
        XCTAssertNil(f.store.lastUploadedSnapshotHash)
        XCTAssertNil(try f.service.pendingInvite())
        XCTAssertEqual(f.remote.deletes, 1)
        let authenticationCount = f.remote.authentications
        let cold = SharingSyncService(remoteClient: f.remote, credentialCleanup: f.cleanup, localStateStore: f.store)
        f.cleanup.shouldFail = false
        try await cold.deleteSharingProfile()
        XCTAssertEqual(f.remote.deletes, 1)
        XCTAssertEqual(f.remote.authentications, authenticationCount)
        XCTAssertEqual(f.cleanup.calls, 2)
    }

    func testFailedJoinedCredentialCleanupSettlesForLaterRetry() async throws {
        let f = try fixture()
        f.store.isCredentialCleanupPending = true
        f.cleanup.delay = true
        f.cleanup.shouldFail = true

        let enable = Task { try await f.service.enableSharing(displayName: "Replacement", container: f.container) }
        await f.cleanup.cleanupStarted(count: 1)
        let deleteRetry = Task { try await f.service.deleteSharingProfile() }
        await Task.yield()
        f.cleanup.releaseCleanup()

        do { try await enable.value; XCTFail("Expected shared cleanup failure") } catch {}
        do { try await deleteRetry.value; XCTFail("Expected shared cleanup failure") } catch {}
        XCTAssertEqual(f.cleanup.calls, 1)
        XCTAssertTrue(f.store.isCredentialCleanupPending)
        XCTAssertEqual(f.remote.authentications, 0)

        f.cleanup.shouldFail = false
        try await f.service.deleteSharingProfile()
        XCTAssertEqual(f.cleanup.calls, 2)
        XCTAssertFalse(f.store.isCredentialCleanupPending)
    }

    func testDeletionBeforeRemoteCommitPreservesEnabledState() async throws {
        let f = try fixture()
        f.remote.failDelete = true
        do { try await f.service.deleteSharingProfile(); XCTFail("Expected remote failure") } catch {}
        XCTAssertTrue(f.service.isDeviceSharingEnabled)
        XCTAssertEqual(f.cleanup.calls, 0)
    }

    func testDeviceDisableOwnsGrantsSubscriptionAndDelayedUploadCleanup() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        f.service.startDashboardSubscription(for: today)
        await f.remote.dashboardStarted(count: 1)
        f.remote.delayUpload = true
        let upload = Task { try await f.service.uploadTodaySnapshot(container: f.container) }
        await f.remote.uploadStarted()
        try await f.service.disableSharingOnDevice(ownerDay: today)
        f.remote.releaseUpload()
        _ = try? await upload.value
        XCTAssertEqual(f.remote.grantStops, 1)
        XCTAssertEqual(f.remote.dashboardCancels, 1)
        XCTAssertFalse(f.service.isDeviceSharingEnabled)
        XCTAssertFalse(f.service.shouldShowDashboardLoading)
        XCTAssertNil(f.store.lastUploadedSnapshotHash)
    }

    func testEnableFinishesPendingCleanupBeforeAuthentication() async throws {
        let f = try fixture()
        f.cleanup.shouldFail = true
        _ = try? await f.service.deleteSharingProfile()
        let calls = f.remote.authentications
        do {
            try await f.service.enableSharing(displayName: "QA", container: f.container)
            XCTFail("Expected pending cleanup failure")
        } catch {}
        XCTAssertEqual(f.remote.authentications, calls)
        XCTAssertFalse(f.service.isDeviceSharingEnabled)
    }

    func testEnableAndDeleteRetryJoinPendingCredentialCleanup() async throws {
        let f = try fixture()
        f.store.isCredentialCleanupPending = true
        f.cleanup.delay = true

        let enable = Task { try await f.service.enableSharing(displayName: "Replacement", container: f.container) }
        await f.cleanup.cleanupStarted(count: 1)
        let deleteRetry = Task { try await f.service.deleteSharingProfile() }
        await Task.yield()

        XCTAssertEqual(f.cleanup.calls, 1)
        XCTAssertEqual(f.remote.authentications, 0)
        f.cleanup.releaseCleanup()
        try await enable.value
        try await deleteRetry.value

        XCTAssertEqual(f.cleanup.calls, 1)
        XCTAssertEqual(f.cleanup.completedCalls, 1)
        XCTAssertEqual(Set(f.remote.authenticatedNames), ["Replacement"])
        XCTAssertTrue(f.service.isDeviceSharingEnabled)
        XCTAssertNotNil(f.store.lastUploadedSnapshotHash)
        XCTAssertEqual(f.remote.uploads.count, 1)
    }

    func testStaleDeviceDisableResponseCannotDisableReplacementIdentity() async throws {
        let f = try fixture()
        f.remote.delayStopGrants = true
        let disable = Task {
            try await f.service.disableSharingOnDevice(ownerDay: CalendarDay(date: .now))
        }
        await f.remote.stopGrantsStarted()

        try await f.service.deleteSharingProfile()
        try await f.service.enableSharing(displayName: "Replacement", container: f.container)
        f.service.startDashboardSubscription(for: CalendarDay(date: .now))
        await f.remote.dashboardStarted(count: 1)
        let replacementHash = f.store.lastUploadedSnapshotHash
        let replacementUploads = f.remote.uploads.count

        f.remote.releaseStopGrants()
        do {
            try await disable.value
            XCTFail("Expected stale device-disable response to be rejected")
        } catch is CancellationError {
        }

        XCTAssertTrue(f.service.isDeviceSharingEnabled)
        XCTAssertEqual(f.store.lastUploadedSnapshotHash, replacementHash)
        XCTAssertEqual(f.remote.uploads.count, replacementUploads)
        XCTAssertEqual(f.remote.dashboardStarts, 1)
        XCTAssertEqual(f.remote.dashboardCancels, 0)
    }

    func testDashboardReusesSameDayAndCancelsOnDayChangeAndDeletion() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        f.service.startDashboardSubscription(for: today)
        await f.remote.dashboardStarted(count: 1)
        f.service.startDashboardSubscription(for: today)
        XCTAssertEqual(f.remote.dashboardStarts, 1)
        f.service.startDashboardSubscription(for: today.advanced(byDays: 1)!)
        await f.remote.dashboardStarted(count: 2)
        XCTAssertEqual(f.remote.dashboardCancels, 1)
        f.remote.streams[0].send(completion: .failure(QAError.injected))
        XCTAssertNil(f.service.dashboardErrorMessage)
        XCTAssertTrue(f.service.shouldShowDashboardLoading)
        try await f.service.deleteSharingProfile()
        await f.remote.dashboardCancelled(count: 2)
        XCTAssertFalse(f.service.shouldShowDashboardLoading)
        XCTAssertTrue(f.service.dashboard.people.isEmpty)
    }

    func testStaleAuthenticationCannotStartDashboardAfterDeletion() async throws {
        let f = try fixture()
        f.remote.delayAuthentication = true
        f.service.startDashboardSubscription(for: CalendarDay(date: .now))
        await f.remote.authenticationStarted()
        // Release only subscription authentication after delete has committed.
        f.remote.delayAuthentication = false
        try await f.service.deleteSharingProfile()
        f.remote.releaseAuthentication()
        await f.remote.authenticationReleased()
        XCTAssertEqual(f.remote.dashboardStarts, 0)
        XCTAssertFalse(f.service.shouldShowDashboardLoading)
    }

    func testDashboardValueFailureCompletionAndExplicitRestart() async throws {
        let f = try fixture()
        let day = CalendarDay(date: .now)
        f.service.startDashboardSubscription(for: day)
        await f.remote.dashboardStarted(count: 1)
        await Task.yield()
        await observe(read: { _ = f.service.shouldShowDashboardLoading }, until: {
            !f.service.shouldShowDashboardLoading
        }) {
            f.remote.streams[0].send(SharingDashboard(people: []))
        }
        XCTAssertFalse(f.service.shouldShowDashboardLoading)
        await observe(read: { _ = f.service.dashboardErrorMessage }, until: {
            f.service.dashboardErrorMessage != nil
        }) {
            f.remote.streams[0].send(completion: .failure(QAError.injected))
        }
        XCTAssertNotNil(f.service.dashboardErrorMessage)
        f.service.startDashboardSubscription(for: day)
        await f.remote.dashboardStarted(count: 2)
        XCTAssertNil(f.service.dashboardErrorMessage)
        await observe(read: { _ = f.service.shouldShowDashboardLoading }, until: {
            !f.service.shouldShowDashboardLoading
        }) {
            f.remote.streams[1].send(completion: .finished)
        }
        XCTAssertFalse(f.service.shouldShowDashboardLoading)
        f.service.startDashboardSubscription(for: day)
        await f.remote.dashboardStarted(count: 3)
        f.service.stopDashboardSubscription(clearDashboard: true)
    }

    private func person(
        _ profileId: String, incoming: Bool = true, paused: Bool = false, foods: Bool = true
    ) -> SharingPerson {
        SharingPerson(
            relationshipId: "rel-\(profileId)", profileId: profileId, displayName: profileId,
            incomingActive: incoming, outgoingActive: true, scope: SharingScope(macros: true),
            snapshot: nil, foodsShared: foods, outgoingScope: .macros, connectionPaused: paused)
    }

    private func sharedDay(_ day: CalendarDay, foodNames: [String] = ["Eggs", "Toast"]) -> SharingPersonDay {
        SharingPersonDay(
            snapshot: SharedDailySnapshot(
                day: day.sharingDayKey, timeZoneId: "UTC", calories: 500, protein: 30, fat: 20, carbs: 40,
                entryCount: foodNames.count, updatedAt: 1),
            foods: foodNames.enumerated().map {
                SharedFood(
                    localEntryId: "\($0.offset)", sortIndex: $0.offset, name: $0.element, quantityText: "1",
                    calories: 100, protein: 1, carbs: 1, fat: 1)
            })
    }

    private func deliver(_ people: [SharingPerson], to f: Fixture, stream: Int = 0) async {
        await observe(read: { _ = f.service.dashboard }, until: {
            f.service.dashboard.people == people
        }) {
            f.remote.streams[stream].send(SharingDashboard(people: people))
        }
    }

    private func startedDashboard(_ f: Fixture, day: CalendarDay) async {
        f.service.startDashboardSubscription(for: day)
        await f.remote.dashboardStarted(count: 1)
        await Task.yield()
    }

    func testReopenedPersonReadsLastKnownDayAndOnlyForThatPersonAndDay() throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        XCTAssertEqual(f.service.cachedPersonDay(profileId: "alex", day: today), sharedDay(today))
        XCTAssertNil(f.service.cachedPersonDay(profileId: "sam", day: today))
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today.advanced(byDays: 1)!))
    }

    func testNonSharedValueEvictsCachedDay() throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        f.service.cachePersonDay(SharingPersonDay(visibility: .notShared, snapshot: nil, foods: []), profileId: "alex", day: today)
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        f.service.cachePersonDay(SharingPersonDay(visibility: .paused, snapshot: nil, foods: []), profileId: "alex", day: today)
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))
    }

    func testDashboardEvictsRevokedPausedAndRemovedPeopleAndStripsFoodsWhenScopeDrops() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        await startedDashboard(f, day: today)
        for id in ["alex", "sam", "kim", "lee"] {
            f.service.cachePersonDay(sharedDay(today), profileId: id, day: today)
        }
        await deliver(
            [person("alex"), person("sam", incoming: false), person("kim", paused: true), person("lee", foods: false)],
            to: f)
        XCTAssertEqual(f.service.cachedPersonDay(profileId: "alex", day: today), sharedDay(today))
        XCTAssertNil(f.service.cachedPersonDay(profileId: "sam", day: today))
        XCTAssertNil(f.service.cachedPersonDay(profileId: "kim", day: today))
        let macrosOnly = try XCTUnwrap(f.service.cachedPersonDay(profileId: "lee", day: today))
        XCTAssertEqual(macrosOnly.snapshot, sharedDay(today).snapshot)
        XCTAssertTrue(macrosOnly.foods.isEmpty)
        await deliver([], to: f)
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))
    }

    func testRemovePersonDropsCachedDay() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        f.service.cachePersonDay(sharedDay(today), profileId: "sam", day: today)
        try await f.service.removePerson("alex", ownerDay: today)
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))
        XCTAssertNotNil(f.service.cachedPersonDay(profileId: "sam", day: today))
    }

    func testDayRolloverDropsCachedDays() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        await startedDashboard(f, day: today)
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        f.service.startDashboardSubscription(for: today.advanced(byDays: 1)!)
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))
    }

    func testSignOutAndDisabledSharingDropCachedDaysAndRefuseNewOnes() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        try await f.service.deleteSharingProfile()
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))
        f.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        XCTAssertNil(f.service.cachedPersonDay(profileId: "alex", day: today))

        let g = try fixture()
        g.service.cachePersonDay(sharedDay(today), profileId: "alex", day: today)
        try await g.service.disableSharingOnDevice(ownerDay: today)
        XCTAssertNil(g.service.cachedPersonDay(profileId: "alex", day: today))
    }

    func testPersonDayUpdatesSkipsAuthenticationWhileIdentityIsUnchanged() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        _ = try await f.service.personDayUpdates(profileId: "alex", day: today)
        _ = try await f.service.personDayUpdates(profileId: "alex", day: today)
        XCTAssertEqual(f.remote.authentications, 1)
        try await f.service.deleteSharingProfile()
        let afterIdentityChange = f.remote.authentications
        _ = try await f.service.personDayUpdates(profileId: "alex", day: today)
        XCTAssertEqual(f.remote.authentications, afterIdentityChange + 1)
    }

    func testDashboardAuthenticationAlsoCoversPersonDayUpdates() async throws {
        let f = try fixture()
        let today = CalendarDay(date: .now)
        await startedDashboard(f, day: today)
        _ = try await f.service.personDayUpdates(profileId: "alex", day: today)
        XCTAssertEqual(f.remote.authentications, 1)
    }

    func testSecureInviteMigrationColdLoadAndRevokeCleanup() async throws {
        let f = try fixture()
        let secure = SharingInviteTokenStore(service: "SharingReliability.\(UUID())")
        defer { try? secure.deleteToken() }
        let store = SharingLocalStateStore(defaults: f.defaults, tokenStore: secure, identityStore: f.identityStore)
        f.seedLegacyInvite()
        let invite = try XCTUnwrap(store.pendingInvite())
        XCTAssertTrue(f.defaults.string(forKey: AppStorageKeys.sharingPendingInviteToken) == nil)
        XCTAssertTrue(try secure.loadToken() != nil)
        let cold = SharingLocalStateStore(defaults: f.defaults, tokenStore: secure, identityStore: f.identityStore)
        XCTAssertEqual(try cold.pendingInvite()?.inviteId, invite.inviteId)
        let service = SharingSyncService(remoteClient: f.remote, credentialCleanup: f.cleanup, localStateStore: cold)
        try await service.revokeInvite(invite)
        XCTAssertNil(try secure.loadToken())
        XCTAssertNil(try cold.pendingInvite())
    }

    func testCreateInviteReusesCurrentIdentityLinkAcrossServiceRestartWithoutNetwork() async throws {
        let f = try fixture()
        let first = try await f.service.createInvite()
        let calls = f.remote.authentications
        let cold = SharingSyncService(remoteClient: f.remote, credentialCleanup: f.cleanup, localStateStore: f.store)
        let second = try await cold.createInvite()
        XCTAssertEqual(first.appURL, second.appURL)
        XCTAssertEqual(first.inviteId, second.inviteId)
        XCTAssertLessThanOrEqual(abs(first.expiresAt.timeIntervalSince(second.expiresAt)), 0.001)
        XCTAssertEqual(f.remote.invitesCreated, 1)
        XCTAssertEqual(f.remote.authentications, calls)
    }

    func testCreateInviteReplacesExpiredNearExpiryAndUnboundLegacyLinks() async throws {
        for remaining in [-1.0, 1800.0, 3600.0] {
            let f = try fixture()
            try f.store.savePendingInvite(
                f.store.makeInvite(inviteId: "old", token: "old-token", expiresAt: .now.addingTimeInterval(remaining)))
            let next = try await f.service.createInvite()
            XCTAssertNotEqual(next.token, "old-token")
            XCTAssertEqual(f.remote.invitesCreated, 1)
        }
        let f = try fixture()
        f.seedLegacyInvite()
        f.defaults.removeObject(forKey: AppStorageKeys.sharingPendingInviteProfileKey)
        f.defaults.set(Date.now.addingTimeInterval(86400).timeIntervalSince1970, forKey: AppStorageKeys.sharingPendingInviteExpiresAt)
        _ = try await f.service.createInvite()
        XCTAssertEqual(f.remote.invitesCreated, 1)
    }

    func testCreateInviteDoesNotReuseAfterIdentityChangeOrRevocation() async throws {
        let f = try fixture()
        let first = try await f.service.createInvite()
        try f.identityStore.save(SharingIdentity(profileKey: "replacement", profileSecret: "synthetic"))
        XCTAssertNil(try f.service.pendingInvite())
        let replacement = try await f.service.createInvite()
        XCTAssertNotEqual(first.token, replacement.token)
        try await f.service.revokeInvite(replacement)
        let renewed = try await f.service.createInvite()
        XCTAssertNotEqual(replacement.token, renewed.token)
        XCTAssertEqual(f.remote.invitesCreated, 3)
    }

    func testFailedSecureMigrationRetainsLegacyTokenAndThrows() throws {
        let f = try fixture()
        f.seedLegacyInvite()
        f.tokens.failSave = true
        XCTAssertThrowsError(try f.store.pendingInvite())
        XCTAssertTrue(f.defaults.string(forKey: AppStorageKeys.sharingPendingInviteToken) != nil)
        f.tokens.failSave = false
        XCTAssertNotNil(try f.store.pendingInvite())
        XCTAssertTrue(f.defaults.string(forKey: AppStorageKeys.sharingPendingInviteToken) == nil)
    }

    func testInviteSaveFailureAndExpiredCleanupAreExplicit() throws {
        let f = try fixture()
        let invite = f.store.makeInvite(inviteId: "qa", token: UUID().uuidString, expiresAt: .now.addingTimeInterval(3600))
        f.tokens.failSave = true
        XCTAssertThrowsError(try f.store.savePendingInvite(invite))
        XCTAssertTrue(f.defaults.string(forKey: AppStorageKeys.sharingPendingInviteToken) == nil)
        f.tokens.failSave = false
        try f.store.savePendingInvite(invite)
        f.defaults.set(Date.now.addingTimeInterval(-1).timeIntervalSince1970, forKey: AppStorageKeys.sharingPendingInviteExpiresAt)
        f.tokens.failDelete = true
        XCTAssertThrowsError(try f.store.pendingInvite())
        f.tokens.failDelete = false
        XCTAssertNil(try f.store.pendingInvite())
        XCTAssertTrue(f.tokens.token == nil)
    }

    func testDeleteSecureFailureHidesInviteAndRetriesWithoutRemoteCall() async throws {
        let f = try fixture()
        try f.store.savePendingInvite(
            f.store.makeInvite(inviteId: "qa", token: UUID().uuidString, expiresAt: .now.addingTimeInterval(3600)))
        f.tokens.failDelete = true
        do { try await f.service.deleteSharingProfile(); XCTFail("Expected secure failure") } catch {}
        XCTAssertNil(try f.service.pendingInvite())
        XCTAssertFalse(f.service.isDeviceSharingEnabled)
        f.tokens.failDelete = false
        try await f.service.deleteSharingProfile()
        XCTAssertTrue(f.tokens.token == nil)
        XCTAssertEqual(f.remote.deletes, 1)
    }
}

private enum QAError: Error { case injected }

@MainActor
private final class Fixture {
    let suite = "SharingReliability.\(UUID())"
    let defaults: UserDefaults
    let container: ModelContainer
    let remote = ControlledSharingRemote()
    let cleanup = ControlledCleanup()
    let tokens = ControlledTokens()
    let identityStore: SharingIdentityStore
    let store: SharingLocalStateStore
    let service: SharingSyncService

    init() throws {
        defaults = UserDefaults(suiteName: suite)!
        identityStore = SharingIdentityStore(
            item: SharingKeychainItem(
                service: suite, account: SharingKeychainItem.identity.account,
                accessGroup: SharedAppConfiguration.appGroupIdentifier)
        )
        try identityStore.save(SharingIdentity(profileKey: "fixture", profileSecret: "synthetic"))
        store = SharingLocalStateStore(defaults: defaults, tokenStore: tokens, identityStore: identityStore)
        store.isDeviceSharingEnabled = true
        container = try ModelContainer(
            for: DailyGoals.self, FoodItem.self, Meal.self, MealComponent.self,
            LoggedMealComponentSnapshot.self, LogEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        service = SharingSyncService(remoteClient: remote, credentialCleanup: cleanup, localStateStore: store)
    }

    func setCalories(_ calories: Double) throws {
        let context = ModelContext(container)
        for entry in try context.fetch(FetchDescriptor<LogEntry>()) { context.delete(entry) }
        try context.save()
        guard calories > 0 else { return }
        var draft = FoodDraft()
        draft.name = "QA"
        draft.caloriesPerServing = calories
        draft.proteinPerServing = 0
        draft.fatPerServing = 0
        draft.carbsPerServing = 0
        try LogEntryRepository(modelContext: context).logFood(
            draft: draft, reusableFoodPersistenceMode: .none, loggedAt: .now,
            quantityMode: .servings, quantityAmount: 1, operation: "isolated sharing QA"
        )
    }

    /// A logging streak of `days` ending today, each day logged on time so the 48-hour rule counts it.
    func seedStreak(days: Int) throws {
        let context = ModelContext(container)
        let today = CalendarDay(date: .now)
        for offset in 0..<days {
            guard let day = today.advanced(byDays: -offset) else { continue }
            let date = day.startDate.addingTimeInterval(12 * 3600)
            context.insert(
                LogEntry(
                    dateLogged: date, foodName: "QA", source: .custom, servingDescription: "1 serving",
                    caloriesPerServing: 10, proteinPerServing: 0, fatPerServing: 0, carbsPerServing: 0,
                    quantityMode: .servings, servingsConsumed: 1, caloriesConsumed: 10, proteinConsumed: 0,
                    fatConsumed: 0, carbsConsumed: 0, createdAt: date
                )
            )
        }
        try context.save()
    }

    func seedLegacyInvite() {
        defaults.set("qa", forKey: AppStorageKeys.sharingPendingInviteId)
        defaults.set("fixture", forKey: AppStorageKeys.sharingPendingInviteProfileKey)
        defaults.set(UUID().uuidString, forKey: AppStorageKeys.sharingPendingInviteToken)
        defaults.set(Date.now.addingTimeInterval(3600).timeIntervalSince1970, forKey: AppStorageKeys.sharingPendingInviteExpiresAt)
    }

    deinit {
        defaults.removePersistentDomain(forName: suite)
        try? identityStore.delete()
    }
}

@MainActor
private final class ControlledCleanup: SharingCredentialCleanup {
    var shouldFail = false
    var calls = 0
    var completedCalls = 0
    var delay = false
    private var cleanupGate: CheckedContinuation<Void, Never>?
    private var cleanupObserver: CheckedContinuation<Void, Never>?

    func clearLocalIdentity() async throws {
        calls += 1
        if delay {
            delay = false
            await withCheckedContinuation { continuation in
                cleanupGate = continuation
                cleanupObserver?.resume()
                cleanupObserver = nil
            }
        }
        if shouldFail { throw QAError.injected }
        completedCalls += 1
    }

    func cleanupStarted(count: Int) async {
        if calls >= count { return }
        await withCheckedContinuation { cleanupObserver = $0 }
    }

    func releaseCleanup() {
        cleanupGate?.resume()
        cleanupGate = nil
    }
}

private final class ControlledTokens: SharingInviteTokenStorage {
    var token: String?
    var failSave = false
    var failDelete = false
    func loadToken() throws -> String? { token }
    func saveToken(_ token: String) throws {
        if failSave { throw QAError.injected }
        self.token = token
    }
    func deleteToken() throws {
        if failDelete { throw QAError.injected }
        token = nil
    }
}

@MainActor
private final class ControlledSharingRemote: SharingRemote {
    var uploads: [SharingDailySnapshotPayload] = []
    var recognitions: [SharingRecognitionPayload] = []
    var failRecognition: Error?
    var calls: [String] = []
    var committed: SharingDailySnapshotPayload?
    var authentications = 0
    var deletes = 0
    var grantStops = 0
    var failDelete = false
    var delayUpload = false
    var failUpload = false
    var delayStopGrants = false
    var delayAuthentication = false
    var dashboardStarts = 0
    var dashboardCancels = 0
    var streams: [PassthroughSubject<SharingDashboard, Error>] = []
    private var requestedDashboardStreams = Set<Int>()
    private var uploadGate: CheckedContinuation<Void, Never>?
    private var uploadObserver: CheckedContinuation<Void, Never>?
    private var authGate: CheckedContinuation<Void, Never>?
    private var authObserver: CheckedContinuation<Void, Never>?
    private var authReleased = false
    private var authReleaseObserver: CheckedContinuation<Void, Never>?
    private var stopGrantsGate: CheckedContinuation<Void, Never>?
    private var stopGrantsObserver: CheckedContinuation<Void, Never>?
    private var startObserver: (Int, CheckedContinuation<Void, Never>)?
    private var cancelObserver: (Int, CheckedContinuation<Void, Never>)?
    var authenticatedNames: [String] = []
    var purchaseSubmissions = 0
    var setScopeDashboard: SharingDashboard?
    var failScopeWrite = false
    var scopeWrites = 0
    var invitesCreated = 0

    func authenticate(displayName: String) async throws {
        authentications += 1
        authenticatedNames.append(displayName)
        if delayAuthentication {
            await withCheckedContinuation { continuation in
                authGate = continuation
                authObserver?.resume()
                authObserver = nil
            }
            authReleased = true
            authReleaseObserver?.resume()
            authReleaseObserver = nil
        }
    }
    func authenticationStarted() async {
        if authGate != nil { return }
        await withCheckedContinuation { authObserver = $0 }
    }
    func releaseAuthentication() { authGate?.resume(); authGate = nil }
    func authenticationReleased() async {
        if authReleased { return }
        await withCheckedContinuation { authReleaseObserver = $0 }
    }
    func updateDisplayName(_ displayName: String) async throws {}
    func submitPurchase(signedTransaction: String, signedRenewalInfo: String?) async throws {
        purchaseSubmissions += 1
    }
    func upsertRecognition(_ payload: SharingRecognitionPayload) async throws {
        calls.append("recognition")
        recognitions.append(payload)
        if let failRecognition { throw failRecognition }
    }
    func upsertDailySnapshot(_ payload: SharingDailySnapshotPayload) async throws {
        calls.append("totals")
        uploads.append(payload)
        if delayUpload {
            delayUpload = false
            await withCheckedContinuation { continuation in
                uploadGate = continuation
                uploadObserver?.resume()
                uploadObserver = nil
            }
        }
        if failUpload { throw QAError.injected }
        committed = payload
    }
    func uploadStarted() async {
        if uploadGate != nil { return }
        await withCheckedContinuation { uploadObserver = $0 }
    }
    func releaseUpload() { uploadGate?.resume(); uploadGate = nil }
    func dashboard(for day: CalendarDay) -> AnyPublisher<SharingDashboard, Error> {
        let streamIndex = streams.count
        let subject = PassthroughSubject<SharingDashboard, Error>()
        streams.append(subject)
        return subject.handleEvents(
            receiveSubscription: { [self] _ in
                dashboardStarts += 1
                resumeDashboardStartObserverIfReady()
            },
            receiveCancel: { [self] in
                dashboardCancels += 1
                if let (count, observer) = cancelObserver, dashboardCancels >= count {
                    cancelObserver = nil
                    observer.resume()
                }
            },
            receiveRequest: { [self] _ in
                requestedDashboardStreams.insert(streamIndex)
                resumeDashboardStartObserverIfReady()
            }
        ).eraseToAnyPublisher()
    }
    func dashboardStarted(count: Int) async {
        guard !isDashboardReady(count: count) else { return }
        await withCheckedContinuation { startObserver = (count, $0) }
    }
    private func isDashboardReady(count: Int) -> Bool {
        dashboardStarts >= count && (0..<count).allSatisfy(requestedDashboardStreams.contains)
    }
    private func resumeDashboardStartObserverIfReady() {
        guard let (count, observer) = startObserver, isDashboardReady(count: count) else { return }
        startObserver = nil
        observer.resume()
    }
    func dashboardCancelled(count: Int) async {
        if dashboardCancels >= count { return }
        await withCheckedContinuation { cancelObserver = (count, $0) }
    }
    func createInvite(tokenHash: String) async throws -> (inviteId: String, expiresAt: Date) {
        invitesCreated += 1
        return ("qa-\(invitesCreated)", .now.addingTimeInterval(7 * 86400))
    }
    func revokeInvite(id: String) async throws {}
    func acceptInvite(tokenHash: String, ownerDay: CalendarDay) async throws {}
    func setOutgoingSharing(to profileId: String, enabled: Bool, ownerDay: CalendarDay) async throws {}
    func setOutgoingScope(to profileId: String, scope: SharingOutgoingScope, ownerDay: CalendarDay) async throws {
        scopeWrites += 1
        if failScopeWrite { throw QAError.injected }
    }
    func stopSharingMyData(ownerDay: CalendarDay) async throws {
        grantStops += 1
        if delayStopGrants {
            delayStopGrants = false
            await withCheckedContinuation { continuation in
                stopGrantsGate = continuation
                stopGrantsObserver?.resume()
                stopGrantsObserver = nil
            }
        }
    }
    func stopGrantsStarted() async {
        if stopGrantsGate != nil { return }
        await withCheckedContinuation { stopGrantsObserver = $0 }
    }
    func releaseStopGrants() {
        stopGrantsGate?.resume()
        stopGrantsGate = nil
    }
    func removePerson(_ profileId: String, ownerDay: CalendarDay) async throws {}
    func deleteSharingProfile() async throws {
        if failDelete { throw QAError.injected }
        deletes += 1
    }
}
