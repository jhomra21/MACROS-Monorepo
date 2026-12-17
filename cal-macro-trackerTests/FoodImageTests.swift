import SwiftData
import UIKit
import XCTest
@testable import cal_macro_tracker

// Failure list A1-A17 in docs/plans/active/food-images-tracker.md.
final class FoodImageTests: XCTestCase {
    private let keyText = "000/000/000/0000/front_en.4"

    private var key: FoodImageKey { FoodImageKey(keyText)! }

    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("FoodImageTests-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: Keys and placeholders

    func testKeyAcceptsWorkerKeysAndRejectsAnythingElse() {
        XCTAssertNotNil(FoodImageKey(keyText))
        XCTAssertNotNil(FoodImageKey("000/000/000/0042/front.3"))

        let bad = [
            "", "../../etc/passwd", "https://images.openfoodfacts.org/x.jpg", "000/000/000/0000/front_en.4.400.jpg",
            "000/000/000/0000/ingredients_en.5", "000/000/000/0000/../front_en.4", "000/000/000/0000/front_en.4\n",
            "000/000/000/0000/FRONT_en.4", " 000/000/000/0000/front_en.4", "000/000/000/0000/front_en.4?x=1",
        ]
        for value in bad { XCTAssertNil(FoodImageKey(value), value) }
        XCTAssertNil(FoodImageKey(nil))
        XCTAssertNil(FoodImageKey.sanitized("../x"))
    }

    func testFileStemIsStableAndNeverContainsAPathSeparator() {
        XCTAssertEqual(key.fileStem, FoodImageKey(keyText)!.fileStem)
        XCTAssertEqual(key.fileStem.count, 32)
        XCTAssertFalse(key.fileStem.contains("/"))
        XCTAssertNotEqual(key.fileStem, FoodImageKey("000/000/000/0000/front_en.5")!.fileStem)
    }

    func testPlaceholderUsesTheFirstRecognizedWordAndFallsBackToASymbol() {
        XCTAssertEqual(FoodPlaceholder.resolve(name: "Organic Bananas"), .emoji("🍌"))
        XCTAssertEqual(FoodPlaceholder.resolve(name: "Peanut butter"), .emoji("🥜"))
        XCTAssertEqual(FoodPlaceholder.resolve(name: "Scrambled eggs"), .emoji("🥚"))
        XCTAssertEqual(FoodPlaceholder.resolve(name: "Zzyzx"), .fallbackTile)
        XCTAssertEqual(FoodPlaceholder.resolve(name: "Banana", isMeal: true), .mealTile)
        XCTAssertEqual(FoodPlaceholder.resolve(name: ""), .fallbackTile)
    }

    // MARK: Store

    func testSearchOnlyPhotoLandsInCacheAndIsReadBackWithoutTheNetwork() async throws {
        let client = CountingClient(data: try jpeg())
        let store = makeStore(client: client.client)

        let first = await store.data(for: key, size: .thumb, persist: false)
        let second = await store.data(for: key, size: .thumb, persist: false)

        XCTAssertNotNil(first)
        XCTAssertEqual(first, second)
        XCTAssertEqual(client.calls, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: cacheFile("thumb").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: pinnedFile("thumb.jpg").path))
    }

    func testLoggingMovesACachedPhotoToThePinnedFolderWithoutDownloadingAgain() async throws {
        let client = CountingClient(data: try jpeg())
        let store = makeStore(client: client.client)
        _ = await store.data(for: key, size: .thumb, persist: false)

        _ = await store.data(for: key, size: .thumb, persist: true)

        XCTAssertEqual(client.calls, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: pinnedFile("thumb.jpg").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: cacheFile("thumb").path))
    }

    func testLoggedPhotoStillRendersWhenTheNetworkIsOffAndTheStoreIsNew() async throws {
        let online = makeStore(client: CountingClient(data: try jpeg()).client)
        await online.pin(key)

        let offline = makeStore(client: .offline)
        let thumb = await offline.data(for: key, size: .thumb, persist: true)
        let detail = await offline.data(for: key, size: .detail, persist: false)

        XCTAssertNotNil(thumb)
        XCTAssertNotNil(detail)
    }

    func testOfflineClientYieldsNilSoRowsShowPlaceholders() async {
        let store = makeStore(client: .offline)

        let data = await store.data(for: key, size: .thumb, persist: false)

        XCTAssertNil(data)
    }

    func testConcurrentRequestsForOneKeyShareOneDownload() async throws {
        let client = CountingClient(data: try jpeg(), delay: .milliseconds(150))
        let store = makeStore(client: client.client)

        async let a = store.data(for: key, size: .thumb, persist: false)
        async let b = store.data(for: key, size: .thumb, persist: false)
        async let c = store.data(for: key, size: .thumb, persist: false)
        let results = await [a, b, c]

        XCTAssertEqual(client.calls, 1)
        XCTAssertTrue(results.allSatisfy { $0 != nil })
    }

    func testCorruptAndZeroByteFilesAreDeletedAndTreatedAsMissing() async throws {
        let store = makeStore(client: .offline)
        let file = cacheFile("thumb")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)

        try Data().write(to: file)
        let zero = await store.data(for: key, size: .thumb, persist: false)
        XCTAssertNil(zero)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))

        try Data("not an image".utf8).write(to: file)
        let corrupt = await store.data(for: key, size: .thumb, persist: false)
        XCTAssertNil(corrupt)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testANetworkBodyThatIsNotAnImageIsNeverStored() async {
        let store = makeStore(client: CountingClient(data: Data("<html>".utf8)).client)

        let data = await store.data(for: key, size: .detail, persist: true)

        XCTAssertNil(data)
        XCTAssertFalse(FileManager.default.fileExists(atPath: pinnedFile("detail.jpg").path))
    }

    func testPinnedFolderIsExcludedFromBackup() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg()).client)
        await store.pin(key)

        let values = try pinnedRoot.resourceValues(forKeys: [.isExcludedFromBackupKey])

        XCTAssertEqual(values.isExcludedFromBackup, true)
    }

    func testOrphanRemovalKeepsReferencedPhotosAndDeletesTheRest() async throws {
        let data = try jpeg()
        let store = makeStore(client: CountingClient(data: data).client)
        let other = FoodImageKey("000/000/000/0000/front_fr.12")!
        await store.pin(key)
        await store.pin(other)

        await store.removeOrphans(referencedKeys: [keyText, "../not-a-key"], now: .now.addingTimeInterval(3_600))

        XCTAssertTrue(FileManager.default.fileExists(atPath: pinnedFile("thumb.jpg").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: pinnedRoot.appending(path: other.fileStem).path))
    }

    func testOrphanRemovalSparesFoldersCreatedJustNow() async throws {
        let store = makeStore(client: CountingClient(data: try jpeg()).client)
        await store.pin(key)

        await store.removeOrphans(referencedKeys: [])

        XCTAssertTrue(FileManager.default.fileExists(atPath: pinnedFile("thumb.jpg").path))
    }

    func testCacheTrimDeletesOldestFilesFirst() async throws {
        let store = makeStore(client: .offline)
        let cache = directory.appending(path: "cache/thumb", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        let old = cache.appending(path: "old.jpg")
        let new = cache.appending(path: "new.jpg")
        try Data(count: 1_000).write(to: old)
        try Data(count: 1_000).write(to: new)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1)], ofItemAtPath: old.path)

        await store.trimCache(toBytes: 1_500)

        XCTAssertFalse(FileManager.default.fileExists(atPath: old.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: new.path))
    }

    // MARK: Cutout

    func testCutoutQualityGateRejectsSpecksAndWholePhotos() {
        XCTAssertFalse(FoodCutoutGenerator.accepts(coverage: 0.01))
        XCTAssertFalse(FoodCutoutGenerator.accepts(coverage: 0.99))
        XCTAssertTrue(FoodCutoutGenerator.accepts(coverage: 0.4))
    }

    func testCutoutIsMadeOnceAndAFailedGateIsRememberedSoVisionDoesNotRunAgain() async throws {
        let photo = try jpeg()
        let runs = Counter()
        let store = FoodImageStore(
            locations: locations, client: .offline,
            makeCutout: { _, _ in
                runs.increment()
                return nil
            })

        let first = await store.cutout(for: key, photo: photo)
        let second = await store.cutout(for: key, photo: photo)

        XCTAssertNil(first)
        XCTAssertNil(second)
        XCTAssertEqual(runs.value, 1)
        let state = await store.cutoutState(for: key)
        XCTAssertEqual(state, .rejected)
    }

    func testAcceptedCutoutIsStoredAndReturnedWithoutRunningVisionAgain() async throws {
        let photo = try jpeg()
        let cutout = try png()
        let runs = Counter()
        let store = FoodImageStore(
            locations: locations, client: .offline,
            makeCutout: { _, _ in
                runs.increment()
                return cutout
            })

        let first = await store.cutout(for: key, photo: photo)
        let second = await store.cutout(for: key, photo: photo)

        XCTAssertEqual(first, cutout)
        XCTAssertEqual(second, cutout)
        XCTAssertEqual(runs.value, 1)
    }

    func testVisionEitherReturnsAUsableCutoutOrNilAndNeverCrashes() throws {
        let result = FoodCutoutGenerator.cutoutData(from: try jpeg())

        if let result { XCTAssertTrue(FoodImageStore.isDecodableImage(result)) }
        XCTAssertNil(FoodCutoutGenerator.cutoutData(from: Data("nope".utf8)))
    }

    // MARK: imageKey travels end to end

    @MainActor
    func testSearchResultKeyReachesTheDraftTheFoodAndTheLogEntry() throws {
        let json = """
            {"id":"off:1","source":"openFoodFacts","externalProductID":"off:1","name":"Nutella",
            "servingDescription":"15 g","gramsPerServing":15,
            "nutrition":{"calories":80,"protein":1,"fat":4.5,"carbs":8.5},
            "requiredReviewNutrients":[],"imageKey":"\(keyText)"}
            """
        let result = try JSONDecoder().decode(RemoteSearchResult.self, from: Data(json.utf8))
        let container = try makeContainer()
        let context = container.mainContext

        let draft = result.makeDraft()
        try LogEntryRepository(modelContext: context).logFood(
            draft: draft, reusableFoodPersistenceMode: .userRequested, quantityMode: .servings, quantityAmount: 1,
            operation: "test")

        XCTAssertEqual(draft.imageKey, keyText)
        XCTAssertEqual(try context.fetch(FetchDescriptor<LogEntry>()).first?.imageKey, keyText)
        XCTAssertEqual(try context.fetch(FetchDescriptor<FoodItem>()).first?.imageKey, keyText)
    }

    @MainActor
    func testSearchResultWithoutAKeyDecodesAndHasNoImage() throws {
        let json = """
            {"id":"usda:1","source":"usda","externalProductID":"usda:1","name":"Banana",
            "servingDescription":"1 medium","nutrition":{"calories":105},"requiredReviewNutrients":[]}
            """
        let result = try JSONDecoder().decode(RemoteSearchResult.self, from: Data(json.utf8))

        XCTAssertNil(result.imageKey)
        XCTAssertNil(result.makeDraft().imageKey)
    }

    @MainActor
    func testBarcodeProductCarriesTheKeyIntoTheDraft() throws {
        let json = """
            {"code":"0000000000000","product_name":"Nutella","imageKey":"\(keyText)",
            "nutriments":{"energy-kcal_100g":539,"proteins_100g":6,"fat_100g":31,"carbohydrates_100g":58}}
            """
        let product = try JSONDecoder().decode(OpenFoodFactsProduct.self, from: Data(json.utf8))

        let draft = try BarcodeLookupMapper.makeDraft(from: product, source: .barcodeLookup)

        XCTAssertEqual(draft.imageKey, keyText)
    }

    // MARK: Backup

    @MainActor
    func testBackupRoundTripsTheKeyAndOldBackupsWithoutOneStillImport() throws {
        let food = FoodItem(
            name: "Nutella", source: .searchLookup, imageKey: keyText, servingDescription: "15 g",
            caloriesPerServing: 80, proteinPerServing: 1, fatPerServing: 4.5, carbsPerServing: 8.5)
        let encoded = try JSONEncoder().encode(BackupFood(food))
        XCTAssertEqual(try JSONDecoder().decode(BackupFood.self, from: encoded).model.imageKey, keyText)

        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["imageKey"] = nil
        let legacy = try JSONSerialization.data(withJSONObject: object)
        XCTAssertNil(try JSONDecoder().decode(BackupFood.self, from: legacy).model.imageKey)
    }

    @MainActor
    func testBackupDropsAKeyThatCouldNameAPath() throws {
        let food = FoodItem(
            name: "Nutella", source: .searchLookup, servingDescription: "15 g",
            caloriesPerServing: 80, proteinPerServing: 1, fatPerServing: 4.5, carbsPerServing: 8.5)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(BackupFood(food))) as? [String: Any])
        object["imageKey"] = "../../../etc/passwd"

        let hostile = try JSONDecoder().decode(BackupFood.self, from: JSONSerialization.data(withJSONObject: object))

        XCTAssertNil(hostile.model.imageKey)
    }

    // MARK: Helpers

    private var locations: FoodImageStore.Locations {
        .init(pinned: pinnedRoot, cache: directory.appending(path: "cache", directoryHint: .isDirectory))
    }

    private var pinnedRoot: URL { directory.appending(path: "pinned", directoryHint: .isDirectory) }

    private func pinnedFile(_ name: String) -> URL { pinnedRoot.appending(path: key.fileStem).appending(path: name) }

    private func cacheFile(_ size: String) -> URL {
        directory.appending(path: "cache/\(size)/\(key.fileStem).jpg")
    }

    private func makeStore(client: FoodImageClient) -> FoodImageStore {
        FoodImageStore(locations: locations, client: client, makeCutout: { _, _ in nil })
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: DailyGoals.self, BodyProfile.self, FoodItem.self, Meal.self, MealComponent.self,
            LoggedMealComponentSnapshot.self, LogEntry.self, WeightEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private func image() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 80, height: 100)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 80, height: 100))
            UIColor.systemRed.setFill()
            context.fill(CGRect(x: 20, y: 15, width: 40, height: 70))
        }
    }

    private func jpeg() throws -> Data { try XCTUnwrap(image().jpegData(compressionQuality: 0.8)) }

    private func png() throws -> Data { try XCTUnwrap(image().pngData()) }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var value: Int { lock.withLock { count } }

    func increment() { lock.withLock { count += 1 } }
}

private final class CountingClient: @unchecked Sendable {
    private let counter = Counter()
    private let data: Data
    private let delay: Duration

    init(data: Data, delay: Duration = .zero) {
        self.data = data
        self.delay = delay
    }

    var calls: Int { counter.value }

    var client: FoodImageClient {
        FoodImageClient { [self] _, _ in
            counter.increment()
            try await Task.sleep(for: delay)
            return data
        }
    }
}

private extension FoodImageClient {
    static let offline = FoodImageClient { _, _ in throw URLError(.notConnectedToInternet) }
}
