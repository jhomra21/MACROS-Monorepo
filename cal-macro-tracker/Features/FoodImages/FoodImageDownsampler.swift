import CoreGraphics
import Foundation
import ImageIO

/// Decodes food photos with ImageIO at the pixel size a view will draw, off the main actor.
nonisolated enum FoodImageDownsampler {
    static func pixelSize(points: CGFloat, scale: CGFloat) -> Int {
        0
    }

    /// A decoded image no larger than `maxPixelSize` on its long edge, aspect ratio kept, never upscaled.
    /// Nil for empty or corrupt data.
    static func downsample(_ data: Data, maxPixelSize: Int) -> CGImage? {
        nil
    }

    /// Decoded size in bytes, the cost the memory cache charges.
    static func cost(of image: CGImage) -> Int {
        0
    }
}
