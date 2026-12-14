import CoreMotion
import Observation
import SwiftUI

enum OnboardingHeroPalette {
    /// The same background the question pages use, so a push between them does not change color.
    static var base: Color { PlatformColors.groupedBackground }
    /// The primary label at 70 percent. The system secondary label is only about 3.3:1 on the light background, so it
    /// would miss 4.5:1; this stays above it in both appearances over the mesh.
    static let secondaryText = Color.primary.opacity(0.7)
}

enum OnboardingHeroMetrics {
    /// The rings are artwork, not text: they stay put as text grows and shrink at accessibility sizes so the title and
    /// the first lines of text keep their room.
    static func ringDiameter(regular: CGFloat, for size: DynamicTypeSize) -> CGFloat {
        size.isAccessibilitySize ? regular * 0.65 : regular
    }
}

/// Start times for the hero entrance, in seconds after the rings begin to fill. Each piece takes 0.28 s, so the whole
/// sequence ends about 0.6 s after it starts.
enum OnboardingArrivalDelay {
    static let title = 0.18
    static let subtitle = 0.26
    static let footer = 0.34
}

private struct OnboardingArrival: ViewModifier {
    let arrived: Bool
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(arrived ? 1 : 0)
            .offset(y: arrived || reduceMotion ? 0 : 10)
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.2) : .timingCurve(0.23, 1, 0.32, 1, duration: 0.28).delay(delay),
                value: arrived)
    }
}

extension View {
    /// Fades in with a short rise at `delay` once `arrived` turns true. Under Reduce Motion it is a short fade with no
    /// rise and no delay.
    func onboardingArrival(_ arrived: Bool, delay: Double) -> some View {
        modifier(OnboardingArrival(arrived: arrived, delay: delay))
    }
}

extension View {
    /// Hero look for the welcome, reveal and finish pages. It follows the system appearance.
    func onboardingHeroStyle() -> some View {
        background { OnboardingHeroBackground() }
    }
}

/// A slowly drifting soft wash of the macro colors on the grouped background. The center, where the text sits, is
/// calmer than the edges.
struct OnboardingHeroBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    private var colors: [Color] {
        let base = OnboardingHeroPalette.base
        let protein = MacroMetric.protein.accentColor
        let carbs = MacroMetric.carbs.accentColor
        let fat = MacroMetric.fat.accentColor
        let edge = colorScheme == .dark ? 0.15 : 0.11
        let center = colorScheme == .dark ? 0.07 : 0.05
        return [
            base, protein.opacity(edge), base,
            carbs.opacity(edge), fat.opacity(center), protein.opacity(edge),
            base, carbs.opacity(edge), fat.opacity(edge)
        ]
    }

    var body: some View {
        ZStack {
            OnboardingHeroPalette.base
            // A 30 fps loop is justified here: it only runs on the three hero pages (welcome, reveal, finish), it is
            // paused under Reduce Motion, and TimelineView stops it as soon as the page leaves the screen.
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
                MeshGradient(
                    width: 3,
                    height: 3,
                    points: Self.points(at: timeline.date.timeIntervalSinceReferenceDate),
                    colors: colors
                )
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// Corners stay put and edge points slide along their edge, so the mesh always covers the screen.
    private static func points(at time: TimeInterval) -> [SIMD2<Float>] {
        let phase = Float(time * 0.35)
        return [
            SIMD2(0, 0), SIMD2(0.5 + 0.12 * sin(phase), 0), SIMD2(1, 0),
            SIMD2(0, 0.5 + 0.12 * cos(phase * 1.3)),
            SIMD2(0.5 + 0.18 * sin(phase * 0.9), 0.5 + 0.18 * cos(phase)),
            SIMD2(1, 0.5 + 0.12 * sin(phase * 1.1)),
            SIMD2(0, 1), SIMD2(0.5 + 0.12 * cos(phase * 0.8), 1), SIMD2(1, 1)
        ]
    }
}

/// Phone tilt from device motion, as degrees away from how the phone was held when updates began.
@MainActor
@Observable
final class OnboardingTiltModel {
    static let maxDegrees = 15.0

    private(set) var pitchDegrees = 0.0
    private(set) var rollDegrees = 0.0

    @ObservationIgnored private var manager: CMMotionManager?
    @ObservationIgnored private var baseline: (pitch: Double, roll: Double)?

    func start() {
        guard manager == nil else { return }
        let manager = CMMotionManager()
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        self.manager = manager
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let pitch = motion.attitude.pitch
            let roll = motion.attitude.roll
            MainActor.assumeIsolated { self?.apply(pitch: pitch, roll: roll) }
        }
    }

    func stop() {
        manager?.stopDeviceMotionUpdates()
        manager = nil
        baseline = nil
        pitchDegrees = 0
        rollDegrees = 0
    }

    private func apply(pitch: Double, roll: Double) {
        guard manager != nil else { return }
        let origin = baseline ?? (pitch: pitch, roll: roll)
        baseline = origin
        let limit = Self.maxDegrees
        let targetPitch = min(max((pitch - origin.pitch) * 180 / .pi, -limit), limit)
        let targetRoll = min(max((roll - origin.roll) * 180 / .pi, -limit), limit)
        pitchDegrees += (targetPitch - pitchDegrees) * 0.3
        rollDegrees += (targetRoll - rollDegrees) * 0.3
    }
}

/// Tilts its content in 3D as one flat object, with a single rotation around a fixed slight angle plus the phone's tilt.
/// Reads the model here so only this modifier re-renders at 30 Hz.
private struct OnboardingTiltEffect: ViewModifier {
    let tilt: OnboardingTiltModel

    private static let restingPitch = 7.0
    private static let restingRoll = -7.0

    func body(content: Content) -> some View {
        // Pitch turns about the x axis and roll about the y axis; together they are one rotation about their combined axis.
        let pitch = Self.restingPitch + tilt.pitchDegrees
        let roll = Self.restingRoll + tilt.rollDegrees
        let magnitude = hypot(pitch, roll)
        let angle = min(magnitude, OnboardingTiltModel.maxDegrees)
        let axis: (x: CGFloat, y: CGFloat, z: CGFloat) =
            magnitude > 0 ? (x: pitch / magnitude, y: roll / magnitude, z: 0) : (x: 1, y: 0, z: 0)
        content
            .rotation3DEffect(.degrees(angle), axis: axis, perspective: 0.6)
    }
}

/// A soft blurred glow that moves against the tilt, so it reads as sitting behind the rings.
private struct OnboardingRingGlow: View {
    let tilt: OnboardingTiltModel
    let diameter: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Circle()
            .fill(
                AngularGradient(
                    colors: MacroMetric.allCases.map(\.accentColor) + [MacroMetric.protein.accentColor],
                    center: .center)
            )
            .frame(width: diameter * 0.9, height: diameter * 0.9)
            .blur(radius: diameter * 0.2)
            .opacity(colorScheme == .dark ? 0.5 : 0.22)
            .offset(x: -tilt.rollDegrees * 2.5, y: tilt.pitchDegrees * 2.5)
    }
}

/// The macro rings on a hero page: tilting in 3D with the phone, with a glow behind them.
struct OnboardingHeroRings: View {
    let totals: NutritionSnapshot
    let goals: MacroGoalsSnapshot
    let diameter: CGFloat
    var progress: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tilt = OnboardingTiltModel()

    var body: some View {
        ZStack {
            OnboardingRingGlow(tilt: tilt, diameter: diameter)
            // The app's own ring set, unchanged, tilted as a single unit.
            MacroRingSetView(
                totals: totals,
                goals: goals,
                ringDiameter: diameter,
                ringProgress: progress,
                centerValueFontSize: nil,
                minimumLineWidth: 10,
                showsGoalSubtitle: false
            )
            .modifier(OnboardingTiltEffect(tilt: tilt))
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
        .onAppear {
            if !reduceMotion { tilt.start() }
        }
        .onDisappear { tilt.stop() }
    }
}

/// One short burst in the macro colors. It runs for about 1.5 seconds, then the timeline is removed.
struct OnboardingConfetti: View {
    private struct Particle {
        let angle: Double
        let speed: Double
        let spin: Double
        let phase: Double
        let size: CGSize
        let color: Color
    }

    private static let duration = 1.5
    private static let gravity = 900.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var particles = OnboardingConfetti.makeParticles()
    @State private var startDate = Date.now
    @State private var isRunning = true

    var body: some View {
        Group {
            if isRunning && !reduceMotion {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        draw(in: &context, size: size, elapsed: timeline.date.timeIntervalSince(startDate))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            try? await Task.sleep(for: .seconds(Self.duration + 0.1))
            isRunning = false
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, elapsed: TimeInterval) {
        let time = max(0, elapsed)
        let opacity = min(1, max(0, (Self.duration - time) / 0.4))
        guard opacity > 0 else { return }
        let origin = CGPoint(x: size.width / 2, y: size.height * 0.4)
        for particle in particles {
            let x = origin.x + cos(particle.angle) * particle.speed * time
            let y = origin.y + sin(particle.angle) * particle.speed * time + 0.5 * Self.gravity * time * time
            var layer = context
            layer.opacity = opacity
            layer.translateBy(x: x, y: y)
            layer.rotate(by: .radians(particle.phase + particle.spin * time))
            let rect = CGRect(
                x: -particle.size.width / 2, y: -particle.size.height / 2,
                width: particle.size.width, height: particle.size.height)
            layer.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(particle.color))
        }
    }

    private static func makeParticles() -> [Particle] {
        let colors = MacroMetric.allCases.map(\.accentColor)
        return (0..<60).map { index in
            Particle(
                angle: Double.random(in: (-Double.pi * 0.95)...(-Double.pi * 0.05)),
                speed: Double.random(in: 260...620),
                spin: Double.random(in: -8...8),
                phase: Double.random(in: 0...(2 * Double.pi)),
                size: CGSize(width: Double.random(in: 6...10), height: Double.random(in: 10...16)),
                color: colors[index % colors.count]
            )
        }
    }
}
