#if DEBUG
import SwiftUI

/// Screenshot-only gallery of the five earned medallions at the sizes the app and the widget use.
/// Shown instead of the app when `MACROS_FIXTURE_SKIN_GALLERY=1`.
struct SkinGalleryFixture: View {
    var body: some View {
        VStack(spacing: 28) {
            ForEach([72.0, 22.0], id: \.self) { diameter in
                VStack(spacing: 10) {
                    Text(diameter == 72 ? "72 pt" : "22 pt (widget)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: diameter == 72 ? 4 : 22) {
                        ForEach(StreakBadge.allCases) { badge in
                            StreakMedallionView(badge: badge, palette: .standard, diameter: diameter)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .accessibilityIdentifier("skin-gallery")
    }
}
#endif
