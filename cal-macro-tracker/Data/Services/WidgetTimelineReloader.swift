import SwiftData
import WidgetKit

enum WidgetTimelineReloader {
    /// Pass the container whenever log data may have changed, so the streak and last food reach the widgets first.
    static func reloadMacroWidgets(publishingHabitFrom container: ModelContainer? = nil) {
        if let container { WidgetHabitPublisher.publish(from: container) }
        WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfiguration.dailyMacroWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfiguration.dailyMacroAccessoryWidgetKind)
        #if os(iOS)
        ControlCenter.shared.reloadControls(ofKind: SharedAppConfiguration.logAgainControlKind)
        #endif
    }

    static func reloadSharedPersonWidgets() {
        WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfiguration.sharedPersonMacroWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfiguration.sharedPersonMacroAccessoryWidgetKind)
    }

    static func reloadAppearanceWidgets(publishingHabitFrom container: ModelContainer? = nil) {
        reloadMacroWidgets(publishingHabitFrom: container)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfiguration.sharedPersonMacroWidgetKind)
    }
}
