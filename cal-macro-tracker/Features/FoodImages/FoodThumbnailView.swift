import SwiftUI

/// The 44 pt tile on a food row: the product photo when there is one, otherwise a placeholder. The frame is fixed,
/// so nothing shifts when the photo arrives.
struct FoodThumbnailView: View {
    static let side: CGFloat = 44

    let imageKey: String?
    let name: String
    var isMeal = false
    /// Saved foods and logged entries pin their photo so it shows offline.
    var persist = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @State private var loaded: FoodThumbnailImage?

    var body: some View {
        let key = FoodImageKey(imageKey)
        let cached = key.flatMap { FoodImageStore.shared.memoryCache.image(for: $0, pixelSize: pixelSize) }
        ZStack {
            Color.secondary.opacity(0.14)
            if let image = FoodThumbnailImage.visible(cached: cached, loaded: loaded, for: key) {
                Image(decorative: image, scale: displayScale)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            } else {
                FoodPlaceholderGlyph(placeholder: .resolve(name: name, isMeal: isMeal), emojiSize: 24)
            }
        }
        .frame(width: Self.side, height: Self.side)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
        .task(id: imageKey) { await load() }
    }

    private var pixelSize: Int { FoodImageDownsampler.pixelSize(points: Self.side, scale: displayScale) }

    private func load() async {
        guard let key = FoodImageKey(imageKey) else {
            loaded = nil
            return
        }
        if loaded?.key != key { loaded = nil }

        let store = FoodImageStore.shared
        // A cached thumbnail is already on screen: body reads the cache itself.
        guard store.memoryCache.image(for: key, pixelSize: pixelSize) == nil,
            let decoded = await store.displayImage(for: key, size: .thumb, maxPixelSize: pixelSize, persist: persist)
        else { return }

        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
            loaded = FoodThumbnailImage(key: key, image: decoded)
        }
    }
}

/// A decoded thumbnail tagged with the photo it belongs to, so a row that is given another food never shows the old photo.
struct FoodThumbnailImage {
    let key: FoodImageKey
    let image: CGImage

    static func visible(cached: CGImage?, loaded: FoodThumbnailImage?, for key: FoodImageKey?) -> CGImage? {
        if let cached { return cached }
        guard let key, loaded?.key == key else { return nil }
        return loaded?.image
    }
}

struct FoodPlaceholderGlyph: View {
    let placeholder: FoodPlaceholder
    let emojiSize: CGFloat

    var body: some View {
        switch placeholder {
        case .emoji(let emoji):
            Text(emoji).font(.system(size: emojiSize))
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: emojiSize * 0.8))
                .foregroundStyle(.secondary)
        }
    }
}
