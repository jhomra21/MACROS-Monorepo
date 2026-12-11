import SwiftUI

/// The streak line under the rings. It starts on day 2: day 1 already has its own card, and "1-day streak" reads flat.
struct LoggingStreakLine: View {
    let summary: LoggingStreakSummary
    let earnedBadges: [StreakBadge]
    let onOpenInsights: () -> Void

    var body: some View {
        if summary.current > 1 {
            Button(action: onOpenInsights) {
                HStack(spacing: 4) {
                    if !earnedBadges.isEmpty {
                        Image(systemName: "rosette")
                            .symbolRenderingMode(.hierarchical)
                            .accessibilityHidden(true)
                    }
                    Text("\(summary.current)-day logging streak")
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .center)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(summary.current)-day logging streak. Open Insights.")
        }
    }
}
