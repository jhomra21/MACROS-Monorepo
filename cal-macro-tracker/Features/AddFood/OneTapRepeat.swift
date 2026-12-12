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
    /// Lets descendant `RepeatLogButton` rows log a food's last amount right away, and offers Undo for about five seconds.
    func oneTapRepeat(loggingDay: CalendarDay?) -> some View {
        modifier(OneTapRepeatModifier(loggingDay: loggingDay))
    }

    /// Long-press shortcut for rows whose main tap opens Log Food.
    func repeatLogLongPress(_ entry: LogEntry?) -> some View {
        modifier(RepeatLogLongPress(entry: entry))
    }
}

/// The trailing "+" on a suggestion or recent row. Shows nothing when there is no confirmed amount to repeat.
struct RepeatLogButton: View {
    @Environment(\.repeatLogAction) private var action
    let entry: LogEntry?
    /// Rows keep the slot when there is nothing to repeat, so their calorie columns line up.
    var reservesSpace = false

    var body: some View {
        if let action, let entry, let amount = entry.repeatAmountDescription {
            Button {
                action.perform(entry)
            } label: {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Log \(entry.foodName) again, \(amount)")
            .accessibilityIdentifier("repeat-log-\(entry.foodName)")
        } else if reservesSpace, action != nil {
            Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
        }
    }
}

private struct RepeatLogLongPress: ViewModifier {
    @Environment(\.repeatLogAction) private var action
    let entry: LogEntry?

    func body(content: Content) -> some View {
        if let action, let entry, let amount = entry.repeatAmountDescription {
            // The gesture sits on a parent of the row's own button and has high priority; on the button itself, or at normal
            // priority, the button takes the touch and a long press never fires.
            HStack(spacing: 0) { content }
                .highPriorityGesture(LongPressGesture(minimumDuration: 0.5).onEnded { _ in action.perform(entry) })
                .accessibilityAction(named: "Log again, \(amount)") { action.perform(entry) }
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
