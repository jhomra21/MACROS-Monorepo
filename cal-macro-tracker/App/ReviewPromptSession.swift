import Foundation
import os

/// Whether this process had a failed meal photo estimate, a food search error or a purchase error.
/// Shared mutable state on purpose: the three failure sites are in unrelated features, and the value must
/// reset on every launch, so it is never persisted.
@MainActor
enum ReviewPromptSession {
    private(set) static var hadProblem = false

    static func recordProblem(_ reason: String) {
        hadProblem = true
        #if DEBUG
        ReviewPromptLog.logger.notice("Review requests off for this session: \(reason, privacy: .public).")
        #endif
    }
}

#if DEBUG
enum ReviewPromptLog {
    static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "cal-macro-tracker", category: "AppReview")
}
#endif
