import CoreGraphics
import Foundation

/// Decoded food photos, bounded in bytes. The key carries the kind and pixel size so a thumbnail never serves a larger
/// view and a photo never serves the cutout made from it.
nonisolated final class FoodImageMemoryCache: @unchecked Sendable {
    nonisolated enum Kind: String, Sendable {
        case thumb, detail, cutout
    }

    static let thumbnailByteLimit = 16 * 1_024 * 1_024
    static let heroByteLimit = 16 * 1_024 * 1_024

    private final class Entry {
        let image: CGImage

        init(_ image: CGImage) { self.image = image }
    }

    private let storage = NSCache<NSString, Entry>()

    init(totalCostLimit: Int = FoodImageMemoryCache.thumbnailByteLimit) {
        storage.totalCostLimit = totalCostLimit
    }

    func image(for key: FoodImageKey, pixelSize: Int, kind: Kind = .thumb) -> CGImage? {
        storage.object(forKey: Self.name(key, pixelSize, kind))?.image
    }

    func insert(_ image: CGImage, for key: FoodImageKey, pixelSize: Int, kind: Kind = .thumb) {
        storage.setObject(
            Entry(image), forKey: Self.name(key, pixelSize, kind), cost: FoodImageDownsampler.cost(of: image))
    }

    private static func name(_ key: FoodImageKey, _ pixelSize: Int, _ kind: Kind) -> NSString {
        "\(kind.rawValue)/\(key.fileStem)@\(pixelSize)" as NSString
    }
}
