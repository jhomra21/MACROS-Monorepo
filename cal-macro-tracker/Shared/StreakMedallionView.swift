import SwiftUI

/// A badge drawn in the app's ring style: one to three concentric rings in the macro ring colors around the day count.
/// Earned badges draw `progress` of each ring in their tier's ring skin; locked badges draw tertiary rings and no color.
/// The skin shimmers only when `animatesSkin` is set, so widgets and rendered images stay still.
struct StreakMedallionView: View {
    let badge: StreakBadge
    let palette: MacroRingPalette
    var isEarned = true
    var progress: Double = 1
    var lockedProgress: Double = 0
    var accessibilityLabel: String? = nil
    var diameter: CGFloat = 72
    var animatesSkin = false

    private var lineWidth: CGFloat { max(3, diameter * 0.08) }
    private var ringStep: CGFloat { lineWidth * 2 - max(0.3, diameter * 0.004) }
    private var innerDiameter: CGFloat { ringDiameter(at: badge.ringCount - 1) - lineWidth }

    var body: some View {
        ZStack {
            ForEach(0..<badge.ringCount, id: \.self) { index in
                ring(at: index)
            }
            Text("\(badge.days)")
                .font(.system(size: innerDiameter * 0.5, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(isEarned ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                .frame(width: innerDiameter)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel ?? "\(badge.title), \(badge.days) days")
        .accessibilityValue(isEarned ? "Earned" : "Locked")
    }

    private func ringDiameter(at index: Int) -> CGFloat {
        max(lineWidth * 2, diameter - lineWidth - ringStep * CGFloat(index))
    }

    @ViewBuilder
    private func ring(at index: Int) -> some View {
        let size = ringDiameter(at: index)
        if isEarned || lockedProgress > 0 {
            let color = palette.color(for: MacroMetric.allCases[index])
            let ringProgress = isEarned ? progress : min(max(lockedProgress, 0), 1)
            let arc = Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(
                    AngularGradient(colors: [color, color.mixed(with: .white, amount: 0.28), color], center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            ZStack {
                Circle().stroke(color.opacity(isEarned ? 0.22 : 0.08), lineWidth: lineWidth)
                arc
                if isEarned {
                    RingSkinFinish(
                        skin: RingSkin(badge: badge), diameter: size, lineWidth: lineWidth, seed: index, animates: animatesSkin
                    )
                    .frame(width: size, height: size)
                    .mask {
                        Circle()
                            .trim(from: 0, to: ringProgress)
                            .stroke(style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                }
            }
            .frame(width: size, height: size)
        } else {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)
                .frame(width: size, height: size)
        }
    }
}
