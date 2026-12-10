import SwiftUI

/// A badge drawn in the app's ring style: one to three concentric rings around the day count.
/// Earned badges draw `progress` of each ring in their tier's material (see `BadgeMaterial`); locked badges draw
/// tertiary rings, with the macro colors only for progress toward them.
/// Diamond and Supernova catch a slow moving shine only when `animatesShine` is set, so widgets and share images stay still.
struct StreakMedallionView: View {
    let badge: StreakBadge
    let palette: MacroRingPalette
    var isEarned = true
    var progress: Double = 1
    var lockedProgress: Double = 0
    var accessibilityLabel: String? = nil
    var diameter: CGFloat = 72
    var animatesShine = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @State private var isOnScreen = false
    @State private var shineAngle = 0.0

    private var lineWidth: CGFloat { max(3, diameter * 0.08) }
    private var ringStep: CGFloat { lineWidth * 2 - max(0.3, diameter * 0.004) }
    private var innerDiameter: CGFloat { ringDiameter(at: badge.ringCount - 1) - lineWidth }
    private var material: BadgeMaterial { BadgeMaterial(badge: badge) }
    private var isShining: Bool {
        isEarned && animatesShine && material.shineDuration != nil && isOnScreen && !reduceMotion && scenePhase == .active
    }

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
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        // A repeatForever animation never ends on its own, so it runs only while the badge is visible and motion is
        // allowed; leaving either state replaces it with an instant reset.
        .task(id: isShining) {
            if isShining, let duration = material.shineDuration {
                withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) { shineAngle = 360 }
            } else {
                withAnimation(nil) { shineAngle = 0 }
            }
        }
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
        if isEarned {
            materialRing(size: size, showsGlints: index == 0)
        } else if lockedProgress > 0 {
            let color = palette.color(for: MacroMetric.allCases[index])
            ZStack {
                Circle().stroke(color.opacity(0.08), lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: min(max(lockedProgress, 0), 1))
                    .stroke(
                        AngularGradient(colors: [color, color.mixed(with: .white, amount: 0.28), color], center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: size, height: size)
        } else {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)
                .frame(width: size, height: size)
        }
    }

    /// One metal band: reflections, a top-left bevel, hairline edges (light outside, dark inside) and the optional shine,
    /// all cut to the band's arc so a partly drawn ring keeps its material.
    private func materialRing(size: CGFloat, showsGlints: Bool) -> some View {
        let side = size + lineWidth
        let hairline = max(0.6, diameter * 0.014)
        let arc = Circle()
            .trim(from: 0, to: min(max(progress, 0), 1))
            .stroke(style: StrokeStyle(lineWidth: lineWidth, lineCap: progress >= 1 ? .butt : .round))
            .rotationEffect(.degrees(-90))
            .frame(width: size, height: size)
        return ZStack {
            Rectangle().fill(AngularGradient(stops: material.reflections, center: .center, angle: .degrees(-90)))
            Rectangle().fill(
                LinearGradient(
                    colors: [.white.opacity(0.28), .clear, .black.opacity(0.22)], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            Circle().strokeBorder(
                LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: hairline
            )
            .frame(width: side, height: side)
            Circle().strokeBorder(material.edgeShade, lineWidth: hairline)
                .frame(width: size - lineWidth, height: size - lineWidth)
            if isShining {
                Rectangle()
                    .fill(
                        AngularGradient(
                            stops: [
                                .init(color: .clear, location: 0), .init(color: .clear, location: 0.86),
                                .init(color: .white.opacity(0.85), location: 0.93), .init(color: .clear, location: 1)
                            ], center: .center)
                    )
                    .rotationEffect(.degrees(shineAngle))
                    .blendMode(.plusLighter)
            }
        }
        .frame(width: side, height: side)
        .mask(arc)
        .shadow(
            color: material.halo(in: colorScheme), radius: diameter * material.haloRadius(in: colorScheme),
            y: material == .supernova ? 0 : diameter * 0.01
        )
        .overlay { if showsGlints && material == .supernova && diameter >= 48 { glints(radius: size / 2) } }
        .frame(width: size, height: size)
    }

    /// Two tiny stars on the outer ring of the top tier; fixed, so they never read as noise.
    private func glints(radius: CGFloat) -> some View {
        ZStack {
            ForEach([(-50.0, 1.0), (140.0, 0.7)], id: \.0) { angle, scale in
                StarGlint()
                    .fill(.white)
                    .frame(width: lineWidth * 1.9 * scale, height: lineWidth * 1.9 * scale)
                    .shadow(color: .white, radius: 1.5)
                    .offset(x: radius * CGFloat(cos(angle * .pi / 180)), y: radius * CGFloat(sin(angle * .pi / 180)))
            }
        }
    }
}

private struct StarGlint: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let waist = r * 0.14
        var path = Path()
        path.move(to: CGPoint(x: c.x, y: c.y - r))
        path.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + waist, y: c.y - waist))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + waist, y: c.y + waist))
        path.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - waist, y: c.y + waist))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - waist, y: c.y - waist))
        return path
    }
}
