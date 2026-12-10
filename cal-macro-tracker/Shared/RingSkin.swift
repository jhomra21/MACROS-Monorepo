import SwiftUI

/// A finish for the macro rings, earned with a streak badge: the ring's own fill gets a metal or gem sheen while
/// the protein, carbs and fat colors stay in charge. Each skin shares its threshold with a `StreakBadge`.
nonisolated enum RingSkin: Int, CaseIterable, Identifiable {
    case bronze = 7
    case silver = 30
    case gold = 90
    case diamond = 180
    case supernova = 365

    var id: Int { rawValue }

    init(badge: StreakBadge) {
        self = RingSkin(rawValue: badge.days) ?? .bronze
    }

    var badge: StreakBadge { StreakBadge(rawValue: rawValue) ?? .oneWeek }

    var title: String {
        switch self {
        case .bronze: "Bronze"
        case .silver: "Silver"
        case .gold: "Gold"
        case .diamond: "Diamond"
        case .supernova: "Supernova"
        }
    }

    /// Only the two top finishes move, and only slowly; the others are still.
    var shimmerDuration: Double? {
        switch self {
        case .diamond: 20
        case .supernova: 14
        default: nil
        }
    }

    /// The skin a person has equipped, if they still have it. Badges are permanent, so `highestEarnedDays` only grows.
    static func equipped(days: Int, highestEarnedDays: Int) -> RingSkin? {
        guard days > 0, days <= highestEarnedDays else { return nil }
        return RingSkin(rawValue: days)
    }
}

/// The ring finish layer: a sheen drawn over a band of `diameter` and `lineWidth`. Callers mask it to the band
/// shape, so it is part of the ring's own fill rather than an extra element. Layout is a square of
/// `diameter + lineWidth`, matching the glass disc the Today rings cut their band from.
struct RingSkinFinish: View {
    let skin: RingSkin
    let diameter: CGFloat
    let lineWidth: CGFloat
    /// Staggers the pattern between concentric rings so they do not glint in unison.
    var seed = 0
    var animates = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isOnScreen = false
    @State private var turn = 0.0

    private var side: CGFloat { diameter + lineWidth }
    private var isShimmering: Bool {
        animates && skin.shimmerDuration != nil && isOnScreen && !reduceMotion && scenePhase == .active
    }

    var body: some View {
        let start = Double(seed) * 47
        ZStack {
            Rectangle().fill(skin.wash)
            skin.primary
                .frame(width: side, height: side)
                .rotationEffect(.degrees(start + turn * 360))
            skin.secondary
                .frame(width: side, height: side)
                .rotationEffect(.degrees(start * 0.6 - turn * 360))
            sparkles(start: start)
        }
        .frame(width: side, height: side)
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        // One GPU-side rotation animation, not a timer or frame loop: it starts only while this view is on screen, the
        // scene is active and Reduce Motion is off, and the reset below cancels it the moment any of those stops.
        .onChange(of: isShimmering, initial: true) { _, shimmering in
            if shimmering, let duration = skin.shimmerDuration {
                withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) { turn = 1 }
            } else {
                withTransaction(Transaction(animation: nil)) { turn = 0 }
            }
        }
    }

    /// Four-point glints on the band's center line. They ride the primary layer's rotation.
    private func sparkles(start: Double) -> some View {
        let spots = skin.sparkleAngles
        let radius = diameter / 2
        let size = max(lineWidth * skin.sparkleScale, 2)
        return ZStack {
            ForEach(Array(spots.enumerated()), id: \.offset) { index, angle in
                let theta = Angle.degrees(angle + Double(seed) * 53 - 90).radians
                let scale = index.isMultiple(of: 2) ? 1.0 : 0.62
                SparkleShape()
                    .fill(skin.sparkleColor)
                    .frame(width: size * scale, height: size * scale)
                    .shadow(color: skin.sparkleGlow, radius: skin.sparkleGlow == .clear ? 0 : size * 0.35)
                    .offset(x: cos(theta) * radius, y: sin(theta) * radius)
            }
        }
        .frame(width: side, height: side)
        .rotationEffect(.degrees(start * 0.6 + turn * 360))
    }
}

private struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let long = rect.width / 2
        let short = long * 0.16
        var path = Path()
        for step in 0..<8 {
            let angle = Double(step) * .pi / 4 - .pi / 2
            let radius = step.isMultiple(of: 2) ? long : short
            let point = CGPoint(x: c.x + cos(angle) * radius, y: c.y + sin(angle) * radius)
            if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Skin recipes

private extension RingSkin {
    /// A flat tint that gives each skin its hue. It stays light so the macro color keeps dominating.
    var wash: Color {
        switch self {
        case .bronze: Color(red: 0.80, green: 0.45, blue: 0.20).opacity(0.14)
        case .silver: Color(red: 0.80, green: 0.88, blue: 1.0).opacity(0.20)
        case .gold: Color(red: 1.0, green: 0.72, blue: 0.22).opacity(0.08)
        case .diamond: Color(red: 0.75, green: 0.96, blue: 1.0).opacity(0.14)
        case .supernova: Color.clear
        }
    }

    /// The main sheen: conic highlight and shadow lobes, the way light slides over a turned metal ring.
    var primary: AnyView {
        switch self {
        case .bronze:
            // Warm broad lobes with fine radial streaks on top: a brushed finish.
            AnyView(
                ZStack {
                    conic(Self.wave(cycles: 2, power: 1.6, color: Color(red: 1, green: 0.78, blue: 0.52), alpha: 0.48))
                    conic(Self.wave(cycles: 2, power: 1.6, color: .black, alpha: 0.14, shift: 0.5))
                    conic(Self.wave(cycles: 72, power: 2.5, color: Color(red: 1, green: 0.85, blue: 0.65), alpha: 0.22, samples: 4))
                    conic(Self.wave(cycles: 72, power: 2.5, color: .black, alpha: 0.14, shift: 0.5, samples: 4))
                })
        case .silver:
            // Few, narrow, hard highlights over cool shadow: polished chrome.
            AnyView(
                ZStack {
                    conic(Self.wave(cycles: 3, power: 7, color: .white, alpha: 0.9))
                    conic(Self.wave(cycles: 3, power: 1.6, color: Color(red: 0.08, green: 0.14, blue: 0.28), alpha: 0.24, shift: 0.5))
                })
        case .gold:
            AnyView(
                ZStack {
                    conic(Self.wave(cycles: 2, power: 3, color: Color(red: 1, green: 0.96, blue: 0.80), alpha: 0.6))
                    conic(Self.wave(cycles: 2, power: 1.4, color: .black, alpha: 0.12, shift: 0.5))
                })
        case .diamond:
            AnyView(conic(Self.facets(count: 24)))
        case .supernova:
            AnyView(
                conic(
                    Gradient(
                        colors: [
                            Color(red: 0.55, green: 0.30, blue: 1.0), Color(red: 1.0, green: 0.35, blue: 0.80),
                            Color(red: 1.0, green: 0.82, blue: 0.45), Color(red: 0.25, green: 0.90, blue: 1.0),
                            Color(red: 0.55, green: 0.30, blue: 1.0)
                        ].map { $0.opacity(0.34) })))
        }
    }

    /// A second conic layer, turned the other way on the shimmering skins so the glints cross.
    var secondary: AnyView {
        switch self {
        case .diamond:
            AnyView(conic(Self.wave(cycles: 5, power: 9, color: .white, alpha: 0.75)))
        case .supernova:
            AnyView(conic(Self.wave(cycles: 3, power: 5, color: .white, alpha: 0.4)))
        default:
            AnyView(Color.clear)
        }
    }

    var sparkleAngles: [Double] {
        switch self {
        case .bronze, .silver: []
        case .gold: [40, 165, 290]
        case .diamond: [20, 110, 200, 290]
        case .supernova: [15, 95, 175, 255, 330]
        }
    }

    var sparkleScale: CGFloat {
        switch self {
        case .gold: 0.75
        case .diamond: 0.85
        default: 0.95
        }
    }

    var sparkleColor: Color {
        switch self {
        case .gold: Color(red: 1, green: 0.97, blue: 0.80).opacity(0.95)
        case .diamond: Color.white.opacity(0.95)
        case .supernova: Color.white
        default: .clear
        }
    }

    var sparkleGlow: Color {
        switch self {
        case .diamond: Color(red: 0.6, green: 0.9, blue: 1).opacity(0.9)
        case .supernova: Color(red: 0.85, green: 0.6, blue: 1).opacity(0.95)
        default: .clear
        }
    }

    func conic(_ stops: [Gradient.Stop]) -> some View {
        conic(Gradient(stops: stops))
    }

    func conic(_ gradient: Gradient) -> some View {
        AngularGradient(gradient: gradient, center: .center)
    }

    /// `cycles` seamless bumps of `color`, sharper as `power` grows. Transparent between bumps.
    static func wave(
        cycles: Int, power: Double, color: Color, alpha: Double, shift: Double = 0, samples: Int = 16
    ) -> [Gradient.Stop] {
        let count = cycles * samples
        return (0...count).map { step in
            let t = Double(step) / Double(count)
            let level = (1 + cos(2 * .pi * (Double(cycles) * t - shift))) / 2
            return .init(color: color.opacity(alpha * pow(level, power)), location: t)
        }
    }

    /// Hard-edged wedges of ice and shadow, so the band reads as cut facets.
    static func facets(count: Int) -> [Gradient.Stop] {
        let tones: [Color] = [
            Color.white.opacity(0.58), Color(red: 0.55, green: 0.85, blue: 1).opacity(0.10),
            Color(red: 0.80, green: 0.98, blue: 1).opacity(0.42), Color(red: 0.45, green: 0.55, blue: 1).opacity(0.14),
            Color(red: 0.95, green: 0.88, blue: 1).opacity(0.46), Color.clear
        ]
        var stops: [Gradient.Stop] = []
        for index in 0..<count {
            let tone = tones[(index * 5 + index / 3) % tones.count]
            stops.append(.init(color: tone, location: Double(index) / Double(count)))
            stops.append(.init(color: tone, location: Double(index + 1) / Double(count) - 0.0001))
        }
        stops.append(.init(color: stops[0].color, location: 1))
        return stops
    }
}
