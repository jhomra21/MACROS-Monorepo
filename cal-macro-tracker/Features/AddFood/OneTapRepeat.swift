import SwiftData
import SwiftUI

extension LogEntry {
    /// The amount the user confirmed when they logged this food, or nil when it cannot be repeated as is.
    /// One tap never invents an amount: it reuses exactly this one, in the mode it was logged in.
    var repeatableAmount: Double? {
        let amount = quantityModeKind == .servings ? servingsConsumed : gramsConsumed
        guard let amount, amount.isFinite, amount > 0 else { return nil }
        return amount
    }

    var repeatAmountDescription: String? {
        guard let amount = repeatableAmount else { return nil }
        if quantityModeKind == .grams { return "\(amount.servingsForDisplay) g" }
        return amount == 1 ? "1 serving" : "\(amount.servingsForDisplay) servings"
    }
}

struct RepeatLogAction {
    let perform: (LogEntry) -> Void
}

extension EnvironmentValues {
    @Entry fileprivate var repeatLogAction: RepeatLogAction?
}

extension View {
    /// Lets descendant `repeatLogActions` views log a food's last amount right away, and offers Undo for about five seconds.
    func oneTapRepeat(loggingDay: CalendarDay?) -> some View {
        modifier(OneTapRepeatModifier(loggingDay: loggingDay))
    }

    /// Context menu, VoiceOver action and, for list rows, a leading swipe action that log a food's last confirmed amount.
    /// Nothing is added when `entry` is nil or has no amount to repeat. Pills sit outside the list's row, so they pass
    /// `offersSwipe: false`. `isEnabled: false` takes the actions away without rebuilding the row.
    func repeatLogActions(_ entry: LogEntry?, offersSwipe: Bool, isEnabled: Bool = true) -> some View {
        modifier(RepeatLogActions(entry: entry, offersSwipe: offersSwipe, isEnabled: isEnabled))
    }
}

private struct RepeatLogActions: ViewModifier {
    @Environment(\.repeatLogAction) private var action
    let entry: LogEntry?
    let offersSwipe: Bool
    let isEnabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if let action, let entry, let amount = entry.repeatAmountDescription {
            let perform = { if isEnabled { action.perform(entry) } }
            let base =
                content
                .contextMenu {
                    if isEnabled {
                        Button("Log Again (\(amount))", systemImage: "arrow.clockwise", action: perform)
                    }
                }
                .accessibilityAction(named: "Log again, \(amount)", perform)
            if offersSwipe {
                base.swipeActions(edge: .leading, allowsFullSwipe: true) {
                    if isEnabled {
                        Button("Log Again", systemImage: "arrow.clockwise", action: perform)
                            .tint(.accentColor)
                    }
                }
            } else {
                base
            }
        } else {
            content
        }
    }
}

private struct RepeatedLog: Equatable {
    let entryID: UUID
    let name: String
    let amount: String
}

private struct OneTapRepeatModifier: ViewModifier {
    @Environment(SharingSyncService.self) private var sharingSyncService
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Only the latest log can be undone; a newer one replaces the banner and makes the previous one final.
    @State private var repeated: RepeatedLog?
    @State private var feedbackToken = 0
    @State private var errorTitle = ""
    @State private var errorMessage: String?
    let loggingDay: CalendarDay?

    func body(content: Content) -> some View {
        content
            .environment(\.repeatLogAction, RepeatLogAction(perform: repeatLog))
            .safeAreaInset(edge: .bottom) {
                if let repeated {
                    RepeatLogBanner(name: repeated.name, amount: repeated.amount) { undo(repeated) }
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .smooth, value: repeated)
            .sensoryFeedback(.success, trigger: feedbackToken)
            .task(id: undoCountdownID) {
                // Undo is offered for a few seconds, like a system snackbar. SwiftUI cancels this task when a newer log,
                // Undo, or an error alert changes the id, or the screen goes away; a cancelled sleep returns before
                // clearing, so a stale timer never hides a newer banner. VoiceOver users keep the banner until they act
                // or leave.
                guard undoCountdownID != nil, (try? await Task.sleep(for: .seconds(5))) != nil
                else { return }
                repeated = nil
            }
            .errorBanner(message: $errorMessage, title: errorTitle)
    }

    private var undoCountdownID: UUID? {
        errorMessage == nil && voiceOverEnabled == false ? repeated?.entryID : nil
    }

    private var repository: LogEntryRepository {
        LogEntryRepository(modelContext: modelContext, onDailyTotalsChanged: sharingSyncService.syncAfterDailyTotalsChange)
    }

    private func repeatLog(_ entry: LogEntry) {
        guard let amount = entry.repeatAmountDescription else { return }
        do {
            let id = try repository.logAgainReturningID(
                entry: entry,
                loggedAt: loggingDay?.date(matchingTimeOf: .now) ?? .now,
                operation: "Log food again from Add Food"
            )
            guard let id else { return }
            repeated = RepeatedLog(entryID: id, name: entry.foodName, amount: amount)
            feedbackToken += 1
            AccessibilityNotification.Announcement("Logged \(entry.foodName), \(amount)").post()
        } catch {
            errorTitle = "Can't Log Food"
            errorMessage = error.localizedDescription
        }
    }

    private func undo(_ log: RepeatedLog) {
        let id = log.entryID
        var descriptor = FetchDescriptor<LogEntry>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        do {
            if let entry = try modelContext.fetch(descriptor).first {
                try repository.delete(entry: entry, operation: "Undo log food again")
            }
            repeated = nil
        } catch {
            errorTitle = "Can't Undo"
            errorMessage = error.localizedDescription
        }
    }
}

private struct RepeatLogBanner: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let name: String
    let amount: String
    let undo: () -> Void

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text("Logged \(name), \(amount)")
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("repeat-log-banner")
            Button("Undo", action: undo)
                .fontWeight(.semibold)
                .accessibilityIdentifier("repeat-log-undo")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .appGlassRoundedRect(cornerRadius: 24, interactive: false)
        .accessibilityElement(children: .contain)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
