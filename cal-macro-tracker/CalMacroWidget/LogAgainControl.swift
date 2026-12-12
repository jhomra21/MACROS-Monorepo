#if os(iOS)
import AppIntents
import SwiftUI
import WidgetKit

struct LogAgainControl: ControlWidget {
    static let kind = SharedAppConfiguration.logAgainControlKind

    struct Provider: ControlValueProvider {
        var previewValue: String? { "Chicken bowl" }

        func currentValue() async throws -> String? {
            WidgetHabitStorage.shared.record?.lastFoodName
        }
    }

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: Provider()) { foodName in
            ControlWidgetButton(action: OpenLogAgainIntent()) {
                Label("Log again", systemImage: "arrow.clockwise")
                Text(foodName ?? "Open Log Food")
            }
        }
        .displayName("Log Again")
        .description("Open Log Food with your most recent food.")
    }
}
#endif
