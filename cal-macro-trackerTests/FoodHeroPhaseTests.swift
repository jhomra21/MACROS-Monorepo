import UIKit
import XCTest
@testable import cal_macro_tracker

// Explicit hero phases, instant reopen and the thumbnail first frame.
//
// Failure list:
// H1. Measuring, loading, photo (pending / rejected / ready cutout) and unavailable are separate phases.
// H2. An event from a request that is no longer current (other pixel size or other key) changes nothing.
// H3. A failure never replaces a photo that is showing, but does end loading.
// H4. A thumbnail-fallback photo is upgraded by a detail photo; a detail photo is never downgraded.
// H5. A cutout only attaches to a detail photo; pending and rejected are different states.
// H6. A new request for the same key keeps the photo; a new key never keeps the old key's photo.
// H7. Reopening reads decoded photos and cutouts from memory synchronously, at the same pixel size only.
// H8. Thumbnail-sized, detail-sized and cutout-sized entries never serve each other.
// H9. A thumbnail view shows the cached image on its first frame and never a photo of another key.
final class FoodHeroPhaseTests: XCTestCase {
    private let key = FoodImageKey("000/000/000/0000/front_en.4")!
    private let otherKey = FoodImageKey("000/000/000/0000/front_fr.9")!
    private var directory: URL!

    private let request = FoodHeroRequest(imageKey: "000/000/000/0000/front_en.4", pixelSize: 600)
    private let otherSize = FoodHeroRequest(imageKey: "000/000/000/0000/front_en.4", pixelSize: 900)
    private let otherImage = FoodHeroRequest(imageKey: "000/000/000/0000/front_fr.9", pixelSize: 600)

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("FoodHeroPhaseTests-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: Transitions (H1)

    func testMeasuringOpensIntoLoadingOnceTheWidthIsKnown() {
        var model = FoodHeroModel(phase: .measuring)

        model.begin(request, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))

        XCTAssertEqual(model.phase, .loading(preview: nil))
    }

    func testLoadingBecomesADetailPhotoWithAPendingCutout() {
        let photo = image(10)
        var model = loading()

        model.apply(.photoLoaded(photo, .detail), from: request)

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .pending))
    }

    func testLoadingKeepsItsPreviewUntilThePhotoArrives() {
        let preview = image(5)
        var model = FoodHeroModel(phase: .measuring)
        model.begin(request, opening: .opening(measured: true, photo: nil, cutout: nil, preview: preview))

        XCTAssertEqual(model.phase, .loading(preview: preview))
    }

    func testLoadingBecomesUnavailableWhenThereIsNoPhoto() {
        var model = loading()

        model.apply(.photoFailed, from: request)

        XCTAssertEqual(model.phase, .unavailable)
    }

    func testAPendingCutoutBecomesReady() {
        let photo = image(10)
        let cutout = image(11)
        var model = loading()
        model.apply(.photoLoaded(photo, .detail), from: request)

        model.apply(.cutoutLoaded(cutout), from: request)

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .ready(cutout)))
    }

    func testARejectedCutoutIsDifferentFromAPendingOne() {
        let photo = image(10)
        var model = loading()
        model.apply(.photoLoaded(photo, .detail), from: request)
        let pending = model.phase

        model.apply(.cutoutLoaded(nil), from: request)

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .rejected))
        XCTAssertNotEqual(model.phase, pending)
    }

    func testMeasuringIgnoresEventsThatCannotBelongToIt() {
        var model = FoodHeroModel(phase: .measuring)

        model.apply(.photoFailed, from: request)
        model.apply(.photoLoaded(image(1), .detail), from: request)

        XCTAssertEqual(model.phase, .measuring)
    }

    // MARK: Stale requests (H2)

    func testEventsFromAnOlderPixelSizeAreIgnored() {
        var model = loading()
        model.begin(otherSize, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))

        model.apply(.photoLoaded(image(10), .detail), from: request)

        XCTAssertEqual(model.phase, .loading(preview: nil))
    }

    func testEventsFromAnOlderKeyAreIgnored() {
        var model = loading()
        model.begin(otherImage, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))

        model.apply(.photoLoaded(image(10), .detail), from: request)
        model.apply(.photoFailed, from: request)

        XCTAssertEqual(model.phase, .loading(preview: nil))
    }

    func testAStaleCutoutDoesNotLandOnANewKeysPhoto() {
        let photo = image(10)
        var model = loading()
        model.apply(.photoLoaded(image(9), .detail), from: request)
        model.begin(otherImage, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))
        model.apply(.photoLoaded(photo, .detail), from: otherImage)

        model.apply(.cutoutLoaded(image(11)), from: request)

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .pending))
    }

    // MARK: Failures (H3)

    func testAFailureAfterAPhotoKeepsThePhoto() {
        let photo = image(10)
        var model = loading()
        model.apply(.photoLoaded(photo, .detail), from: request)

        model.apply(.photoFailed, from: request)

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .pending))
    }

    func testALaterRequestThatFailsKeepsThePhotoOfTheSameKey() {
        let photo = image(10)
        var model = loading()
        model.apply(.photoLoaded(photo, .detail), from: request)
        model.begin(otherSize, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))

        model.apply(.photoFailed, from: otherSize)

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .pending))
    }

    // MARK: Fallback and upgrade (H4, H5)

    func testAThumbnailFallbackIsUpgradedByTheDetailPhoto() {
        let fallback = image(10)
        let detail = image(20)
        var model = loading()
        model.apply(.photoLoaded(fallback, .thumbnailFallback), from: request)
        XCTAssertEqual(model.phase, .photo(fallback, source: .thumbnailFallback, cutout: .pending))

        model.apply(.photoLoaded(detail, .detail), from: request)

        XCTAssertEqual(model.phase, .photo(detail, source: .detail, cutout: .pending))
    }

    func testADetailPhotoIsNeverDowngradedToAThumbnail() {
        let detail = image(20)
        var model = loading()
        model.apply(.photoLoaded(detail, .detail), from: request)

        model.apply(.photoLoaded(image(10), .thumbnailFallback), from: request)

        XCTAssertEqual(model.phase, .photo(detail, source: .detail, cutout: .pending))
    }

    func testACutoutNeverAttachesToAThumbnailFallback() {
        let fallback = image(10)
        var model = loading()
        model.apply(.photoLoaded(fallback, .thumbnailFallback), from: request)

        model.apply(.cutoutLoaded(image(11)), from: request)

        XCTAssertEqual(model.phase, .photo(fallback, source: .thumbnailFallback, cutout: .pending))
    }

    func testACutoutIsIgnoredWhileNothingIsShown() {
        var model = loading()

        model.apply(.cutoutLoaded(image(11)), from: request)

        XCTAssertEqual(model.phase, .loading(preview: nil))
    }

    // MARK: New requests (H6)

    func testANewPixelSizeForTheSameKeyKeepsThePhotoAndItsCutout() {
        let photo = image(10)
        let cutout = image(11)
        var model = loading()
        model.apply(.photoLoaded(photo, .detail), from: request)
        model.apply(.cutoutLoaded(cutout), from: request)

        model.begin(otherSize, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))

        XCTAssertEqual(model.phase, .photo(photo, source: .detail, cutout: .ready(cutout)))
    }

    func testANewKeyNeverKeepsTheOldKeysPhoto() {
        let preview = image(5)
        var model = loading()
        model.apply(.photoLoaded(image(10), .detail), from: request)

        model.begin(otherImage, opening: .opening(measured: true, photo: nil, cutout: nil, preview: preview))

        XCTAssertEqual(model.phase, .loading(preview: preview))
    }

    // MARK: Opening from memory (H7)

    func testOpeningShowsTheCutoutWhenOneIsCached() {
        let photo = image(10)
        let cutout = image(11)

        let phase = FoodHeroPhase.opening(measured: true, photo: photo, cutout: cutout, preview: image(5))

        XCTAssertEqual(phase, .photo(photo, source: .detail, cutout: .ready(cutout)))
    }

    func testOpeningShowsThePhotoWithAPendingCutoutWhenOnlyThePhotoIsCached() {
        let photo = image(10)

        let phase = FoodHeroPhase.opening(measured: true, photo: photo, cutout: nil, preview: nil)

        XCTAssertEqual(phase, .photo(photo, source: .detail, cutout: .pending))
    }

    func testOpeningIsMeasuringUntilTheWidthIsKnown() {
        XCTAssertEqual(
            FoodHeroPhase.opening(measured: false, photo: image(10), cutout: nil, preview: image(5)), .measuring)
    }

    func testReopeningReadsTheDecodedPhotoAndCutoutFromMemory() async throws {
        let cutoutData = try png(width: 200, height: 160)
        let store = makeStore(
            client: CountingClient(data: try jpeg(width: 400, height: 500)).client, makeCutout: { _, _ in cutoutData })
        let loadedPhoto = await store.heroPhoto(for: key, maxPixelSize: 100)
        let loadedCutout = await store.heroCutout(for: key, maxPixelSize: 100)
        let photo = try XCTUnwrap(loadedPhoto)
        let cutout = try XCTUnwrap(loadedCutout)

        let phase = store.heroOpeningPhase(for: key, pixelSize: 100, previewPixelSize: 88)

        XCTAssertEqual(phase, .photo(photo.image, source: .detail, cutout: .ready(cutout)))
    }

    func testReopeningMissesAtADifferentPixelSize() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg(width: 400, height: 500)).client)
        _ = await store.heroPhoto(for: key, maxPixelSize: 100)

        let phase = store.heroOpeningPhase(for: key, pixelSize: 200, previewPixelSize: 88)

        XCTAssertEqual(phase, .loading(preview: nil))
    }

    func testAThumbnailFallbackIsNotRememberedAsTheDetailPhoto() async throws {
        let thumb = try jpeg(width: 200, height: 250)
        let store = makeStore(
            client: FoodImageClient { _, size in
                guard size == .thumb else { throw URLError(.timedOut) }
                return thumb
            })

        let loaded = await store.heroPhoto(for: key, maxPixelSize: 100)

        XCTAssertEqual(loaded?.source, .thumbnailFallback)
        XCTAssertEqual(store.heroOpeningPhase(for: key, pixelSize: 100, previewPixelSize: 88), .loading(preview: nil))
    }

    func testLoadingShowsTheHomeThumbnailFromMemoryAsAPreview() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg(width: 400, height: 500)).client)
        let thumbnail = await store.displayImage(for: key, size: .thumb, maxPixelSize: 88, persist: false)

        let phase = store.heroOpeningPhase(for: key, pixelSize: 600, previewPixelSize: 88)

        XCTAssertEqual(phase, .loading(preview: thumbnail))
    }

    // MARK: Cache kinds (H8)

    func testEachKindOfCachedImageServesOnlyItself() throws {
        let cache = FoodImageMemoryCache(totalCostLimit: 1_000_000)
        let photo = image(10)

        cache.insert(photo, for: key, pixelSize: 100, kind: .detail)

        XCTAssertTrue(cache.image(for: key, pixelSize: 100, kind: .detail) === photo)
        XCTAssertNil(cache.image(for: key, pixelSize: 100, kind: .thumb))
        XCTAssertNil(cache.image(for: key, pixelSize: 100, kind: .cutout))
        XCTAssertNil(cache.image(for: key, pixelSize: 200, kind: .detail))
    }

    func testHeroCacheIsBoundedToAboutSixteenMegabytes() {
        XCTAssertEqual(FoodImageMemoryCache.heroByteLimit, 16 * 1_024 * 1_024)
    }

    // MARK: Thumbnail first frame (H9)

    func testAThumbnailShowsTheCachedImageOnItsFirstFrame() {
        let cached = image(10)

        XCTAssertTrue(FoodThumbnailImage.visible(cached: cached, loaded: nil, for: key) === cached)
    }

    func testAThumbnailKeepsItsLoadedImageForTheSameKey() {
        let loaded = image(10)

        let visible = FoodThumbnailImage.visible(
            cached: nil, loaded: FoodThumbnailImage(key: key, image: loaded), for: key)

        XCTAssertTrue(visible === loaded)
    }

    func testAThumbnailNeverShowsAPhotoThatBelongsToAnotherKey() {
        let loaded = FoodThumbnailImage(key: key, image: image(10))

        XCTAssertNil(FoodThumbnailImage.visible(cached: nil, loaded: loaded, for: otherKey))
        XCTAssertNil(FoodThumbnailImage.visible(cached: nil, loaded: loaded, for: nil))
    }

    // MARK: Helpers

    private func loading() -> FoodHeroModel {
        var model = FoodHeroModel(phase: .measuring)
        model.begin(request, opening: .opening(measured: true, photo: nil, cutout: nil, preview: nil))
        return model
    }

    /// Each call makes a new image, so identity comparison tells them apart.
    private func image(_ side: Int) -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            UIColor.systemRed.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        }.cgImage!
    }

    private func makeStore(
        client: FoodImageClient,
        makeCutout: @escaping @Sendable (FoodImageKey, Data) -> Data? = { _, _ in nil }
    ) -> FoodImageStore {
        FoodImageStore(
            locations: .init(
                pinned: directory.appending(path: "pinned", directoryHint: .isDirectory),
                cache: directory.appending(path: "cache", directoryHint: .isDirectory)),
            client: client, makeCutout: makeCutout)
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

private final class CountingClient: @unchecked Sendable {
    private let payload: Data

    init(data: Data) { payload = data }

    var client: FoodImageClient {
        FoodImageClient { [payload] _, _ in payload }
    }
}
