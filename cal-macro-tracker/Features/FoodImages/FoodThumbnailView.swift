import SwiftUI
import UIKit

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
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Color.secondary.opacity(0.14)
            if let image {
                Image(uiImage: image)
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

    private func load() async {
        guard let key = FoodImageKey(imageKey) else {
            image = nil
            return
        }

        if let cached = FoodThumbnailMemoryCache.image(for: key) {
            image = cached
            return
        }

        guard let data = await FoodImageStore.shared.data(for: key, size: .thumb, persist: persist),
            let decoded = UIImage(data: data)
        else { return }

        FoodThumbnailMemoryCache.insert(decoded, for: key)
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

@MainActor
private enum FoodThumbnailMemoryCache {
    private static let images: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    static func image(for key: FoodImageKey) -> UIImage? {
        images.object(forKey: key.fileStem as NSString)
    }

    static func insert(_ image: UIImage, for key: FoodImageKey) {
        images.setObject(image, forKey: key.fileStem as NSString)
    }
}
