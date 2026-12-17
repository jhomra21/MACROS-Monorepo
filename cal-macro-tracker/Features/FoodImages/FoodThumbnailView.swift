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
    @State private var image: CGImage?

    var body: some View {
        ZStack {
            Color.secondary.opacity(0.14)
            if let image {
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
            image = nil
            return
        }

        let store = FoodImageStore.shared
        if let cached = store.memoryCache.image(for: key, pixelSize: pixelSize) {
            image = cached
            return
        }

        guard let decoded = await store.displayImage(for: key, size: .thumb, maxPixelSize: pixelSize, persist: persist)
        else { return }

        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { image = decoded }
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
