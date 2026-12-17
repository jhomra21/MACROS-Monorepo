import Foundation
import Vision
import CoreImage
import ImageIO
import UniformTypeIdentifiers

// Mirrors FoodCutoutGenerator (mask, 0.10-0.88 coverage gate, crop, 400 px edge) and compares encodings.
func alphaExtent(_ b: CVPixelBuffer) -> (Double, CGRect)? {
  CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
  guard CVPixelBufferGetPixelFormatType(b) == kCVPixelFormatType_32BGRA, let base = CVPixelBufferGetBaseAddress(b) else { return nil }
  let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), rb = CVPixelBufferGetBytesPerRow(b), step = 4
  var op = 0, s = 0, minX = w, minY = h, maxX = -1, maxY = -1
  for y in stride(from: 0, to: h, by: step) { let row = base.advanced(by: y*rb).assumingMemoryBound(to: UInt8.self)
    for x in stride(from: 0, to: w, by: step) { s += 1; guard row[x*4+3] > 127 else { continue }; op += 1
      minX = min(minX,x); maxX = max(maxX,x); minY = min(minY,y); maxY = max(maxY,y) } }
  guard s > 0, op > 0 else { return nil }
  let r = CGRect(x: minX, y: minY, width: maxX-minX+1, height: maxY-minY+1).insetBy(dx: -4, dy: -4).intersection(CGRect(x: 0, y: 0, width: w, height: h))
  return (Double(op)/Double(s), r)
}
func down(_ i: CGImage) -> CGImage {
  let sc = 400.0/Double(max(i.width,i.height)); guard sc < 1 else { return i }
  let w = max(1,Int(Double(i.width)*sc)), h = max(1,Int(Double(i.height)*sc))
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.interpolationQuality = .high; c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h)); return c.makeImage()!
}
func encode(_ img: CGImage, _ type: UTType, _ q: Double?) -> Data? {
  let d = NSMutableData(); guard let dest = CGImageDestinationCreateWithData(d, type.identifier as CFString, 1, nil) else { return nil }
  var o: [CFString: Any] = [:]; if let q { o[kCGImageDestinationLossyCompressionQuality] = q }
  CGImageDestinationAddImage(dest, img, o as CFDictionary); return CGImageDestinationFinalize(dest) ? d as Data : nil
}
func hasAlpha(_ d: Data) -> String {
  guard let s = CGImageSourceCreateWithData(d as CFData, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, nil) else { return "unreadable" }
  let c = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
  let p = c.data!.assumingMemoryBound(to: UInt8.self); var clear = 0
  for k in 0..<(i.width*i.height) where p[k*4+3] < 8 { clear += 1 }
  return "\(i.width)x\(i.height) transparentPixels=\(clear)"
}
var rows: [(String, Int, Int, Int, Int)] = []
for path in CommandLine.arguments.dropFirst() {
  guard let data = FileManager.default.contents(atPath: path), let src = CGImageSourceCreateWithData(data as CFData, nil), let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print(path, "unreadable"); continue }
  let req = VNGenerateForegroundInstanceMaskRequest(); let h = VNImageRequestHandler(cgImage: cg)
  do {
    try h.perform([req])
    guard let ob = req.results?.first, !ob.allInstances.isEmpty else { print((path as NSString).lastPathComponent, "no instances"); continue }
    let masked = try ob.generateMaskedImage(ofInstances: ob.allInstances, from: h, croppedToInstancesExtent: false)
    guard let a = alphaExtent(masked) else { print((path as NSString).lastPathComponent, "no alpha"); continue }
    guard (0.10...0.88).contains(a.0) else { print((path as NSString).lastPathComponent, "rejected by gate, coverage", a.0); continue }
    let ci = CIImage(cvPixelBuffer: masked); let ctx = CIContext()
    guard let rend = ctx.createCGImage(ci, from: ci.extent), let crop = rend.cropping(to: a.1) else { continue }
    let out = down(crop)
    let png = encode(out, .png, nil)!, heic = encode(out, .heic, 0.8), webp = heic == nil ? nil : heic
    let name = (path as NSString).lastPathComponent
    print(name, "src", data.count, "png", png.count, String(format: "ratio %.2fx", Double(png.count)/Double(data.count)), "heic", heic?.count ?? -1, heic.map { hasAlpha($0) } ?? "n/a", "cov", String(format: "%.2f", a.0), "\(out.width)x\(out.height)")
    rows.append((name, data.count, png.count, heic?.count ?? 0, 0))
  } catch { print((path as NSString).lastPathComponent, "vision error", error) }
}
let s = rows.reduce(0){$0+$1.1}, p = rows.reduce(0){$0+$1.2}, hh = rows.reduce(0){$0+$1.3}
print("N", rows.count, "totalSrc", s, "totalPNG", p, String(format: "aggregate PNG/src %.2fx", Double(p)/Double(max(s,1))), "totalHEIC", hh, String(format: "mean per-image PNG/src %.2fx", rows.map{Double($0.2)/Double($0.1)}.reduce(0,+)/Double(max(rows.count,1))))
