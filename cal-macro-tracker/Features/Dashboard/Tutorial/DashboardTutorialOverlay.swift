import SwiftUI

/// A rounded rectangle, animatable through one value so the cutout can move between targets.
struct Spotlight: Equatable {
    var rect: CGRect
    var radius: CGFloat

    static func collapsed(at point: CGPoint) -> Spotlight {
        Spotlight(rect: CGRect(origin: point, size: .zero), radius: 0)
    }
}

struct SpotlightShape: Shape {
    var spotlight: Spotlight
    /// Fills everything except the cutout (with an even-odd fill); the rect is oversized so a blurred mask does not fade at the screen edges.
    var isInverted = false

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<AnimatablePair<CGFloat, CGFloat>, CGFloat>>
    {
        get {
            .init(
                .init(spotlight.rect.origin.x, spotlight.rect.origin.y),
                .init(.init(spotlight.rect.width, spotlight.rect.height), spotlight.radius))
        }
        set {
            spotlight = Spotlight(
                rect: CGRect(
                    x: newValue.first.first, y: newValue.first.second,
                    width: newValue.second.first.first, height: newValue.second.first.second),
                radius: newValue.second.second)
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = isInverted ? Path(rect.insetBy(dx: -40, dy: -40)) : Path()
        path.addRoundedRect(
            in: spotlight.rect, cornerSize: CGSize(width: spotlight.radius, height: spotlight.radius), style: .continuous)
        return path
    }
}

struct DashboardTutorialOverlay: View {
    @Environment(DashboardTutorial.self) private var tutorial
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let step: DashboardTutorial.Step
    /// Global position of this overlay's top-left corner; tutorial frames are global.
    let origin: CGPoint
    let size: CGSize
    let safeAreaInsets: EdgeInsets
    /// False while a sheet or pushed screen covers Today. The overlay stays alive and fades, so coming back shows the
    /// spotlight already in place instead of replaying the intro.
    let isPresented: Bool
    var onSkip: () -> Void

    @State private var isVisible = false
    @State private var isLanded = false
    @State private var isCaptionRaised = false
    @State private var showsHand = false
    @State private var isDismissing = false
    @State private var didPlayIntro = false

    private var targetRect: CGRect? {
        tutorial.frames[step.target]?.offsetBy(dx: -origin.x, dy: -origin.y)
    }

    /// Where the spotlight settles. Collapsed until the step's own target has a rect.
    private var targetSpotlight: Spotlight {
        guard let rect = targetRect, !rect.isEmpty else {
            return .collapsed(at: CGPoint(x: size.width / 2, y: size.height / 2))
        }
        return Spotlight(rect: rect.insetBy(dx: 8, dy: 0), radius: 32)
    }

    /// What is drawn: a point at the target's center before the intro lands, then the target itself.
    private var shownSpotlight: Spotlight {
        let target = targetSpotlight
        guard !isLanded, !target.rect.isEmpty else { return target }
        return .collapsed(at: CGPoint(x: target.rect.midX, y: target.rect.midY))
    }

    private var isShowing: Bool { isVisible && isPresented && !isDismissing }

    private var scrimOpacity: Double { colorScheme == .dark ? 0.78 : 0.8 }

    /// Space the caption may use above the spotlight.
    private var panelMaximumHeight: CGFloat {
        let spotlightRect = targetSpotlight.rect
        let spotlightTop = spotlightRect.isEmpty ? size.height : spotlightRect.minY
        return max(120, spotlightTop - safeAreaInsets.top - 28)
    }

    var body: some View {
        let target = targetSpotlight

        ZStack {
            Group {
                Rectangle()
                    .fill(.black.opacity(scrimOpacity))
                    .mask {
                        SpotlightShape(spotlight: shownSpotlight, isInverted: true)
                            .fill(style: FillStyle(eoFill: true))
                            .blur(radius: 3)
                    }
                    .contentShape(SpotlightShape(spotlight: target, isInverted: true), eoFill: true)
                    .gesture(DragGesture(minimumDistance: 0))

                if !target.rect.isEmpty {
                    SpotlightShape(spotlight: shownSpotlight)
                        .stroke(.white.opacity(isLanded ? 0.9 : 0), lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .accessibilityHidden(true)

            if showsHand, isPresented, !target.rect.isEmpty {
                TutorialHand(reduceMotion: reduceMotion || dynamicTypeSize.isAccessibilitySize)
                    .position(x: target.rect.maxX - target.rect.width / 4, y: target.rect.midY - 6)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }

            captionPanel(above: target.rect)
                .offset(y: isCaptionRaised || reduceMotion ? 0 : 12)
        }
        .opacity(isShowing ? 1 : 0)
        // One fade for every cover and uncover (sheet up, sheet down, pushed screen), so the sheet is the only thing moving.
        .animation(.easeOut(duration: 0.2), value: isPresented)
        .allowsHitTesting(isShowing)
        .accessibilityHidden(!isShowing)
        .onAppear(perform: playIntro)
    }

    /// Scrim fades in, the spotlight grows from the bottom bar's center and the caption rises 12 pt, all in one animation;
    /// the hand appears only once that has landed. With Reduce Motion nothing grows or moves: everything fades.
    private func playIntro() {
        guard !didPlayIntro else { return }
        didPlayIntro = true
        if reduceMotion {
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) {
                isLanded = true
                isCaptionRaised = true
            }
            withAnimation(.easeOut(duration: 0.25), completionCriteria: .logicallyComplete) {
                isVisible = true
            } completion: {
                showHand()
            }
        } else {
            withAnimation(.smooth(duration: 0.45), completionCriteria: .logicallyComplete) {
                isVisible = true
                isLanded = true
                isCaptionRaised = true
            } completion: {
                showHand()
            }
        }
    }

    private func showHand() {
        withAnimation(.easeOut(duration: 0.2)) { showsHand = true }
    }

    private func captionPanel(above spotlightRect: CGRect) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(step.title)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    Text(step.message)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("tutorial.caption")
            .onAppear {
                AccessibilityNotification.Announcement("\(step.title). \(step.message)").post()
            }

            skipButton
                .padding(.top, 16)
        }
        .padding(20)
        .frame(maxWidth: 520)
        .frame(maxHeight: panelMaximumHeight, alignment: .bottom)
        .fixedSize(horizontal: false, vertical: true)
        .background { panelBackground }
        .padding(.horizontal, 18)
        .padding(.bottom, spotlightRect.isEmpty ? safeAreaInsets.bottom + 12 : size.height - spotlightRect.minY + 16)
        .frame(width: size.width, height: size.height, alignment: .bottom)
    }

    @ViewBuilder
    private var panelBackground: some View {
        RoundedRectangle(cornerRadius: 34, style: .continuous)
            .fill(.clear)
            .glassEffect(.regular, in: .rect(cornerRadius: 34))
    }

    private var skipButton: some View {
        Button(action: dismiss) {
            Text("Skip for now")
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 52)
        }
        .buttonStyle(.glass)
        .accessibilityIdentifier("tutorial.skip.button")
    }

    private func dismiss() {
        withAnimation(.easeOut(duration: 0.25)) {
            isDismissing = true
        } completion: {
            onSkip()
        }
    }
}

private struct TutorialHand: View {
    let reduceMotion: Bool

    private struct Frame {
        var opacity = 0.0
        var scale = 1.0
    }

    var body: some View {
        if reduceMotion {
            hand
        } else {
            // Repeats until the user acts or skips; the tutorial ends the view, so there is nothing to clean up.
            hand
                .keyframeAnimator(initialValue: Frame(), repeating: true) { content, frame in
                    content.scaleEffect(frame.scale).opacity(frame.opacity)
                } keyframes: { _ in
                    KeyframeTrack(\.opacity) {
                        LinearKeyframe(0, duration: 0.01)
                        LinearKeyframe(1, duration: 0.25)
                        LinearKeyframe(1, duration: 1.0)
                        LinearKeyframe(0, duration: 0.25)
                        LinearKeyframe(0, duration: 0.7)
                    }
                    KeyframeTrack(\.scale) {
                        LinearKeyframe(1, duration: 0.3)
                        CubicKeyframe(0.9, duration: 0.2)
                        LinearKeyframe(0.9, duration: 0.6)
                        CubicKeyframe(1, duration: 0.24)
                        LinearKeyframe(1, duration: 0.86)
                    }
                }
        }
    }

    private var hand: some View {
        Image(systemName: "hand.tap.fill")
            .font(.system(size: 44))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
    }
}
