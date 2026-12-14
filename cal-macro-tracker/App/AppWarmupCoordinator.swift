import SwiftUI
#if os(iOS)
import UIKit
#endif

@MainActor
enum AppWarmupCoordinator {
    private static var hasStarted = false

    /// Lets the sheet finish presenting before the warm-up renders, so it does not land inside the animation.
    private static let presentationDelay: Duration = .milliseconds(350)

    /// Called the first time the share sheet opens, not at launch: the render and the share controller are only needed
    /// once someone shares, and at launch they landed inside the first second of use.
    static func warmUpShareExport() async {
        #if os(iOS)
        guard hasStarted == false else { return }

        await Task.yield()
        try? await Task.sleep(for: presentationDelay)
        guard Task.isCancelled == false, hasStarted == false else { return }
        hasStarted = true

        DailyShareImageExporter.warmUpRenderingPipeline(colorScheme: .light)
        warmUpShareController()
        #endif
    }

    #if os(iOS)
    private static func warmUpShareController() {
        let item = DashboardShareImageItemSource(image: warmUpImage(), title: "")
        let controller = UIActivityViewController(
            activityItems: [item],
            applicationActivities: nil
        )
        // Preload the system share view so LaunchServices setup does not run on the first user tap.
        _ = controller.view
    }

    private static func warmUpImage() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
    }
    #endif
}
