import Combine
import ConvexMobile
import Foundation

private struct CreateInviteResponse: Decodable {
    let inviteId: String
    let expiresAt: Double
}

private struct SharingMutationStatus: Decodable {
    let ok: Bool
}

private struct UpsertDailySnapshotResponse: Decodable {
    let snapshotId: String
}

@MainActor
protocol SharingRemote {
    func authenticate(displayName: String) async throws
    func updateDisplayName(_ displayName: String) async throws
    func upsertDailySnapshot(_ payload: SharingDailySnapshotPayload) async throws
    func upsertRecognition(_ payload: SharingRecognitionPayload) async throws
    func dashboard(for day: CalendarDay) -> AnyPublisher<SharingDashboard, Error>
    func personDay(profileId: String, day: CalendarDay) -> AnyPublisher<SharingPersonDay, Error>
    func createInvite(tokenHash: String) async throws -> (inviteId: String, expiresAt: Date)
    func revokeInvite(id: String) async throws
    func acceptInvite(tokenHash: String, ownerDay: CalendarDay) async throws
    func setOutgoingSharing(to profileId: String, enabled: Bool, ownerDay: CalendarDay) async throws
    func setOutgoingScope(to profileId: String, scope: SharingOutgoingScope, ownerDay: CalendarDay) async throws
    func submitPurchase(signedTransaction: String, signedRenewalInfo: String?) async throws
    func stopSharingMyData(ownerDay: CalendarDay) async throws
    func removePerson(_ profileId: String, ownerDay: CalendarDay) async throws
    func deleteSharingProfile() async throws
}

extension SharingRemote {
    func upsertRecognition(_ payload: SharingRecognitionPayload) async throws {}

    func personDay(profileId: String, day: CalendarDay) -> AnyPublisher<SharingPersonDay, Error> {
        Empty(completeImmediately: true).eraseToAnyPublisher()
    }

    func setOutgoingScope(to profileId: String, scope: SharingOutgoingScope, ownerDay: CalendarDay) async throws {
        try await setOutgoingSharing(to: profileId, enabled: scope != .off, ownerDay: ownerDay)
    }

    func submitPurchase(signedTransaction: String, signedRenewalInfo: String?) async throws {}
}

@MainActor
protocol SharingCredentialCleanup {
    func clearLocalIdentity() async throws
}

@MainActor
struct SharingRemoteClient: SharingRemote {
    let authService: SharingAuthService

    func authenticate(displayName: String) async throws {
        _ = try await authService.authenticate(displayName: displayName)
    }

    func updateDisplayName(_ displayName: String) async throws {
        let _: SharingMutationStatus = try await authService.client.mutation(
            "sharing:updateDisplayName",
            with: ["displayName": displayName]
        )
    }

    func upsertDailySnapshot(_ payload: SharingDailySnapshotPayload) async throws {
        let _: UpsertDailySnapshotResponse = try await authService.client.mutation(
            "sharing:syncMyDay",
            with: payload.convexArguments
        )
    }

    func upsertRecognition(_ payload: SharingRecognitionPayload) async throws {
        let _: SharingMutationStatus = try await authService.client.mutation(
            "sharing:setMyRecognition",
            with: payload.convexArguments
        )
    }

    func personDay(profileId: String, day: CalendarDay) -> AnyPublisher<SharingPersonDay, Error> {
        let dayKey = day.sharingDayKey
        return authService.client
            .subscribe(
                to: "sharing:personDay",
                with: ["otherProfileId": profileId, "day": dayKey, "ownerToday": dayKey],
                yielding: SharingPersonDay.self
            )
            .mapError { $0 as Error }
            .eraseToAnyPublisher()
    }

    func dashboard(for day: CalendarDay) -> AnyPublisher<SharingDashboard, Error> {
        let dayKey = day.sharingDayKey
        return authService.client
            .subscribe(
                to: "sharing:sharingDashboard",
                with: ["day": dayKey, "ownerToday": dayKey],
                yielding: SharingDashboard.self
            )
            .mapError { $0 as Error }
            .eraseToAnyPublisher()
    }

    func createInvite(tokenHash: String) async throws -> (inviteId: String, expiresAt: Date) {
        let response: CreateInviteResponse = try await authService.client.mutation(
            "sharing:createInvite",
            with: ["tokenHash": tokenHash]
        )
        return (response.inviteId, Date(timeIntervalSince1970: response.expiresAt / 1000))
    }

    func revokeInvite(id inviteId: String) async throws {
        let _: SharingMutationStatus = try await authService.client.mutation(
            "sharing:revokePendingInvite",
            with: ["inviteId": inviteId]
        )
    }

    func acceptInvite(tokenHash: String, ownerDay: CalendarDay) async throws {
        let _: [String: String] = try await authService.client.mutation(
            "sharing:acceptInvite",
            with: ["tokenHash": tokenHash, "ownerDay": ownerDay.sharingDayKey]
        )
    }

    func setOutgoingScope(to profileId: String, scope: SharingOutgoingScope, ownerDay: CalendarDay) async throws {
        let _: SharingMutationStatus = try await authService.client.mutation(
            "sharing:setOutgoingScope",
            with: ["otherProfileId": profileId, "scope": scope.rawValue, "ownerDay": ownerDay.sharingDayKey]
        )
    }

    func setOutgoingSharing(to profileId: String, enabled: Bool, ownerDay: CalendarDay) async throws {
        try await setOutgoingScope(to: profileId, scope: enabled ? .macros : .off, ownerDay: ownerDay)
    }

    func submitPurchase(signedTransaction: String, signedRenewalInfo: String?) async throws {
        var arguments: [String: ConvexEncodable?] = ["signedTransaction": signedTransaction]
        arguments["signedRenewalInfo"] = signedRenewalInfo
        let _: SharingMutationStatus = try await authService.client.action("entitlements:submitPurchase", with: arguments)
    }

    func stopSharingMyData(ownerDay: CalendarDay) async throws {
        let _: SharingMutationStatus = try await authService.client.mutation(
            "sharing:stopSharingMyData",
            with: ["ownerDay": ownerDay.sharingDayKey]
        )
    }

    func removePerson(_ profileId: String, ownerDay: CalendarDay) async throws {
        let _: SharingMutationStatus = try await authService.client.mutation(
            "sharing:removePerson",
            with: ["otherProfileId": profileId, "ownerDay": ownerDay.sharingDayKey]
        )
    }

    func deleteSharingProfile() async throws {
        let _: SharingMutationStatus = try await authService.client.mutation("sharing:deleteMySharingProfile")
    }
}
