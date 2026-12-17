import CoreGraphics
import Foundation
import ImageIO
import SwiftData

/// Disk store for food photos. Photos that belong to a saved food or a logged entry are pinned in Application Support
/// so they render offline; search-only photos live in Caches, which the system may purge.
actor FoodImageStore {
    nonisolated struct Locations: Sendable {
        let pinned: URL
        let cache: URL

        static let live = Locations(
            pinned: URL.applicationSupportDirectory.appending(path: "FoodImages", directoryHint: .isDirectory),
            cache: URL.cachesDirectory.appending(path: "FoodImages", directoryHint: .isDirectory)
        )
    }

    nonisolated enum CutoutState: Equatable, Sendable {
        case unknown
        case rejected
        case cutout(Data)
    }

    static let maximumCacheBytes = 50 * 1_024 * 1_024

    /// New cutouts are HEIC with alpha, several times smaller than the PNGs earlier versions wrote.
    private static let cutoutExtension = "heic"
    private static let legacyCutoutExtensions = ["png"]

    /// A folder this young may belong to a food that is being logged right now, so orphan removal leaves it alone.
    private static let orphanGracePeriod: TimeInterval = 600

    @MainActor static let shared: FoodImageStore = {
        #if DEBUG
        if let fixture = UITestFixture.current, let store = fixture.makeFoodImageStore() {
            return store
        }
        #endif
        return FoodImageStore(locations: .live, client: .live)
    }()

    private let locations: Locations
    private let client: FoodImageClient
    private let makeCutout: @Sendable (FoodImageKey, Data) -> Data?
    private let retryAfter: TimeInterval
    private let now: @Sendable () -> Date
    private var downloads: [String: Task<Data?, Never>] = [:]
    /// When each photo last failed to download, so a row that scrolls back into view does not ask again at once.
    private var failures: [String: Date] = [:]

    nonisolated let memoryCache = FoodImageMemoryCache()
    /// Decoded hero photos and cutouts, so reopening a food shows them on the first frame.
    nonisolated let heroMemoryCache = FoodImageMemoryCache(totalCostLimit: FoodImageMemoryCache.heroByteLimit)

    init(
        locations: Locations,
        client: FoodImageClient,
        retryAfter: TimeInterval = 60,
        now: @escaping @Sendable () -> Date = { .now },
        makeCutout: @escaping @Sendable (FoodImageKey, Data) -> Data? = { FoodCutoutGenerator.cutoutData(from: $1) }
    ) {
        self.locations = locations
        self.client = client
        self.makeCutout = makeCutout
        self.retryAfter = retryAfter
        self.now = now
    }

    /// Returns the stored photo, downloading it when missing. `persist` pins it for a saved or logged food.
    func data(for key: FoodImageKey, size: FoodImageClient.Size, persist: Bool) async -> Data? {
        if let data = readImage(at: pinnedURL(key, size)) { return data }

        if let data = readImage(at: cacheURL(key, size)) {
            guard persist else { return data }
            write(data, to: pinnedURL(key, size), pinned: true)
            try? FileManager.default.removeItem(at: cacheURL(key, size))
            return data
        }

        let id = key.fileStem + size.rawValue

        if let running = downloads[id] { return await running.value }
        if let failedAt = failures[id], now().timeIntervalSince(failedAt) < retryAfter { return nil }

        let task = Task { await download(key, size: size, persist: persist) }
        downloads[id] = task
        let data = await task.value
        downloads[id] = nil
        return data
    }

    /// The photo decoded at `maxPixelSize`, ready to draw. Nil when missing, offline or corrupt.
    /// Thumbnails are kept decoded in `memoryCache`; hero sizes live in `heroMemoryCache` (see `heroPhoto`).
    func displayImage(for key: FoodImageKey, size: FoodImageClient.Size, maxPixelSize: Int, persist: Bool) async -> CGImage? {
        let cacheable = size == .thumb
        if cacheable, let cached = memoryCache.image(for: key, pixelSize: maxPixelSize) { return cached }

        guard let data = await data(for: key, size: size, persist: persist) else { return nil }
        guard let image = await Self.decode(data, maxPixelSize: maxPixelSize) else {
            discardUndecodable(key, size: size)
            return nil
        }

        if cacheable { memoryCache.insert(image, for: key, pixelSize: maxPixelSize) }
        return image
    }

    /// The detail photo alone, so a hero can show it while the cutout is still being made. When the detail photo
    /// cannot be had (offline, or the photo host is down) the stored thumbnail stands in rather than a placeholder.
    /// Only detail photos are kept in `heroMemoryCache`, so a fallback never stands in for a later detail photo.
    func heroPhoto(for key: FoodImageKey, maxPixelSize: Int) async -> FoodHeroLoadedPhoto? {
        if let cached = heroMemoryCache.image(for: key, pixelSize: maxPixelSize, kind: .detail) {
            return FoodHeroLoadedPhoto(image: cached, source: .detail)
        }

        if let data = await data(for: key, size: .detail, persist: false) {
            if let photo = await Self.decode(data, maxPixelSize: maxPixelSize) {
                heroMemoryCache.insert(photo, for: key, pixelSize: maxPixelSize, kind: .detail)
                return FoodHeroLoadedPhoto(image: photo, source: .detail)
            }
            discardUndecodable(key, size: .detail)
        }

        guard let thumb = await data(for: key, size: .thumb, persist: false),
            let image = await Self.decode(thumb, maxPixelSize: maxPixelSize)
        else { return nil }
        return FoodHeroLoadedPhoto(image: image, source: .thumbnailFallback)
    }

    /// The cutout of the detail photo, made once. Nil when the original photo should be shown.
    func heroCutout(for key: FoodImageKey, maxPixelSize: Int) async -> CGImage? {
        if let cached = heroMemoryCache.image(for: key, pixelSize: maxPixelSize, kind: .cutout) { return cached }

        guard let data = await data(for: key, size: .detail, persist: false),
            let cutoutData = await cutout(for: key, photo: data),
            let image = await Self.decode(cutoutData, maxPixelSize: maxPixelSize)
        else { return nil }
        heroMemoryCache.insert(image, for: key, pixelSize: maxPixelSize, kind: .cutout)
        return image
    }

    func pin(_ key: FoodImageKey) async {
        for size in FoodImageClient.Size.allCases {
            _ = await data(for: key, size: size, persist: true)
        }
    }

    func cutoutState(for key: FoodImageKey) -> CutoutState {
        for directory in [pinnedDirectory(key), cacheCutoutDirectory] {
            for fileExtension in [Self.cutoutExtension] + Self.legacyCutoutExtensions {
                if let data = readImage(at: cutoutURL(in: directory, key, fileExtension)) { return .cutout(data) }
            }
            if FileManager.default.fileExists(atPath: rejectedURL(in: directory, key).path) { return .rejected }
        }
        return .unknown
    }

    /// The product cutout for a photo, made once. Nil means the original photo should be shown.
    func cutout(for key: FoodImageKey, photo: Data) async -> Data? {
        switch cutoutState(for: key) {
        case .cutout(let data): return data
        case .rejected: return nil
        case .unknown: break
        }

        let makeCutout = makeCutout
        let data = await Task.detached(priority: .utility) { makeCutout(key, photo) }.value
        storeCutout(data, for: key)
        return data
    }

    /// Stores the cutout, or a marker when it failed the quality gate, so Vision runs once per photo.
    func storeCutout(_ data: Data?, for key: FoodImageKey) {
        let pinned = FileManager.default.fileExists(atPath: pinnedDirectory(key).path)
        let directory = pinned ? pinnedDirectory(key) : cacheCutoutDirectory

        if let data {
            write(data, to: cutoutURL(in: directory, key, Self.cutoutExtension), pinned: pinned)
        } else {
            write(Data(), to: rejectedURL(in: directory, key), pinned: pinned)
        }
    }

    /// Deletes pinned photos no saved food or logged entry references, and trims the cache oldest first.
    func removeOrphans(referencedKeys: Set<String>, now: Date = .now) {
        let referenced = Set(referencedKeys.compactMap { FoodImageKey($0)?.fileStem })
        let fileManager = FileManager.default
        let folders =
            (try? fileManager.contentsOfDirectory(
                at: locations.pinned, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []

        for folder in folders where referenced.contains(folder.lastPathComponent) == false {
            let modified = (try? folder.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
            guard modified.map({ now.timeIntervalSince($0) > Self.orphanGracePeriod }) ?? true else { continue }
            try? fileManager.removeItem(at: folder)
        }

        trimCache(toBytes: Self.maximumCacheBytes)
    }

    func trimCache(toBytes limit: Int) {
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey]
        guard let enumerator = fileManager.enumerator(at: locations.cache, includingPropertiesForKeys: keys) else { return }

        var files: [(url: URL, size: Int, modified: Date)] = []
        for case let url as URL in enumerator {
            guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
            files.append((url, values.fileSize ?? 0, values.contentModificationDate ?? .distantPast))
        }

        var total = files.reduce(0) { $0 + $1.size }
        for file in files.sorted(by: { $0.modified < $1.modified }) where total > limit {
            try? fileManager.removeItem(at: file.url)
            total -= file.size
        }
    }

    // MARK: Files

    private func download(_ key: FoodImageKey, size: FoodImageClient.Size, persist: Bool) async -> Data? {
        let id = key.fileStem + size.rawValue
        guard let data = try? await client.fetch(key, size), Self.isDecodableImage(data) else {
            failures[id] = now()
            return nil
        }

        failures[id] = nil
        let url = persist ? pinnedURL(key, size) : cacheURL(key, size)
        write(data, to: url, pinned: persist)
        return data
    }

    private static func decode(_ data: Data, maxPixelSize: Int) async -> CGImage? {
        await Task.detached(priority: .userInitiated) {
            FoodImageDownsampler.downsample(data, maxPixelSize: maxPixelSize)
        }.value
    }

    /// A file that passed the header check but will not decode: delete it and hold off re-downloading for a while.
    private func discardUndecodable(_ key: FoodImageKey, size: FoodImageClient.Size) {
        try? FileManager.default.removeItem(at: pinnedURL(key, size))
        try? FileManager.default.removeItem(at: cacheURL(key, size))
        failures[key.fileStem + size.rawValue] = now()
    }

    private func readImage(at url: URL) -> Data? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        guard Self.isDecodableImage(data) else {
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        return data
    }

    private func write(_ data: Data, to url: URL, pinned: Bool) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)

        if pinned {
            // A re-downloadable cache of public photos: keep it out of iCloud and device backups.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var root = locations.pinned
            try? root.setResourceValues(values)
        }

        try? data.write(to: url, options: .atomic)
    }

    nonisolated static func isDecodableImage(_ data: Data) -> Bool {
        guard !data.isEmpty, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }
        return CGImageSourceGetCount(source) > 0 && CGImageSourceGetStatus(source) == .statusComplete
    }

    private func pinnedDirectory(_ key: FoodImageKey) -> URL {
        locations.pinned.appending(path: key.fileStem, directoryHint: .isDirectory)
    }

    private var cacheCutoutDirectory: URL {
        locations.cache.appending(path: "cutout", directoryHint: .isDirectory)
    }

    private func pinnedURL(_ key: FoodImageKey, _ size: FoodImageClient.Size) -> URL {
        pinnedDirectory(key).appending(path: "\(size.rawValue).jpg")
    }

    private func cacheURL(_ key: FoodImageKey, _ size: FoodImageClient.Size) -> URL {
        locations.cache.appending(path: size.rawValue, directoryHint: .isDirectory).appending(path: "\(key.fileStem).jpg")
    }

    private func cutoutURL(in directory: URL, _ key: FoodImageKey, _ fileExtension: String) -> URL {
        directory.appending(path: directory == cacheCutoutDirectory ? "\(key.fileStem).\(fileExtension)" : "cutout.\(fileExtension)")
    }

    private func rejectedURL(in directory: URL, _ key: FoodImageKey) -> URL {
        directory.appending(path: directory == cacheCutoutDirectory ? "\(key.fileStem).none" : "cutout.none")
    }
}

extension FoodImageStore {
    /// Runs once per launch: pinned photos no food or log entry references any more are deleted.
    @MainActor
    static func removeOrphans(in container: ModelContainer) async {
        await Task.yield()

        var foodDescriptor = FetchDescriptor<FoodItem>(predicate: #Predicate { $0.imageKey != nil })
        foodDescriptor.propertiesToFetch = [\.imageKey]
        var entryDescriptor = FetchDescriptor<LogEntry>(predicate: #Predicate { $0.imageKey != nil })
        entryDescriptor.propertiesToFetch = [\.imageKey]

        let context = ModelContext(container)
        guard let foods = try? context.fetch(foodDescriptor), let entries = try? context.fetch(entryDescriptor) else { return }

        let keys = Set(foods.compactMap(\.imageKey) + entries.compactMap(\.imageKey))
        await shared.removeOrphans(referencedKeys: keys)
    }

    /// Pins a logged or saved food's photos in the background. Logging never waits for it.
    @MainActor
    static func pinInBackground(_ imageKey: String?) {
        guard let key = FoodImageKey(imageKey) else { return }
        Task { await shared.pin(key) }
    }
}
