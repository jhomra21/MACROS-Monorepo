import Observation
import SwiftUI

enum TutorialTarget: Hashable {
    case ringPanel
    /// The Camera and Add Food buttons; the tutorial's spotlight.
    case bottomBar
    /// Layout region the caption is placed above or below.
    case contentArea
}

extension View {
    /// Frames are not cleared on disappear. Outside a run only the ring panel keeps reporting; the other targets
    /// report until the dashboard is ready, which is what starts the run.
    func tutorialTarget(_ target: TutorialTarget, in tutorial: DashboardTutorial) -> some View {
        onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: {
            guard tutorial.isRunning || !tutorial.isDashboardReady || target == .ringPanel else { return }
            tutorial.report($0, for: target)
        }
    }
}

/// Progress of the first-run Dashboard tutorial: one step that asks for a real first log and ends when it lands.
/// The tutorial never celebrates; the rings reacting and the Today moments own that.
@MainActor
@Observable
final class DashboardTutorial {
    enum Step {
        case logFirstFood

        var target: TutorialTarget { .bottomBar }

        var title: String { "Log your first food" }

        var message: String { "Tap Add Food and pick something you ate. Your rings fill as you log." }
    }

    private(set) var step: Step?
    /// True once a food was logged during this run, so later tips do not appear on top of the first-log moment.
    private(set) var didLogFirstFood = false
    private(set) var frames: [TutorialTarget: CGRect] = [:]
    /// Stored, so views that only need readiness are not invalidated by every frame write.
    private(set) var isDashboardReady = false
    private static let readinessTargets: [TutorialTarget] = [.ringPanel, .contentArea, .bottomBar]

    func report(_ rect: CGRect, for target: TutorialTarget) {
        guard frames[target] != rect else { return }
        frames[target] = rect
        let isReady = Self.readinessTargets.allSatisfy { frames[$0].map { !$0.isEmpty } ?? false }
        if isReady != isDashboardReady { isDashboardReady = isReady }
    }

    var isRunning: Bool { step != nil }

    func start() {
        guard step == nil else { return }
        step = .logFirstFood
    }

    func finish() {
        step = nil
    }

    /// The first food landed while the step was showing. The tutorial just ends; the rings animate on their own.
    func didLogFood() {
        guard step == .logFirstFood else { return }
        didLogFirstFood = true
        finish()
    }
}
