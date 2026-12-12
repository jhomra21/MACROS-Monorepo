#if os(iOS)
import SwiftUI
import TipKit

/// One-time Today hint, shown after three different days of logging. It sits on the rings as a popover, so it never takes
/// a row from Today. It ends when dismissed or when the guide opens.
struct WidgetDiscoveryTip: Tip {
    @Parameter static var loggedDays: Int = 0

    var title: Text { Text("Put MACROS on your Home Screen") }
    var message: Text? { Text("Your rings at a glance, and one tap to log.") }
    var image: Image? { Image(systemName: "apps.iphone.badge.plus") }

    var rules: [Rule] {
        #Rule(Self.$loggedDays) { $0 >= 3 }
        #Rule(TodayTipGate.$isMomentShowing) { !$0 }
    }

    var options: [any TipOption] {
        MaxDisplayCount(1)
    }

    var actions: [Action] {
        Action(id: "show-guide", title: "Show me how")
    }
}

private struct WidgetDiscoveryTipModifier: ViewModifier {
    let today: CalendarDay
    @Environment(\.todayTipGroup) private var tipGroup
    @State private var isGuidePresented = false
    private let tip = WidgetDiscoveryTip()

    func body(content: Content) -> some View {
        content
            .groupedPopoverTip(WidgetDiscoveryTip.self, in: tipGroup) { action in
                guard action.id == "show-guide" else { return }
                tip.invalidate(reason: .actionPerformed)
                isGuidePresented = true
            }
            .background {
                LoggingStreakReader(today: today) { summary, _ in
                    Color.clear.onChange(of: summary.totalLoggedDays, initial: true) { _, days in
                        WidgetDiscoveryTip.loggedDays = days
                    }
                }
            }
            .sheet(isPresented: $isGuidePresented) {
                AddWidgetGuideSheet()
            }
    }
}

extension View {
    /// UI fixtures hide this tip unless a test asks for it, so it never covers unrelated controls.
    @ViewBuilder
    func widgetDiscoveryTip(today: CalendarDay) -> some View {
        #if DEBUG
        if UITestFixture.current?.showsWidgetTip == false {
            self
        } else {
            modifier(WidgetDiscoveryTipModifier(today: today))
        }
        #else
        modifier(WidgetDiscoveryTipModifier(today: today))
        #endif
    }
}
#endif
