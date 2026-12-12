import SwiftUI
import TipKit

/// Keeps Today to one hint at a time: a tip and a moment card never share the screen, and tips queue behind each other.
enum TodayTipGate {
    /// Set by the moment slot while a card is showing; every Today tip waits for it to clear.
    @Parameter static var isMomentShowing: Bool = false
}

extension EnvironmentValues {
    /// The Today tips in priority order. Only `currentTip` may present, so popovers never stack.
    @Entry var todayTipGroup: TipGroup?
}

extension View {
    /// Presents the tip only while the Today group has chosen it.
    func groupedPopoverTip<T: Tip>(
        _ type: T.Type, in group: TipGroup?, action: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }
    ) -> some View {
        popoverTip(group?.currentTip as? T, action: action)
    }
}

/// Optional hints that replace the old forced tour. They wait until the user has logged, and each shows once.
struct RingDetailsTip: Tip {
    @Parameter static var isDashboardSettled: Bool = false

    var title: Text { Text("Tap the rings") }
    var message: Text? { Text("Make them bigger and see more nutrition details.") }
    var image: Image? { Image(systemName: "hand.tap") }
    var rules: [Rule] { [#Rule(Self.$isDashboardSettled) { $0 }, #Rule(TodayTipGate.$isMomentShowing) { !$0 }] }
    var options: [any TipOption] { Tips.MaxDisplayCount(1) }
}

struct MacroFocusTip: Tip {
    @Parameter static var isRingExplored: Bool = false

    var title: Text { Text("Focus on a macro") }
    var message: Text? { Text("Tap Protein, Carbs or Fat to highlight it on the rings.") }
    var image: Image? { Image(systemName: "hand.tap") }
    var rules: [Rule] { [#Rule(Self.$isRingExplored) { $0 }, #Rule(TodayTipGate.$isMomentShowing) { !$0 }] }
    var options: [any TipOption] { Tips.MaxDisplayCount(1) }
}
