import CoreGraphics
import Foundation

/// Decoded thumbnails, bounded in bytes. The key carries the pixel size so a thumbnail never serves a larger view.
nonisolated final class FoodImageMemoryCache: @unchecked Sendable {
    static let thumbnailByteLimit = 16 * 1_024 * 1_024

    init(totalCostLimit: Int = FoodImageMemoryCache.thumbnailByteLimit) {}

    func image(for key: FoodImageKey, pixelSize: Int) -> CGImage? { nil }

    func insert(_ image: CGImage, for key: FoodImageKey, pixelSize: Int) {}
}
