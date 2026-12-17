import CoreImage
import ImageIO
import UIKit
import UniformTypeIdentifiers
import Vision

/// Lifts the product out of an Open Food Facts photo with Vision. The result is only kept when the mask
/// looks like one whole product, so a wrong mask falls back to the original photo.
nonisolated enum FoodCutoutGenerator {
    /// The share of opaque pixels a believable product cutout covers. Less is a speck; more is the whole photo.
    static let acceptedCoverage = 0.10...0.88

    private static let maximumEdge = 400.0

    static func accepts(coverage: Double) -> Bool {
        acceptedCoverage.contains(coverage)
    }

    private static let heicQuality = 0.8

    /// HEIC with alpha, or PNG on a device that cannot encode HEIC. Nil when neither encodes.
    static func encodeCutout(_ image: CGImage) -> Data? {
        encode(image, as: UTType.heic, quality: heicQuality) ?? encode(image, as: UTType.png, quality: nil)
    }

    /// Cutout bytes with alpha cropped to the product, or nil when Vision fails, finds nothing, or the mask fails the gate.
    static func cutoutData(from photo: Data) -> Data? {
        guard let cgImage = UIImage(data: photo)?.cgImage else { return nil }

        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage)

        do {
            try handler.perform([request])
            guard let observation = request.results?.first, observation.allInstances.isEmpty == false else { return nil }

            let masked = try observation.generateMaskedImage(
                ofInstances: observation.allInstances, from: handler, croppedToInstancesExtent: false)
            guard let alpha = alphaExtent(of: masked), accepts(coverage: alpha.coverage) else { return nil }

            let context = CIContext()
            let image = CIImage(cvPixelBuffer: masked)
            guard let rendered = context.createCGImage(image, from: image.extent),
                let cropped = rendered.cropping(to: alpha.bounds)
            else { return nil }
            return encodeCutout(downscaled(cropped))
        } catch {
            return nil
        }
    }

    /// Share of mostly opaque pixels, and their bounding box with a small margin. Samples every 4th pixel.
    static func alphaExtent(of buffer: CVPixelBuffer) -> (coverage: Double, bounds: CGRect)? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }

        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_32BGRA,
            let base = CVPixelBufferGetBaseAddress(buffer)
        else { return nil }

        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        let step = 4
        var opaque = 0
        var sampled = 0
        var minX = width, minY = height, maxX = -1, maxY = -1

        for y in stride(from: 0, to: height, by: step) {
            let row = base.advanced(by: y * rowBytes).assumingMemoryBound(to: UInt8.self)
            for x in stride(from: 0, to: width, by: step) {
                sampled += 1
                guard row[x * 4 + 3] > 127 else { continue }
                opaque += 1
                minX = min(minX, x)
                maxX = max(maxX, x)
                minY = min(minY, y)
                maxY = max(maxY, y)
            }
        }

        guard sampled > 0, opaque > 0 else { return nil }

        let bounds = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
            .insetBy(dx: -Double(step), dy: -Double(step))
            .intersection(CGRect(x: 0, y: 0, width: width, height: height))
        return (Double(opaque) / Double(sampled), bounds)
    }

    private static func encode(_ image: CGImage, as type: UTType, quality: Double?) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else { return nil }

        var options: [CFString: Any] = [:]
        if let quality { options[kCGImageDestinationLossyCompressionQuality] = quality }
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    private static func downscaled(_ image: CGImage) -> CGImage {
        let scale = maximumEdge / Double(max(image.width, image.height))
        guard scale < 1 else { return image }

        let width = max(1, Int(Double(image.width) * scale))
        let height = max(1, Int(Double(image.height) * scale))
        guard
            let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }

        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage() ?? image
    }
}
