import CoreGraphics
import Foundation
import ImageIO

/// Decodes food photos with ImageIO at the pixel size a view will draw, off the main actor.
nonisolated enum FoodImageDownsampler {
    static func pixelSize(points: CGFloat, scale: CGFloat) -> Int {
        Int((points * scale).rounded(.up))
    }

    /// A decoded image no larger than `maxPixelSize` on its long edge, aspect ratio kept, never upscaled.
    /// Nil for empty or corrupt data.
    static func downsample(_ data: Data, maxPixelSize: Int) -> CGImage? {
        guard maxPixelSize > 0, !data.isEmpty,
            let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
            CGImageSourceGetCount(source) > 0,
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int,
            width > 0, height > 0
        else { return nil }

        // ImageIO scales up when asked for a larger thumbnail than the source, so cap the request at the source.
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: min(maxPixelSize, max(width, height))
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Decoded size in bytes, the cost the memory cache charges.
    static func cost(of image: CGImage) -> Int {
        image.bytesPerRow * image.height
    }
}
