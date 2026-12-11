import TipKit

/// Optional hints that replace the old forced tour. They wait until the user has logged, and each shows once.
struct RingDetailsTip: Tip {
    @Parameter static var isDashboardSettled: Bool = false

    var title: Text { Text("Tap the rings") }
    var message: Text? { Text("Make them bigger and see more nutrition details.") }
    var image: Image? { Image(systemName: "hand.tap") }
    var rules: [Rule] { #Rule(Self.$isDashboardSettled) { $0 } }
    var options: [any TipOption] { Tips.MaxDisplayCount(1) }
}

struct MacroFocusTip: Tip {
    @Parameter static var isRingExplored: Bool = false

    var title: Text { Text("Focus on a macro") }
    var message: Text? { Text("Tap Protein, Carbs or Fat to highlight it on the rings.") }
    var image: Image? { Image(systemName: "hand.tap") }
    var rules: [Rule] { #Rule(Self.$isRingExplored) { $0 } }
    var options: [any TipOption] { Tips.MaxDisplayCount(1) }
}
