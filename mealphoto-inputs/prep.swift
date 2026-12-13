import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
// usage: prep src dst black|white [w:h:x:y]
let a = CommandLine.arguments
guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil),
      let opts = Optional([kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 100000] as CFDictionary),
      var img = CGImageSourceCreateThumbnailAtIndex(source, 0, opts) else { fatalError("load") }
if a.count > 4 {
    let p = a[4].split(separator: ":").compactMap { Int($0) }
    img = img.cropping(to: CGRect(x: p[2], y: p[3], width: p[0], height: p[1]))!
}
let longest = CGFloat(max(img.width, img.height))
let scale = min(1, 1024 / longest)
let w = Int((CGFloat(img.width) * scale).rounded()), h = Int((CGFloat(img.height) * scale).rounded())
let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.setFillColor(a[3] == "black" ? CGColor(red: 0, green: 0, blue: 0, alpha: 1) : CGColor(red: 1, green: 1, blue: 1, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
ctx.interpolationQuality = .high
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
let out = ctx.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, out, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
CGImageDestinationFinalize(dest)
