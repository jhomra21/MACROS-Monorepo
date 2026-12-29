#if os(iOS)
import SwiftUI

/// Asks before the first meal photo leaves the device (App Review 5.1.2(i)). Swiping it away means Not Now.
struct MealPhotoConsentSheet: View {
    static let declinedMessage = "Photo not sent. You can enter foods manually, or scan a barcode or label."

    let onContinue: () -> Void
    let onNotNow: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var textHeight: CGFloat = 0
    @State private var actionsHeight: CGFloat = 0

    var body: some View {
        // The buttons sit below the scroll view, not over it: at large text sizes they would cover the text.
        VStack(spacing: 0) {
            ScrollView {
                text
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        textHeight = $0
                    }
            }
            .scrollBounceBehavior(.basedOnSize)
            actions
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    actionsHeight = $0
                }
        }
        .presentationDetents([detent])
        // The default see-through sheet lets a bright photo wash out the grey text and the link.
        .presentationBackground(PlatformColors.cardBackground)
        // The sheet has one height, and a visible grabber would be VoiceOver's first element instead of the title.
        .presentationDragIndicator(.hidden)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Send meal photos to Google?")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text(
                "MACROS uses Google Gemini, an AI service, to identify the foods in your photo and estimate amounts. MACROS doesn’t keep the photo. Google keeps it for 55 days to check for misuse and doesn’t use it to train its models."
            )
            Text("You can change this in Settings.")
                .foregroundStyle(.secondary)
            Link("Privacy Policy", destination: ProLegalLinks.privacy)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button(action: onContinue) {
                Text("Continue").frame(maxWidth: .infinity).foregroundStyle(.white)
            }
            .buttonStyle(.glassProminent)
            Button(action: onNotNow) {
                Text("Not Now").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var detent: PresentationDetent {
        if dynamicTypeSize.isAccessibilitySize { return .large }
        return textHeight > 0 ? .height(textHeight + actionsHeight) : .medium
    }
}
#endif
