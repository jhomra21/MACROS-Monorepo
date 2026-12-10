import SwiftUI

enum MacroRingColorStyle {
    case standard
    case accentedWidget
    case custom(MacroRingPalette)
}

struct MacroRingSetView: View, Animatable {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    var ringDiameter: CGFloat
    var ringProgress: CGFloat
    let centerValueFontSize: CGFloat?
    let minimumLineWidth: CGFloat
    let showsGoalSubtitle: Bool
    let colorStyle: MacroRingColorStyle
    let selectedMetric: MacroMetric?
    let usesGlassEffect: Bool

    init(
        totals: NutritionSnapshot,
        goals: MacroGoalsSnapshot,
        ringDiameter: CGFloat,
        ringProgress: CGFloat = 1,
        centerValueFontSize: CGFloat?,
        minimumLineWidth: CGFloat,
        showsGoalSubtitle: Bool,
        colorStyle: MacroRingColorStyle = .standard,
        selectedMetric: MacroMetric? = nil,
        usesGlassEffect: Bool = true
    ) {
        self.totals = totals
        self.goals = goals
        self.ringDiameter = ringDiameter
        self.ringProgress = ringProgress
        self.centerValueFontSize = centerValueFontSize
        self.minimumLineWidth = minimumLineWidth
        self.showsGoalSubtitle = showsGoalSubtitle
        self.colorStyle = colorStyle
        self.selectedMetric = selectedMetric
        self.usesGlassEffect = usesGlassEffect
    }

    /// Lets the dashboard resize the rings by animating the real diameter, so layout and glass stay in step.
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(ringDiameter, ringProgress) }
        set {
            ringDiameter = newValue.first
            ringProgress = newValue.second
        }
    }

    private struct RingMetric {
        let progress: Double
        let trackColor: Color
        let gradientStartColor: Color
        let gradientEndColor: Color
    }

    private var ringLineWidth: CGFloat {
        max(minimumLineWidth, ringDiameter * 0.08)
    }

    private var ringBandOverlap: CGFloat {
        max(0.3, ringDiameter * 0.004)
    }

    private var minimumRingDiameter: CGFloat {
        max(ringLineWidth * 2, 1)
    }

    private typealias RingColors = (track: Color, start: Color, end: Color)

    private func baseColors(for metric: MacroMetric) -> RingColors {
        switch colorStyle {
        case .standard:
            standardColors(for: metric)
        case .accentedWidget:
            accentedWidgetColors(for: metric)
        case let .custom(palette):
            customColors(for: metric, palette: palette)
        }
    }

    private func standardColors(for metric: MacroMetric) -> RingColors {
        let start = MacroRingPalette.standard.color(for: metric)
        return switch metric {
        case .protein:
            (
                track: Color(red: 0.62, green: 0.75, blue: 0.93),
                start: start,
                end: Color(red: 0.40, green: 0.68, blue: 1.0)
            )
        case .carbs:
            (
                track: Color(red: 0.84, green: 0.62, blue: 0.24),
                start: start,
                end: Color(red: 1.0, green: 0.76, blue: 0.34)
            )
        case .fat:
            (
                track: Color(red: 0.84, green: 0.48, blue: 0.62),
                start: start,
                end: Color(red: 1.0, green: 0.44, blue: 0.62)
            )
        }
    }

    private func accentedWidgetColors(for metric: MacroMetric) -> RingColors {
        switch metric {
        case .protein:
            (track: .primary.opacity(0.16), start: .primary.opacity(0.55), end: .primary)
        case .carbs:
            (track: .primary.opacity(0.12), start: .primary.opacity(0.45), end: .primary.opacity(0.82))
        case .fat:
            (track: .primary.opacity(0.08), start: .primary.opacity(0.35), end: .primary.opacity(0.64))
        }
    }

    private func customColors(for metric: MacroMetric, palette: MacroRingPalette) -> RingColors {
        let color = palette.color(for: metric)
        return (
            track: color.opacity(0.45),
            start: color,
            end: color.mixed(with: .white, amount: 0.28)
        )
    }

    private func colors(for metric: MacroMetric) -> RingColors {
        guard let selectedMetric, selectedMetric != metric else {
            return baseColors(for: metric)
        }

        return (track: .secondary.opacity(0.18), start: .secondary.opacity(0.38), end: .secondary.opacity(0.62))
    }

    private var ringMetrics: [RingMetric] {
        MacroMetric.allCases.map { metric in
            let colors = colors(for: metric)
            return RingMetric(
                progress: progress(consumed: metric.value(from: totals), goal: metric.goal(from: goals))
                    * Double(ringProgress),
                trackColor: colors.track,
                gradientStartColor: colors.start,
                gradientEndColor: colors.end
            )
        }
    }

    var body: some View {
        ZStack {
            ForEach(Array(ringMetrics.enumerated()), id: \.offset) { index, metric in
                GoalProgressRing(
                    diameter: ringDiameter(at: index),
                    lineWidth: ringLineWidth,
                    progress: metric.progress,
                    trackColor: metric.trackColor,
                    gradientStartColor: metric.gradientStartColor,
                    gradientEndColor: metric.gradientEndColor,
                    usesGlassEffect: usesGlassEffect
                )
            }

            if let centerValueFontSize {
                VStack(spacing: showsGoalSubtitle ? 4 : 0) {
                    Text(totals.calories.wholeNumberForDisplay)
                        .font(.system(size: centerValueFontSize, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)

                    if showsGoalSubtitle {
                        Text("of \(goals.calorieGoal.roundedForDisplay) kcal")
                            .font(.subheadline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, ringDiameter * 0.18)
                .padding(.vertical, ringDiameter * (showsGoalSubtitle ? 0.10 : 0.06))
            }
        }
        .frame(width: ringDiameter, height: ringDiameter)
    }

    private func ringDiameter(at index: Int) -> CGFloat {
        guard index > 0 else { return max(ringDiameter, minimumRingDiameter) }

        var diameter = max(ringDiameter, minimumRingDiameter)
        for _ in 1...index {
            diameter = max(minimumRingDiameter, diameter - ((ringLineWidth * 2) - ringBandOverlap))
        }

        return diameter
    }

    private func progress(consumed: Double, goal: Double) -> Double {
        guard goal > 0 else { return 0 }
        return max(consumed / goal, 0)
    }
}

private struct GoalProgressRing: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let diameter: CGFloat
    let lineWidth: CGFloat
    let progress: Double
    let trackColor: Color
    let gradientStartColor: Color
    let gradientEndColor: Color
    let usesGlassEffect: Bool

    private var resolvedTrackColor: Color {
        colorScheme == .dark ? trackColor.opacity(0.4) : trackColor.opacity(0.45)
    }

    private var usesOverlapRenderer: Bool {
        progress >= 1.0
    }

    private var overlapFraction: Double {
        let remainder = progress.truncatingRemainder(dividingBy: 1.0)
        return (remainder == 0 && usesOverlapRenderer) ? 1.0 : remainder
    }

    private var overlapTailLength: Double {
        0.15
    }

    private func dynamicSingleLapGradient(fraction: Double) -> AngularGradient {
        let span = max(fraction, 0.001) * 360.0
        return AngularGradient(
            gradient: Gradient(colors: [gradientStartColor, gradientEndColor]),
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(span)
        )
    }

    private var style: RingProgressStyle {
        reduceTransparency ? .current : RingProgressStyle.active
    }

    var body: some View {
        if usesGlassEffect, #available(iOS 26.0, macOS 26.0, *) {
            Group {
                switch style {
                case .current:
                    progressContent
                case .nativeGlass:
                    nativeGlassProgress
                case .glassy:
                    glassyProgress
                }
            }
            .background { trackGlass }
        } else {
            ZStack {
                Circle()
                    .stroke(resolvedTrackColor, lineWidth: lineWidth)

                progressContent
            }
            .frame(width: diameter, height: diameter)
        }
    }

    @available(iOS 26.0, macOS 26.0, *)
    private var trackGlass: some View {
        // Glass on a stroked-path shape draws an edge line down the track and at each
        // seam, so glass the filled disc and cut the band out with a mask instead.
        Color.clear
            .frame(width: diameter + lineWidth, height: diameter + lineWidth)
            .glassEffect(.regular.tint(resolvedTrackColor), in: Circle())
            .mask {
                Circle()
                    .stroke(style: StrokeStyle(lineWidth: lineWidth))
                    .frame(width: diameter, height: diameter)
            }
    }

    private func arc(
        from startFraction: Double, length: Double, width: CGFloat, inset: CGFloat = 0, cap: CGLineCap = .round
    ) -> some View {
        Circle()
            .trim(from: 0, to: min(max(length, 0.0001), 1))
            .stroke(style: StrokeStyle(lineWidth: width, lineCap: cap))
            .rotationEffect(.degrees(-90 + startFraction * 360))
            .frame(width: diameter - inset * 2, height: diameter - inset * 2)
    }

    /// The lit band of the progress, as arcs to glass or mask: one lap, or the whole ring plus its head.
    private var progressArcs: [(start: Double, length: Double)] {
        guard progress > 0 else { return [] }
        guard usesOverlapRenderer else { return [(0, progress)] }
        return [(0, 1), (overlapFraction - overlapTailLength, overlapTailLength)]
    }

    // MARK: Variant A: the arc itself is Liquid Glass

    @available(iOS 26.0, macOS 26.0, *)
    private var nativeGlassProgress: some View {
        let tint = gradientStartColor.opacity(0.9)
        return ZStack {
            if progress > 0 {
                if usesOverlapRenderer {
                    glassArc(tint: tint, start: 0, length: 1)

                    Circle()
                        .fill(Color.black)
                        .frame(width: lineWidth * 0.9, height: lineWidth * 0.9)
                        .shadow(
                            color: .black.opacity(colorScheme == .dark ? 0.8 : 0.45),
                            radius: lineWidth * 0.25,
                            x: -lineWidth * 0.15,
                            y: 0
                        )
                        .offset(y: -diameter / 2)
                        .rotationEffect(.degrees(overlapFraction * 360))

                    glassArc(tint: gradientEndColor.opacity(0.9), start: overlapFraction - overlapTailLength, length: overlapTailLength)
                        .mask {
                            Circle()
                                .trim(from: 0, to: overlapTailLength)
                                .stroke(
                                    AngularGradient(
                                        gradient: Gradient(stops: [
                                            .init(color: .white.opacity(0), location: 0),
                                            .init(color: .white, location: 0.9),
                                            .init(color: .white, location: 1)
                                        ]),
                                        center: .center,
                                        startAngle: .degrees(0),
                                        endAngle: .degrees(overlapTailLength * 360)
                                    ),
                                    style: StrokeStyle(lineWidth: lineWidth * 2, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90 + (overlapFraction - overlapTailLength) * 360))
                                .frame(width: diameter, height: diameter)
                        }
                } else {
                    glassArc(tint: tint, start: 0, length: progress)
                }
            }
        }
        .frame(width: diameter, height: diameter)
    }

    /// Glass on the arc's own outline, so the lensing and rim light follow the band and its round caps.
    @available(iOS 26.0, macOS 26.0, *)
    private func glassArc(tint: Color, start: Double, length: Double) -> some View {
        let shape = ArcBand(diameter: diameter, lineWidth: lineWidth, start: start, length: length)
        return Color.clear
            .frame(width: diameter + lineWidth, height: diameter + lineWidth)
            .glassEffect(.regular.tint(tint), in: shape)
            .overlay {
                arc(from: start, length: length, width: lineWidth)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white.opacity(0.28), .clear, gradientEndColor.opacity(0.3)],
                            startPoint: .top, endPoint: .bottom)
                    )
                    .allowsHitTesting(false)
            }
    }

    // MARK: Variant B: colored stroke with glassy depth, no native glass

    private var glassyProgress: some View {
        let isDark = colorScheme == .dark
        return ZStack {
            progressContent
                .opacity(usesOverlapRenderer ? 1 : 0.92)
                .shadow(color: gradientEndColor.opacity(isDark ? 0.45 : 0.35), radius: lineWidth * 0.4)

            if progress > 0 {
                ForEach(Array(progressArcs.enumerated()), id: \.offset) { _, span in
                    glassyDepth(start: span.start, length: span.length, isDark: isDark)
                }
            }
        }
        .frame(width: diameter, height: diameter)
    }

    /// Static strokes only: a lit outer rim, a darker inner rim and a vertical sheen, all clipped to the arc.
    private func glassyDepth(start: Double, length: Double, isDark: Bool) -> some View {
        let light = LinearGradient(
            colors: [.white, .white.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)
        return ZStack {
            arc(from: start, length: length, width: lineWidth * 0.2, inset: -lineWidth * 0.32)
                .foregroundStyle(light)
                .opacity(isDark ? 0.75 : 0.9)

            arc(from: start, length: length, width: lineWidth * 0.12, inset: lineWidth * 0.44, cap: .butt)
                .foregroundStyle(Color.black.opacity(isDark ? 0.22 : 0.12))

            arc(from: start, length: length, width: lineWidth)
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white.opacity(0.3), .clear, .black.opacity(0.14)], startPoint: .top,
                        endPoint: .bottom)
                )
        }
    }

    private var progressContent: some View {
        ZStack {
            if progress > 0 {
                if usesOverlapRenderer {
                    // Exact-goal and exact-multiple states intentionally use the overlap renderer.
                    // A full lap still reads as one continuous ouroboros ring with the seam hidden.
                    Circle()
                        .stroke(
                            dynamicSingleLapGradient(fraction: 1.0),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90 + (overlapFraction * 360)))

                    Circle()
                        .fill(Color.black)
                        .frame(width: lineWidth * 0.9, height: lineWidth * 0.9)
                        .shadow(
                            color: .black.opacity(colorScheme == .dark ? 0.8 : 0.45),
                            radius: lineWidth * 0.25,
                            x: -lineWidth * 0.15,
                            y: 0
                        )
                        .offset(y: -diameter / 2)
                        .rotationEffect(.degrees(overlapFraction * 360))

                    let tailSpan = overlapTailLength * 360.0

                    Circle()
                        .trim(from: 0.0, to: overlapTailLength)
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(stops: [
                                    .init(color: gradientEndColor.opacity(0), location: 0.0),
                                    .init(color: gradientEndColor, location: 0.90),
                                    .init(color: gradientEndColor, location: 1.0)
                                ]),
                                center: .center,
                                startAngle: .degrees(0),
                                endAngle: .degrees(tailSpan)
                            ),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90 + ((overlapFraction - overlapTailLength) * 360)))
                        .mask {
                            Circle()
                                .trim(from: 0.0, to: overlapTailLength + 0.1)
                                .stroke(style: StrokeStyle(lineWidth: lineWidth * 2, lineCap: .butt))
                                .rotationEffect(.degrees(-90 + ((overlapFraction - overlapTailLength) * 360)))
                        }
                } else {
                    Circle()
                        .trim(from: 0.0, to: progress)
                        .stroke(
                            dynamicSingleLapGradient(fraction: progress),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }
            }
        }
        .frame(width: diameter, height: diameter)
    }
}

/// How the progress arc is drawn. The prototype switch is DEBUG only: `MACROS_RING_STYLE=a|b`.
enum RingProgressStyle {
    case current
    case nativeGlass
    case glassy

    static var active: RingProgressStyle {
        #if DEBUG
        switch ProcessInfo.processInfo.environment["MACROS_RING_STYLE"] {
        case "a": return .nativeGlass
        case "b": return .glassy
        default: return .current
        }
        #else
        return .current
        #endif
    }
}

/// A filled outline of a stroked arc with round caps, for glass that follows the band's own edges.
private struct ArcBand: Shape {
    let diameter: CGFloat
    let lineWidth: CGFloat
    let start: Double
    let length: Double

    func path(in rect: CGRect) -> Path {
        let ring = CGRect(
            x: rect.midX - diameter / 2, y: rect.midY - diameter / 2, width: diameter, height: diameter)
        let turn = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .rotated(by: (-90 + start * 360) * .pi / 180)
            .translatedBy(x: -rect.midX, y: -rect.midY)
        return Path(ellipseIn: ring)
            .trimmedPath(from: 0, to: min(max(length, 0.0001), 1))
            .applying(turn)
            .strokedPath(StrokeStyle(lineWidth: lineWidth, lineCap: .round))
    }
}
