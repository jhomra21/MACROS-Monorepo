import UIKit
import XCTest
@testable import cal_macro_tracker

// Client-side scaling of food photos. Extends A6 (corrupt data), A8 (tall and wide photos) and A9 (one request per key)
// in docs/plans/active/food-images-tracker.md.
//
// Failure list:
// D1. Thumbnail and hero decode to the exact display pixel size, never larger than the source (no upscaling).
// D2. Corrupt or zero-byte data decodes to nothing, so the row shows its placeholder.
// D3. Very tall or wide photos keep their aspect ratio when downsampled.
// D4. The memory cache charges bytesPerRow x height and stays inside its byte limit.
// D5. A thumbnail cached at one pixel size never serves another size.
// D6. A failed fetch is not retried for 60 s, then is retried; other keys and sizes are unaffected.
// D7. A success after a failure clears it.
// D8. A cached thumbnail renders again with the files gone and the network off.
// D9. The hero never reuses the thumbnail-sized image.
final class FoodImageDisplayTests: XCTestCase {
    private let key = FoodImageKey("000/000/000/0000/front_en.4")!
    private let otherKey = FoodImageKey("000/000/000/0000/front_fr.9")!
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("FoodImageDisplayTests-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: Downsampler (D1-D4)

    func testPixelSizeIsPointsTimesScaleRoundedUp() {
        XCTAssertEqual(FoodImageDownsampler.pixelSize(points: 44, scale: 3), 132)
        XCTAssertEqual(FoodImageDownsampler.pixelSize(points: 44, scale: 2), 88)
        XCTAssertEqual(FoodImageDownsampler.pixelSize(points: 44.2, scale: 2), 89)
    }

    func testDownsampleScalesTheLongEdgeToTheRequestedPixelSize() throws {
        let image = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 400, height: 300), maxPixelSize: 132))

        XCTAssertEqual(image.width, 132)
        XCTAssertEqual(image.height, 99)
    }

    func testDownsampleNeverUpscalesPastTheSource() throws {
        let image = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 80, height: 100), maxPixelSize: 1_200))

        XCTAssertEqual(image.width, 80)
        XCTAssertEqual(image.height, 100)
    }

    func testCorruptAndZeroByteDataDecodeToNothing() {
        XCTAssertNil(FoodImageDownsampler.downsample(Data(), maxPixelSize: 132))
        XCTAssertNil(FoodImageDownsampler.downsample(Data("not an image".utf8), maxPixelSize: 132))
        XCTAssertNil(FoodImageDownsampler.downsample(Data([0xFF, 0xD8, 0xFF, 0xE0]), maxPixelSize: 132))
    }

    func testVeryTallAndVeryWidePhotosKeepTheirAspectRatio() throws {
        let tall = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 100, height: 1_000), maxPixelSize: 100))
        XCTAssertEqual(tall.height, 100)
        XCTAssertEqual(Double(tall.width) / Double(tall.height), 0.1, accuracy: 0.011)

        let wide = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 1_000, height: 100), maxPixelSize: 100))
        XCTAssertEqual(wide.width, 100)
        XCTAssertEqual(Double(wide.height) / Double(wide.width), 0.1, accuracy: 0.011)
    }

    func testCostIsBytesPerRowTimesHeight() throws {
        let image = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 400, height: 300), maxPixelSize: 132))

        XCTAssertGreaterThan(FoodImageDownsampler.cost(of: image), 0)
        XCTAssertEqual(FoodImageDownsampler.cost(of: image), image.bytesPerRow * image.height)
    }

    // MARK: Memory cache (D4, D5)

    func testMemoryCacheReturnsWhatWasInsertedForTheSamePixelSizeOnly() throws {
        let cache = FoodImageMemoryCache(totalCostLimit: 1_000_000)
        let image = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 400, height: 300), maxPixelSize: 100))

        cache.insert(image, for: key, pixelSize: 100)

        XCTAssertTrue(cache.image(for: key, pixelSize: 100) === image)
        XCTAssertNil(cache.image(for: key, pixelSize: 400))
        XCTAssertNil(cache.image(for: otherKey, pixelSize: 100))
    }

    func testMemoryCacheStaysInsideItsByteLimit() throws {
        let image = try XCTUnwrap(FoodImageDownsampler.downsample(try jpeg(width: 200, height: 200), maxPixelSize: 200))
        let each = FoodImageDownsampler.cost(of: image)
        let cache = FoodImageMemoryCache(totalCostLimit: each * 3)

        let keys = (0..<20).compactMap { FoodImageKey("000/000/000/0000/front_en.\($0 + 1)") }
        for key in keys { cache.insert(image, for: key, pixelSize: 200) }

        let resident = keys.filter { cache.image(for: $0, pixelSize: 200) != nil }.count
        XCTAssertLessThan(resident, keys.count)
        XCTAssertLessThanOrEqual(resident, 3)
    }

    func testThumbnailLimitIsAboutSixteenMegabytes() {
        XCTAssertEqual(FoodImageMemoryCache.thumbnailByteLimit, 16 * 1_024 * 1_024)
    }

    // MARK: Store display path (D2, D5, D8, D9)

    func testDisplayImageIsDecodedToTheRequestedSize() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg(width: 400, height: 500)).client)

        let image = await store.displayImage(for: key, size: .thumb, maxPixelSize: 132, persist: false)

        XCTAssertEqual(image?.height, 132)
        XCTAssertEqual(image?.width, 106)
    }

    func testCorruptFileOnDiskGivesNoImageAndIsDeleted() async throws {
        let store = makeStore(client: .failing)
        let file = directory.appending(path: "cache/thumb/\(key.fileStem).jpg")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not an image".utf8).write(to: file)

        let image = await store.displayImage(for: key, size: .thumb, maxPixelSize: 132, persist: false)

        XCTAssertNil(image)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testThumbnailSizedImageNeverServesAnotherSize() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg(width: 400, height: 500)).client)

        let small = await store.displayImage(for: key, size: .thumb, maxPixelSize: 88, persist: false)
        let large = await store.displayImage(for: key, size: .thumb, maxPixelSize: 300, persist: false)

        XCTAssertEqual(small?.height, 88)
        XCTAssertEqual(large?.height, 300)
    }

    func testMemoryCacheServesAThumbnailAfterTheFilesAreGone() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg(width: 400, height: 500)).client)
        let first = await store.displayImage(for: key, size: .thumb, maxPixelSize: 88, persist: false)
        try FileManager.default.removeItem(at: directory.appending(path: "cache"))

        let second = await store.displayImage(for: key, size: .thumb, maxPixelSize: 88, persist: false)

        XCTAssertNotNil(first)
        XCTAssertTrue(first === second)
        XCTAssertTrue(store.memoryCache.image(for: key, pixelSize: 88) === first)
    }

    func testHeroDecodesAtItsOwnSizeAndDoesNotReuseTheThumbnail() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg(width: 400, height: 500)).client)
        _ = await store.displayImage(for: key, size: .thumb, maxPixelSize: 88, persist: false)

        let photo = await store.heroPhoto(for: key, maxPixelSize: 400)
        let cutout = await store.heroCutout(for: key, maxPixelSize: 400)

        XCTAssertEqual(photo?.image.height, 400)
        XCTAssertNil(cutout)
    }

    func testHeroCutoutIsDecodedFromTheStoredCutoutData() async throws {
        let cutout = try png(width: 200, height: 160)
        let store = makeStore(
            client: CountingClient(data: try jpeg(width: 400, height: 500)).client, makeCutout: { _, _ in cutout })

        let photo = await store.heroPhoto(for: key, maxPixelSize: 100)
        let decodedCutout = await store.heroCutout(for: key, maxPixelSize: 100)

        XCTAssertEqual(photo?.image.height, 100)
        XCTAssertEqual(decodedCutout?.width, 100)
        XCTAssertEqual(decodedCutout?.height, 80)
    }

    // MARK: Hero fallback (D13, D14)

    func testHeroShowsTheStoredThumbnailWhenTheDetailPhotoCannotBeDownloaded() async throws {
        let thumb = try jpeg(width: 200, height: 250)
        let store = makeStore(
            client: FoodImageClient { _, size in
                guard size == .thumb else { throw URLError(.timedOut) }
                return thumb
            })
        _ = await store.data(for: key, size: .thumb, persist: true)

        let photo = await store.heroPhoto(for: key, maxPixelSize: 600)
        let cutout = await store.heroCutout(for: key, maxPixelSize: 600)

        XCTAssertEqual(photo?.image.height, 250, "the thumbnail is shown at its own size, never upscaled")
        XCTAssertNil(cutout, "a cutout is only made from the detail photo")
    }

    func testHeroSwitchesToTheDetailPhotoOnceItDownloads() async throws {
        let thumb = try jpeg(width: 200, height: 250)
        let detail = try jpeg(width: 400, height: 500)
        let detailAvailable = LockedFlag()
        let clock = TestClock()
        let store = makeStore(
            client: FoodImageClient { _, size in
                if size == .thumb { return thumb }
                guard detailAvailable.value else { throw URLError(.timedOut) }
                return detail
            }, clock: clock)
        _ = await store.data(for: key, size: .thumb, persist: true)
        _ = await store.heroPhoto(for: key, maxPixelSize: 600)

        detailAvailable.value = true
        clock.advance(61)
        let photo = await store.heroPhoto(for: key, maxPixelSize: 600)

        XCTAssertEqual(photo?.image.height, 500)
        XCTAssertEqual(photo?.source, .detail)
    }

    // MARK: Failed fetches (D6, D7)

    func testAFailedFetchIsNotRequestedAgainForSixtySeconds() async {
        let client = CountingClient(data: nil)
        let clock = TestClock()
        let store = makeStore(client: client.client, clock: clock)

        _ = await store.data(for: key, size: .thumb, persist: false)
        _ = await store.data(for: key, size: .thumb, persist: false)
        XCTAssertEqual(client.calls, 1)

        clock.advance(59)
        _ = await store.data(for: key, size: .thumb, persist: false)
        XCTAssertEqual(client.calls, 1)

        clock.advance(2)
        _ = await store.data(for: key, size: .thumb, persist: false)
        XCTAssertEqual(client.calls, 2)
    }

    func testAFailureOnlyBlocksItsOwnKeyAndSize() async {
        let client = CountingClient(data: nil)
        let store = makeStore(client: client.client, clock: TestClock())

        _ = await store.data(for: key, size: .thumb, persist: false)
        _ = await store.data(for: key, size: .detail, persist: false)
        _ = await store.data(for: otherKey, size: .thumb, persist: false)

        XCTAssertEqual(client.calls, 3)
    }

    func testABodyThatIsNotAnImageCountsAsAFailure() async {
        let client = CountingClient(data: Data("<html>".utf8))
        let store = makeStore(client: client.client, clock: TestClock())

        _ = await store.data(for: key, size: .thumb, persist: false)
        _ = await store.data(for: key, size: .thumb, persist: false)

        XCTAssertEqual(client.calls, 1)
    }

    func testDisplayImageDoesNotRetryAFailedKeyWhileScrolling() async {
        let client = CountingClient(data: nil)
        let store = makeStore(client: client.client, clock: TestClock())

        for _ in 0..<5 { _ = await store.displayImage(for: key, size: .thumb, maxPixelSize: 88, persist: false) }

        XCTAssertEqual(client.calls, 1)
    }

    func testASuccessAfterTheRetryWindowClearsTheFailure() async throws {
        let client = CountingClient(data: nil)
        let clock = TestClock()
        let store = makeStore(client: client.client, clock: clock)
        _ = await store.data(for: key, size: .thumb, persist: false)

        client.data = try jpeg(width: 80, height: 100)
        clock.advance(61)
        let recovered = await store.data(for: key, size: .thumb, persist: false)
        let again = await store.data(for: key, size: .thumb, persist: false)

        XCTAssertNotNil(recovered)
        XCTAssertNotNil(again)
        XCTAssertEqual(client.calls, 2)
    }

    // MARK: Cutout storage (D10-D12)
    //
    // Measured 2026-12-17 on 6 real Open Food Facts photos: PNG cutouts averaged 5.9x the 400 px source JPEG
    // (docs/evidence/food-photo-client/README.md), over the 3x gate, so cutouts are stored as HEIC.
    // D10. A cutout encodes to something much smaller than its PNG and keeps its transparency.
    // D11. A new cutout is stored under a .heic name.
    // D12. A cutout.png or <stem>.png written by an earlier version is still read.

    func testCutoutEncodingKeepsAlphaAndIsSmallerThanPNG() throws {
        let source = try XCTUnwrap(cutoutArtwork().cgImage)

        let encoded = try XCTUnwrap(FoodCutoutGenerator.encodeCutout(source))
        let pngSize = try XCTUnwrap(cutoutArtwork().pngData()).count

        XCTAssertLessThan(encoded.count, pngSize)
        let decoded = try XCTUnwrap(FoodImageDownsampler.downsample(encoded, maxPixelSize: 400))
        XCTAssertEqual(decoded.width, source.width)
        XCTAssertEqual(alpha(of: decoded, x: 2, y: 2), 0, "the corner must stay transparent")
        XCTAssertGreaterThan(alpha(of: decoded, x: decoded.width / 2, y: decoded.height / 2), 250)
    }

    func testNewCutoutIsStoredWithAHeicName() async throws {
        let store = makeStore(client: .failing)
        let cutout = try png(width: 40, height: 40)

        await store.storeCutout(cutout, for: key)

        let folder = directory.appending(path: "cache/cutout")
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appending(path: "\(key.fileStem).heic").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.appending(path: "\(key.fileStem).png").path))
    }

    func testCutoutsWrittenAsPNGByAnEarlierVersionAreStillRead() async throws {
        let legacy = try png(width: 40, height: 40)
        let folder = directory.appending(path: "cache/cutout")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try legacy.write(to: folder.appending(path: "\(key.fileStem).png"))
        let store = makeStore(client: .failing)

        let state = await store.cutoutState(for: key)

        XCTAssertEqual(state, .cutout(legacy))
    }

    // MARK: Helpers

    private func cutoutArtwork() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: 300, height: 240), format: format).image { context in
            let colors = [UIColor.systemRed.cgColor, UIColor.systemYellow.cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            context.cgContext.addEllipse(in: CGRect(x: 30, y: 20, width: 240, height: 200))
            context.cgContext.clip()
            context.cgContext.drawLinearGradient(
                gradient, start: .zero, end: CGPoint(x: 300, y: 240), options: [])
        }
    }

    private func alpha(of image: CGImage, x: Int, y: Int) -> Int {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
        return Int(pixel[3])
    }

    private func makeStore(
        client: FoodImageClient, clock: TestClock = TestClock(),
        makeCutout: @escaping @Sendable (FoodImageKey, Data) -> Data? = { _, _ in nil }
    ) -> FoodImageStore {
        FoodImageStore(
            locations: .init(
                pinned: directory.appending(path: "pinned", directoryHint: .isDirectory),
                cache: directory.appending(path: "cache", directoryHint: .isDirectory)),
            client: client, retryAfter: 60, now: { clock.now }, makeCutout: makeCutout)
    }

    private func render(width: Int, height: Int) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            UIColor.systemRed.setFill()
            context.fill(CGRect(x: width / 4, y: height / 4, width: width / 2, height: height / 2))
        }
    }

    private func jpeg(width: Int, height: Int) throws -> Data {
        try XCTUnwrap(render(width: width, height: height).jpegData(compressionQuality: 0.8))
    }

    private func png(width: Int, height: Int) throws -> Data {
        try XCTUnwrap(render(width: width, height: height).pngData())
    }
}

private final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current = Date(timeIntervalSince1970: 1_000_000)

    var now: Date { lock.withLock { current } }

    func advance(_ seconds: TimeInterval) { lock.withLock { current = current.addingTimeInterval(seconds) } }
}

private final class CountingClient: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    private var payload: Data?

    init(data: Data?) { payload = data }

    var data: Data? {
        get { lock.withLock { payload } }
        set { lock.withLock { payload = newValue } }
    }

    var calls: Int { lock.withLock { count } }

    var client: FoodImageClient {
        FoodImageClient { [self] _, _ in
            lock.withLock { count += 1 }
            guard let data else { throw URLError(.notConnectedToInternet) }
            return data
        }
    }
}

private extension FoodImageClient {
    static let failing = FoodImageClient { _, _ in throw URLError(.notConnectedToInternet) }
}

private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var current = false

    var value: Bool {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }
}
