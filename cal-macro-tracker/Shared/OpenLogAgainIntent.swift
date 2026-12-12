#if os(iOS)
import AppIntents
import Foundation

extension Notification.Name {
    static let appIntentOpenRequestPosted = Notification.Name("appIntentOpenRequestPosted")
}

/// Where an app intent leaves the route it wants the app to open. The intent runs in the app process, which may still be
/// launching, so the request waits here until the app root reads it on launch, on activation, or from the notification.
@MainActor
enum IntentOpenRequestMailbox {
    private static var pending: AppOpenRequest?

    static func post(_ request: AppOpenRequest) {
        pending = request
        NotificationCenter.default.post(name: .appIntentOpenRequestPosted, object: nil)
    }

    static func take() -> AppOpenRequest? {
        defer { pending = nil }
        return pending
    }
}

/// Opens Log Food for the user's most recent food at its last confirmed amount. The foreground mode brings the app up and
/// runs this in the app process, so the route is handed over in memory instead of through a custom URL scheme, which
/// `OpenURLIntent` documents only for universal links. The app never saves from here: logging also writes Health, syncs
/// sharing and reloads widgets, and the user confirms the amount on the review screen.
struct OpenLogAgainIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Again"
    static let description = IntentDescription("Opens Log Food with your most recent food.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentOpenRequestMailbox.post(.logAgain)
        return .result()
    }
}
#endif
