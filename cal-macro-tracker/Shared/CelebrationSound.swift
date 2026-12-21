import Foundation

#if os(iOS)
import AVFoundation
#endif

/// Short sounds for streak moments and badges. Off unless the user turns on `AppStorageKeys.celebrationSoundsEnabled`.
///
/// The session category is `.ambient`, so the silent switch mutes it and music or podcasts keep playing.
@MainActor
enum CelebrationSound {
    enum Kind: String {
        case streak
        case badge
    }

    #if DEBUG
    /// The last sound requested while the setting was on, so UI tests can check the call path without hearing audio.
    private(set) static var debugLastPlayed: String?
    private(set) static var debugPlayCount = 0
    #endif

    #if os(iOS)
    private static var player: AVAudioPlayer?
    #endif

    static func play(_ kind: Kind, defaults: UserDefaults = .standard) {
        guard defaults.bool(forKey: AppStorageKeys.celebrationSoundsEnabled) else { return }
        #if DEBUG
        debugLastPlayed = kind.rawValue
        debugPlayCount += 1
        #endif
        #if os(iOS)
        guard let url = Bundle.main.url(forResource: "celebration-\(kind.rawValue)", withExtension: "m4a") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            let next = try AVAudioPlayer(contentsOf: url)
            player = next
            next.play()
        } catch {
            // A missing sound never blocks the moment it decorates.
        }
        #endif
    }
}
