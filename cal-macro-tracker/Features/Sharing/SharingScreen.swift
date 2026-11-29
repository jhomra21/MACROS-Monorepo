import SwiftData
import SwiftUI

struct SharingScreen: View {
    @Environment(AppDayContext.self) private var dayContext
    @Environment(SharingSyncService.self) private var sharingSyncService
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.isSharingDeviceEnabled) private var isSharingDeviceEnabled = false
    @AppStorage(AppStorageKeys.sharingDisplayName) private var sharingDisplayName = "Me"
    @AppStorage(AppStorageKeys.sharingBadgeChoice) private var badgeChoiceStored = SharingBadgeChoice.highest.storedValue
    @AppStorage(AppStorageKeys.sharingHidesStreak) private var hidesStreak = false
    @AppStorage(AppStorageKeys.streakHighestBadgeDays) private var highestBadgeDays = 0

    @State private var invite: SharingInvite?
    @State private var inviteToken = ""
    @State private var isSavingProfile = false
    @State private var isCreatingInvite = false
    @State private var isAcceptingInvite = false
    @State private var errorMessage: String?
    @State private var destructiveAction: SharingDestructiveAction?
    @State private var inviteConfirmationInput: String?

    init(initialInviteInput: String? = nil) {
        _inviteToken = State(initialValue: initialInviteInput ?? "")
        _inviteConfirmationInput = State(initialValue: initialInviteInput)
    }

    var body: some View {
        Form {
            Section {
                Toggle("Sharing", isOn: sharingToggleBinding)

                TextField("Display name", text: $sharingDisplayName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .disabled(!isSharingDeviceEnabled)
                if isSharingDeviceEnabled {
                    Button(profileButtonTitle, action: saveProfile)
                        .disabled(isProfileButtonDisabled)
                }
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        "Sharing is off by default. When it's on, MACROS sends your display name, daily goals, and today's calories, protein, carbs, fat, and number of entries so the people you connect with can see your day. If you choose, it also sends one streak badge and your logging streak count."
                    )
                    Text(
                        "For each person, choose Nothing, Macros, or Macros + Foods. Macros + Foods also sends today's food names, amounts, calories, and macros. Times, notes, photos, and barcodes are never sent, and foods are deleted from our server when you stop sharing them."
                    )
                    Text("A connection works while either person has MACROS Pro. Shared information is best-effort and not medical advice.")
                }
            }

            badgeSection

            Section {
                PaidFeatureGate(.sharingInvites) {
                    Button(isCreatingInvite ? "Creating Invite…" : "Create Invite Link") {
                        createInvite()
                    }
                    .disabled(!isSharingDeviceEnabled || isCreatingInvite)

                    if let invite {
                        ShareLink(item: invite.appURL) {
                            Label("Share Invite", systemImage: "square.and.arrow.up")
                        }
                        Text(invite.appURL.absoluteString)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        Text("Fallback web link: \(invite.url.absoluteString)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        Text("Expires \(invite.expiresAt.formatted(date: .abbreviated, time: .shortened)).")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } locked: {
                    ProLockedRow(title: "Create Invite Link", context: .sharingInvites)
                }

                if let invite {
                    Button("Revoke Invite", role: .destructive) {
                        destructiveAction = .revokeInvite(invite)
                    }
                }
            } header: {
                Text("Invite Someone")
            } footer: {
                Text(
                    "Creating invites needs MACROS Pro. Anyone with your link can connect and share back for free until it expires after 7 days or you revoke it. Create Invite shows the same link while it’s valid. To replace it, revoke it first."
                )
            }

            Section {
                TextField("Invite token or link", text: $inviteToken)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                Button(isAcceptingInvite ? "Accepting…" : "Accept Invite") {
                    confirmInviteAcceptance(inviteToken)
                }
                .disabled(isAcceptInviteDisabled)
            } header: {
                Text("Accept Invite")
            } footer: {
                Text("Expired or revoked invites can’t be accepted.")
            }

            Section {
                PaidFeatureGate(.sharedPersonWidget) {
                    Picker(
                        "Default person",
                        selection: Binding(
                            get: { sharingSyncService.defaultWidgetProfileId },
                            set: { profileId in
                                do {
                                    try sharingSyncService.setDefaultWidgetPerson(profileId)
                                } catch {
                                    errorMessage = error.localizedDescription
                                }
                            }
                        )
                    ) {
                        Text("None").tag(String?.none)
                        ForEach(sharingSyncService.widgetPeople) { person in
                            Text(person.name).tag(Optional(person.id))
                        }
                    }
                    .disabled(!isSharingDeviceEnabled)
                } locked: {
                    ProLockedRow(title: "Shared Widgets", context: .sharedPersonWidget)
                }
            } header: {
                Text("Shared Widgets")
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        "Widgets set to Default follow this person. Choose a different person in Edit Widget to keep a widget fixed. Use a Smart Stack to switch between widgets."
                    )
                    Text(
                        "Shared widgets refresh today's macros and goals in the background, about every 30 minutes. Widgets mark names and nutrition as private; iOS Lock Screen privacy settings control their visibility while locked. Protected local copies expire at midnight; removal is best-effort until the next update."
                    )
                }
            }

            Section {
                Button("Stop Sharing With Everyone", role: .destructive) {
                    destructiveAction = .stopSharing
                }
                .disabled(!isSharingDeviceEnabled)

                Button("Delete Sharing Profile", role: .destructive) {
                    destructiveAction = .deleteProfile
                }
            } footer: {
                Text(
                    "Deleting your sharing profile permanently removes cloud sharing data and relationships. Local food and log data stays on this device."
                )
            }
        }
        .navigationTitle("Sharing")
        .inlineNavigationTitle()
        .errorBanner(message: $errorMessage, title: "Sharing Failed")
        .alert(
            destructiveAction?.title ?? "",
            isPresented: destructiveActionBinding,
        ) {
            if let destructiveAction {
                Button(destructiveAction.buttonTitle, role: .destructive) {
                    perform(destructiveAction)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let destructiveAction {
                Text(destructiveAction.message)
            }
        }
        .alert(
            "Start Sharing?",
            isPresented: inviteConfirmationBinding,
        ) {
            Button(isAcceptingInvite ? "Accepting…" : "Start Sharing") {
                acceptInvite(input: inviteConfirmationInput ?? inviteToken)
            }
            .disabled(!isSharingDeviceEnabled || isAcceptingInvite)

            Button("Cancel", role: .cancel) {
                inviteConfirmationInput = nil
            }
        } message: {
            Text(
                isSharingDeviceEnabled
                    ? "Accept this invite to share current-day macro totals with this person."
                    : "Enable sharing on this device before accepting this invite."
            )
        }
        .task {
            do {
                invite = try sharingSyncService.pendingInvite()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        .onChange(of: isSharingDeviceEnabled) { _, enabled in
            if !enabled { invite = nil }
        }
    }

    private var earnedBadges: [StreakBadge] {
        StreakBadge.earned(best: 0, highestEarnedDays: highestBadgeDays)
    }

    private var badgeSection: some View {
        Section {
            if earnedBadges.isEmpty {
                LabeledContent("Badge people see", value: "None earned yet")
            } else {
                Picker("Badge people see", selection: badgeChoiceBinding) {
                    Text("Highest earned").tag(SharingBadgeChoice.highest)
                    ForEach(earnedBadges) { badge in
                        Text("\(badge.days)-day badge").tag(SharingBadgeChoice.badge(badge))
                    }
                    Text("None").tag(SharingBadgeChoice.none)
                }
                .accessibilityIdentifier("sharing-badge-picker")
            }
            Toggle("Show my streak", isOn: Binding(get: { !hidesStreak }, set: { hidesStreak = !$0 }))
                .accessibilityIdentifier("sharing-streak-toggle")
        } header: {
            Text("Badge and Streak")
        } footer: {
            Text(
                "People you share with see your chosen badge and your logging streak next to your macros, in their list, on your page and in their widget. It is the same for everyone you share with. Only the badge and the streak count are sent, never what you ate."
            )
        }
        .disabled(!isSharingDeviceEnabled)
        .onChange(of: badgeChoiceStored) { syncRecognition() }
        .onChange(of: hidesStreak) { syncRecognition() }
    }

    /// A saved badge that is not earned (restored settings) shows as the default instead of an empty picker.
    private var badgeChoiceBinding: Binding<SharingBadgeChoice> {
        Binding(
            get: {
                let stored = SharingBadgeChoice(storedValue: badgeChoiceStored)
                if case let .badge(badge) = stored, !earnedBadges.contains(badge) { return .highest }
                return stored
            },
            set: { badgeChoiceStored = $0.storedValue }
        )
    }

    private func syncRecognition() {
        sharingSyncService.syncAfterRecognitionSettingsChange(container: modelContext.container)
    }

    private var destructiveActionBinding: Binding<Bool> {
        Binding(
            get: { destructiveAction != nil },
            set: { if !$0 { destructiveAction = nil } }
        )
    }

    private var inviteConfirmationBinding: Binding<Bool> {
        Binding(
            get: { inviteConfirmationInput != nil },
            set: { if !$0 { inviteConfirmationInput = nil } }
        )
    }

    private var sharingToggleBinding: Binding<Bool> {
        Binding(
            get: { isSharingDeviceEnabled },
            set: { enabled in
                if enabled {
                    saveProfile()
                } else {
                    Task {
                        do {
                            try await sharingSyncService.disableSharingOnDevice(ownerDay: dayContext.today)
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
        )
    }

    private var profileButtonTitle: String {
        if isSavingProfile {
            return isSharingDeviceEnabled ? "Saving…" : "Enabling…"
        }
        return isSharingDeviceEnabled ? "Save Display Name" : "Enable Sharing"
    }

    private var isProfileButtonDisabled: Bool {
        isSavingProfile || normalizedSharingDisplayName.isEmpty
    }

    private var normalizedSharingDisplayName: String {
        sharingDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isAcceptInviteDisabled: Bool {
        !isSharingDeviceEnabled
            || inviteToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || isAcceptingInvite
    }

    private func saveProfile() {
        let displayName = normalizedSharingDisplayName
        isSavingProfile = true
        Task {
            do {
                if isSharingDeviceEnabled {
                    try await sharingSyncService.updateDisplayName(displayName)
                } else {
                    try await sharingSyncService.enableSharing(displayName: displayName, container: modelContext.container)
                }
                sharingDisplayName = displayName
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
            isSavingProfile = false
        }
    }

    private func createInvite() {
        isCreatingInvite = true
        Task {
            do {
                invite = try await sharingSyncService.createInvite()
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
            isCreatingInvite = false
        }
    }

    private func revokeInvite(_ invite: SharingInvite) {
        Task {
            do {
                try await revokeInviteAndClear(invite)
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func confirmInviteAcceptance(_ input: String) {
        inviteConfirmationInput = input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func acceptInvite(input: String) {
        guard isSharingDeviceEnabled else {
            errorMessage = "Enable sharing on this device before accepting this invite."
            return
        }
        let token = input.trimmingCharacters(in: .whitespacesAndNewlines)
        isAcceptingInvite = true
        Task {
            do {
                try await sharingSyncService.acceptInvite(input: token, ownerDay: dayContext.today)
                inviteToken = ""
                inviteConfirmationInput = nil
                errorMessage = nil
            } catch {
                errorMessage = "This invite is unavailable."
            }
            isAcceptingInvite = false
        }
    }

    private func perform(_ action: SharingDestructiveAction) {
        Task {
            do {
                switch action {
                case let .revokeInvite(invite):
                    try await revokeInviteAndClear(invite)
                case .stopSharing:
                    try await sharingSyncService.stopSharingMyData(ownerDay: dayContext.today)
                case .deleteProfile:
                    try await sharingSyncService.deleteSharingProfile()
                    invite = nil
                }
                errorMessage = nil
            } catch {
                if !sharingSyncService.isDeviceSharingEnabled { invite = nil }
                errorMessage = error.localizedDescription
            }
            destructiveAction = nil
        }
    }

    private func revokeInviteAndClear(_ invite: SharingInvite) async throws {
        do {
            try await sharingSyncService.revokeInvite(invite)
            self.invite = nil
        } catch {
            self.invite = try? sharingSyncService.pendingInvite()
            throw error
        }
    }
}

private enum SharingDestructiveAction: Identifiable {
    case revokeInvite(SharingInvite)
    case stopSharing
    case deleteProfile

    var id: String {
        switch self {
        case let .revokeInvite(invite):
            "revoke-invite-\(invite.inviteId)"
        case .stopSharing:
            "stop-sharing"
        case .deleteProfile:
            "delete-profile"
        }
    }

    var title: String {
        switch self {
        case .revokeInvite:
            "Revoke invite?"
        case .stopSharing:
            "Stop sharing your data?"
        case .deleteProfile:
            "Delete sharing profile?"
        }
    }

    var buttonTitle: String {
        switch self {
        case .revokeInvite:
            "Revoke Invite"
        case .stopSharing:
            "Stop Sharing"
        case .deleteProfile:
            "Delete Sharing Profile"
        }
    }

    var message: String {
        switch self {
        case .revokeInvite:
            "This invite link will stop working. You can create a new invite later."
        case .stopSharing:
            "This closes all outgoing sharing grants. Existing people remain connected, but your totals will not be shared until you re-enable a person."
        case .deleteProfile:
            "This permanently removes cloud sharing identity, relationships, invites, and uploaded snapshots. Your local food and log data remains on this device."
        }
    }
}
