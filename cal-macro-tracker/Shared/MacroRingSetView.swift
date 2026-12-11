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
    var middleRingProgress: CGFloat
    var innerRingProgress: CGFloat
    let centerValueFontSize: CGFloat?
    let minimumLineWidth: CGFloat
    let showsGoalSubtitle: Bool
    let colorStyle: MacroRingColorStyle
    let selectedMetric: MacroMetric?
    let usesGlassEffect: Bool
    let showsRemaining: Bool

    init(
        totals: NutritionSnapshot,
        goals: MacroGoalsSnapshot,
        ringDiameter: CGFloat,
        ringProgress: CGFloat = 1,
        middleRingProgress: CGFloat? = nil,
        innerRingProgress: CGFloat? = nil,
        centerValueFontSize: CGFloat?,
        minimumLineWidth: CGFloat,
        showsGoalSubtitle: Bool,
        colorStyle: MacroRingColorStyle = .standard,
        selectedMetric: MacroMetric? = nil,
        usesGlassEffect: Bool = true,
        showsRemaining: Bool = false
    ) {
        self.totals = totals
        self.goals = goals
        self.ringDiameter = ringDiameter
        self.ringProgress = ringProgress
        self.middleRingProgress = middleRingProgress ?? ringProgress
        self.innerRingProgress = innerRingProgress ?? ringProgress
        self.centerValueFontSize = centerValueFontSize
        self.minimumLineWidth = minimumLineWidth
        self.showsGoalSubtitle = showsGoalSubtitle
        self.colorStyle = colorStyle
        self.selectedMetric = selectedMetric
        self.usesGlassEffect = usesGlassEffect
        self.showsRemaining = showsRemaining
    }

    /// Lets the dashboard resize the rings by animating the real diameter, so layout and glass stay in step.
    /// The middle and inner rings follow the outer ring's progress unless the caller staggers them.
    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get {
            AnimatablePair(
                AnimatablePair(ringDiameter, ringProgress),
                AnimatablePair(middleRingProgress, innerRingProgress))
        }
        set {
            ringDiameter = newValue.first.first
            ringProgress = newValue.first.second
            middleRingProgress = newValue.second.first
            innerRingProgress = newValue.second.second
        }
    }

    private func fillProgress(at index: Int) -> CGFloat {
        switch index {
        case 0: ringProgress
        case 1: middleRingProgress
        default: innerRingProgress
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
        MacroMetric.allCases.enumerated().map { index, metric in
            let colors = colors(for: metric)
            return RingMetric(
                progress: progress(consumed: metric.value(from: totals), goal: metric.goal(from: goals))
                    * Double(fillProgress(at: index)),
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
                    Text(showsRemaining ? remaining.valueText : totals.calories.wholeNumberForDisplay)
                        .font(.system(size: centerValueFontSize, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)

                    if showsGoalSubtitle {
                        Text(showsRemaining ? remaining.captionText : "of \(goals.calorieGoal.roundedForDisplay) kcal")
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

    private var remaining: CalorieRemaining {
        CalorieRemaining(calories: totals.calories, goal: goals.calorieGoal)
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

    /// Half a line width as a fraction of a lap: how far a round cap reaches along the ring.
    private var capLaps: Double {
        lineWidth / (2 * .pi * diameter)
    }

    /// 0 until the head is four cap widths short of 100%, 1 once `capWidths` cap widths further on. Everything that
    /// changes when the head meets the start cap follows this, so no frame jumps as the lap closes.
    private func crossoverRamp(over capWidths: Double) -> Double {
        let onset = 1 - 4 * capLaps
        return Self.headRamp(progress - onset, over: capWidths * capLaps)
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

    private static let trackTintOpacity = 0.25

    var body: some View {
        if usesGlassEffect, #available(iOS 26.0, macOS 26.0, *) {
            ZStack {
                glassBand(tint: trackColor.opacity(Self.trackTintOpacity), start: 0, length: 1)
                glassProgress
            }
            .frame(width: diameter, height: diameter)
        } else {
            ZStack {
                Circle()
                    .stroke(resolvedTrackColor, lineWidth: lineWidth)

                progressContent
            }
            .frame(width: diameter, height: diameter)
        }
    }

    /// Past 100% the full lap stays glass and the head of the new lap lies on top of it, like Activity rings.
    @available(iOS 26.0, macOS 26.0, *)
    @ViewBuilder
    private var glassProgress: some View {
        if progress > 0 {
            glassBand(tint: gradientStartColor, start: 0, length: min(progress, 1))
            if crossoverRamp(over: 4) > 0 {
                glassHead
            }
        }
    }

    /// The end-tinted head of the second lap. Its tail fades in through an angular mask, so no start cap or edge shows
    /// and the only visible cap is the head at the current value. The head fades in over the last four cap widths
    /// before 100%, so the end tint and shadow are already complete when the head lies over the start cap and
    /// crossing the goal does not pop anything onto a ring that was a single color.
    @available(iOS 26.0, macOS 26.0, *)
    private var glassHead: some View {
        let tail = overlapFraction - overlapTailLength
        let capOverhang = lineWidth / diameter / (2 * .pi)
        let fadeSpan = overlapTailLength + 2 * capOverhang
        // The band's own round tail cap keeps a faint glass rim, so the band starts three cap widths before the
        // visible fade and the mask is exactly 0 over that stretch. The mask must begin before the cap: an angular
        // gradient wraps to its last (opaque) stop behind its start.
        let bandLead = 3 * capOverhang
        let maskLead = bandLead + capOverhang
        let ease = [0.0, 0.1, 0.25, 0.45, 0.65, 0.85, 1.0]
        let fade = Gradient(
            stops: [.init(color: .black.opacity(0), location: 0)]
                + ease.map { step in
                    .init(
                        color: .black.opacity(step * step * (3 - 2 * step)),
                        location: maskLead + fadeSpan * 0.85 * step)
                } + [.init(color: .black, location: 1)])
        return ZStack {
            headShadow
                .opacity(crossoverRamp(over: 3))
            glassBand(tint: gradientEndColor, start: tail - bandLead, length: overlapTailLength + bandLead)
                .mask {
                    AngularGradient(
                        gradient: fade, center: .center,
                        angle: .degrees(-90 + (tail - capOverhang - maskLead) * 360))
                }
                .opacity(crossoverRamp(over: 2))
        }
    }

    private static func headRamp(_ lapsPastGoal: Double, over span: Double) -> Double {
        min(1, max(0, lapsPastGoal / span))
    }

    /// The soft shadow the head casts onto the ring beneath it, ahead of the cap where no glass covers it. Apple's
    /// Activity rings do the same; it is the only thing drawn besides glass.
    private var headShadow: some View {
        let shadowSize = lineWidth * 0.9
        return Circle()
            .fill(Color.black.opacity(colorScheme == .dark ? 0.55 : 0.3))
            .frame(width: shadowSize, height: shadowSize)
            .offset(x: lineWidth * 0.3, y: -diameter / 2)
            .rotationEffect(.degrees(overlapFraction * 360))
            .blur(radius: lineWidth * 0.2)
            .frame(width: diameter + lineWidth, height: diameter + lineWidth)
            .mask { ArcBand(diameter: diameter, lineWidth: lineWidth, start: 0, length: 1) }
    }

    /// Glass on the filled disc, cut to the band by a mask. Glass on the band's own thin outline shades inward
    /// from both edges, and the two shadings meet in a visible line down the middle of the band.
    @available(iOS 26.0, macOS 26.0, *)
    private func glassBand(tint: Color, start: Double, length: Double) -> some View {
        Color.clear
            .frame(width: diameter + lineWidth, height: diameter + lineWidth)
            .glassEffect(.regular.tint(tint), in: Circle())
            .mask {
                ArcBand(diameter: diameter, lineWidth: lineWidth, start: start, length: length)
            }
    }

    private var progressContent: some View {
        ZStack {
            if progress > 0 {
                if usesOverlapRenderer {
                    // Exact-goal and exact-multiple states intentionally use the overlap renderer.
                    // The gradient is anchored at the head, so its seam always lies under the head cap.
                    Circle()
                        .stroke(
                            dynamicSingleLapGradient(fraction: 1.0),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90 + (overlapFraction * 360)))

                    headShadowDisc
                    overlapTail
                } else {
                    Circle()
                        .trim(from: 0.0, to: progress)
                        .stroke(
                            dynamicSingleLapGradient(fraction: progress),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))

                    if crossoverRamp(over: 4) > 0 {
                        closingHead
                    }
                }
            }
        }
        .frame(width: diameter, height: diameter)
    }

    /// The last stretch before 100%. The stroke's own head cap would be painted by the start of the gradient once
    /// it passes 12 o'clock, so the start cap and the head are drawn as discs instead: the head lies on top of the
    /// start cap with its shadow, and the tail and shadow fade in so the overlap renderer takes over unseen. The cap
    /// discs stay fully opaque and coincide with the stroke's own caps: a translucent disc would show the shadow disc
    /// beneath it as a ghost circle.
    private var closingHead: some View {
        ZStack {
            capDisc(color: gradientStartColor, angle: 0)
            headShadowDisc
                .opacity(crossoverRamp(over: 3) * crossoverRamp(over: 3))
            overlapTail
                .opacity(crossoverRamp(over: 2))
            capDisc(color: gradientEndColor, angle: progress)
        }
    }

    private func capDisc(color: Color, angle: Double) -> some View {
        Circle()
            .fill(color)
            .frame(width: lineWidth, height: lineWidth)
            .offset(y: -diameter / 2)
            .rotationEffect(.degrees(angle * 360))
    }

    /// The cap's shadow, cast onto what lies ahead of the head. The head or its tail cap covers the disc itself. Only
    /// the half ahead of the cap's center is kept, and only within the band: the half behind would draw its round soft
    /// edge on the filled stroke behind the head as a faint circle.
    private var headShadowDisc: some View {
        Circle()
            .fill(Color.black)
            .frame(width: lineWidth * 0.9, height: lineWidth * 0.9)
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.8 : 0.45),
                radius: lineWidth * 0.25,
                x: lineWidth * 0.15,
                y: 0
            )
            .frame(width: lineWidth * 3, height: lineWidth * 3)
            .mask(alignment: .trailing) {
                Rectangle().frame(width: lineWidth * 1.5, height: lineWidth * 3)
            }
            .offset(y: -diameter / 2)
            .rotationEffect(.degrees(overlapFraction * 360))
            .frame(width: diameter + lineWidth, height: diameter + lineWidth)
            .mask { ArcBand(diameter: diameter, lineWidth: lineWidth, start: 0, length: 1) }
            .frame(width: diameter, height: diameter)
    }

    private var overlapTail: some View {
        let tailSpan = overlapTailLength * 360.0
        return Circle()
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
    }
}

/// A filled outline of a stroked arc with round caps, used to cut the band out of the glass disc.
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
