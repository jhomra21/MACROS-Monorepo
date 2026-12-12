#if os(iOS)
import SwiftUI
import TipKit

/// One-time Today hint, shown after three different days of logging. It ends when dismissed or when the guide opens.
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

/// The hint-style inline tip Apple's Offering help guidance describes for a tip that is not about one control. It is TipKit's
/// own `TipView` with its system styling and action button, placed below the rings so nothing is covered.
struct WidgetDiscoveryTipHint: View {
    let today: CalendarDay
    @Environment(\.todayTipGroup) private var tipGroup
    @State private var isGuidePresented = false

    var body: some View {
        #if DEBUG
        // UI fixtures hide this tip unless a test asks for it, so it never covers unrelated controls.
        if UITestFixture.current?.showsWidgetTip != false { content }
        #else
        content
        #endif
    }

    private var content: some View {
        VStack(spacing: 0) {
            if let tip = tipGroup?.currentTip as? WidgetDiscoveryTip {
                TipView(tip) { action in
                    guard action.id == "show-guide" else { return }
                    tip.invalidate(reason: .actionPerformed)
                    isGuidePresented = true
                }
                .padding(.top, 12)
            }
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

#endif
