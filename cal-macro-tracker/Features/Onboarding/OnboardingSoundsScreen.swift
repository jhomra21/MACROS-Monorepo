import SwiftUI

/// Opt-in for the soft sounds that play on streak moments and badges. Off unless the user turns it on here or in Settings.
struct OnboardingSoundsScreen: View {
    let onContinue: () -> Void

    @AppStorage(AppStorageKeys.celebrationSoundsEnabled) private var isEnabled = false

    var body: some View {
        OnboardingPage(
            title: "Celebration sounds", subtitle: "A soft sound for streaks and badges.", onContinue: onContinue
        ) {
            Toggle(isOn: $isEnabled) {
                HStack(spacing: 12) {
                    OnboardingIconTile(symbol: "speaker.wave.2.fill")
                    Text("Play sounds").font(.headline)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .appCardBackground(cornerRadius: 20)
            .accessibilityIdentifier("onboarding.sounds.toggle")
        }
    }
}
