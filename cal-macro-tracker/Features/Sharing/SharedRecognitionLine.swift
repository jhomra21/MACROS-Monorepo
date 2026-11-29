import SwiftUI

/// A person's chosen badge and streak, as one accessibility element ("30-day badge, 34-day streak").
/// Reuses the streak medallion at a small size; a streak without a badge gets a flame instead.
struct SharedRecognitionLine: View {
    let recognition: SharedRecognition
    let today: String
    var isProminent = false

    @ScaledMetric(relativeTo: .footnote) private var rowDiameter: CGFloat = 36
    @ScaledMetric(relativeTo: .headline) private var prominentDiameter: CGFloat = 56

    private var diameter: CGFloat { min(isProminent ? prominentDiameter : rowDiameter, isProminent ? 84 : 52) }

    var body: some View {
        HStack(spacing: 10) {
            if let badge = recognition.badge {
                StreakPaletteReader { palette in
                    StreakMedallionView(badge: badge, palette: palette, diameter: diameter)
                }
                .accessibilityHidden(true)
            } else {
                Image(systemName: "flame.fill")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                if let streak = recognition.streakText(today: today) {
                    Text(streak)
                        .font(isProminent ? .headline : .footnote)
                        .foregroundStyle(isProminent ? .primary : .secondary)
                    if isProminent, let badge = recognition.badge {
                        Text("\(badge.title) badge")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } else if let badge = recognition.badge {
                    Text("\(badge.title) badge")
                        .font(isProminent ? .headline : .footnote)
                        .foregroundStyle(isProminent ? .primary : .secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(recognition.accessibilityLabel(today: today))
    }
}
