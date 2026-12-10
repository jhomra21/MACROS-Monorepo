#if DEBUG
import SwiftUI

/// Screenshot-only gallery of the badges at the sizes the app and the widget use, then the locked states.
/// Shown instead of the app when `MACROS_FIXTURE_BADGE_GALLERY` is set: `1` for the gallery, `sheet-<days>` for the
/// milestone sheet of one badge, `onboarding` for the onboarding streaks screen.
struct BadgeGalleryFixture: View {
    let mode: String
    @State private var showsSheet = true

    var body: some View {
        if mode == "onboarding" {
            NavigationStack { OnboardingStreaksScreen {} }
        } else if let days = mode.split(separator: "-").last.flatMap({ Int($0) }), let badge = StreakBadge(rawValue: days) {
            Color(.systemGroupedBackground)
                .sheet(isPresented: $showsSheet) {
                    StreakMilestoneSheet(badge: badge).presentationDetents([.medium])
                }
        } else {
            gallery
        }
    }

    private var gallery: some View {
        VStack(spacing: 22) {
            section("Earned, 72 pt", spacing: 4) { medallion($0, diameter: 72) }
            section("Earned, 22 pt (widget)", spacing: 22) { medallion($0, diameter: 22) }
            section("Locked, 52 pt (partial progress on One Month)", spacing: 14) {
                medallion($0, diameter: 52, isEarned: false, lockedProgress: $0 == .oneMonth ? 0.6 : 0)
            }
        }
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .accessibilityIdentifier("badge-gallery")
    }

    private func section(
        _ title: String, spacing: CGFloat, @ViewBuilder badge: @escaping (StreakBadge) -> some View
    ) -> some View {
        VStack(spacing: 10) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: spacing) {
                ForEach(StreakBadge.allCases) { badge($0) }
            }
        }
    }

    private func medallion(
        _ badge: StreakBadge, diameter: CGFloat, isEarned: Bool = true, lockedProgress: Double = 0
    ) -> some View {
        StreakMedallionView(
            badge: badge, palette: .standard, isEarned: isEarned, lockedProgress: lockedProgress, diameter: diameter)
    }
}
#endif
