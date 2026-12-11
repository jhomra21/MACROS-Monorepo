#if os(iOS)
import AppIntents
import SwiftUI
import WidgetKit

/// Opens Log Food for the user's most recent food at its last confirmed amount. The extension never writes the log:
/// logging also writes Health, syncs sharing and reloads widgets from the app, so the app keeps that path and the user
/// confirms the amount on the review screen.
struct OpenLogAgainIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Again"
    static let description = IntentDescription("Opens Log Food with your most recent food.")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult & OpensIntent {
        .result(opensIntent: OpenURLIntent(AppOpenRequest.logAgain.url))
    }
}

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
