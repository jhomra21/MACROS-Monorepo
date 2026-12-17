import CoreGraphics
import Foundation

/// Decoded thumbnails, bounded in bytes. The key carries the pixel size so a thumbnail never serves a larger view.
nonisolated final class FoodImageMemoryCache: @unchecked Sendable {
    static let thumbnailByteLimit = 16 * 1_024 * 1_024

    private final class Entry {
        let image: CGImage

        init(_ image: CGImage) { self.image = image }
    }

    private let storage = NSCache<NSString, Entry>()

    init(totalCostLimit: Int = FoodImageMemoryCache.thumbnailByteLimit) {
        storage.totalCostLimit = totalCostLimit
    }

    func image(for key: FoodImageKey, pixelSize: Int) -> CGImage? {
        storage.object(forKey: Self.name(key, pixelSize))?.image
    }

    func insert(_ image: CGImage, for key: FoodImageKey, pixelSize: Int) {
        storage.setObject(Entry(image), forKey: Self.name(key, pixelSize), cost: FoodImageDownsampler.cost(of: image))
    }

    private static func name(_ key: FoodImageKey, _ pixelSize: Int) -> NSString {
        "\(key.fileStem)@\(pixelSize)" as NSString
    }
}
