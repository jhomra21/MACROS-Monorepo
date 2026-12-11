import SwiftUI

/// Opt-in for the soft sounds that play on streak moments and badges. Off unless the user turns it on here or in Settings.
struct OnboardingSoundsScreen: View {
    let onContinue: () -> Void

    @AppStorage(AppStorageKeys.celebrationSoundsEnabled) private var isEnabled = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: OnboardingLayout.headerSpacing) {
                    OnboardingHeader(
                        symbol: "speaker.wave.2.fill", title: "Celebration sounds",
                        subtitle: "A soft sound when you reach a streak or earn a badge. That's the only time.")
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: $isEnabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Play celebration sounds").font(.headline)
                                Text("Off unless you turn it on.").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityIdentifier("onboarding.sounds.toggle")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .appCardBackground(cornerRadius: 20)
                    Text("You can change this anytime in Settings.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, OnboardingLayout.horizontalInset)
                .padding(.vertical, OnboardingLayout.verticalPadding)
            }
            .scrollBounceBehavior(.basedOnSize)

            BottomPinnedActionBar(
                title: "Continue", systemImage: nil, isDisabled: false,
                edgeFadeColor: PlatformColors.groupedBackground, action: onContinue)
        }
        .background(PlatformColors.groupedBackground)
        .navigationTitle("")
        .inlineNavigationTitle()
    }
}
