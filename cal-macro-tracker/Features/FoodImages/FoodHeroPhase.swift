import CoreGraphics

/// What a hero load was asked for. Events carry it so an answer to an older request can be told apart from the current one.
nonisolated struct FoodHeroRequest: Equatable, Sendable {
    let imageKey: String
    let pixelSize: Int
}

/// What the hero stage shows. Images compare by identity.
nonisolated enum FoodHeroPhase: Equatable {
    enum Source: Equatable, Sendable {
        case detail
        case thumbnailFallback
    }

    enum Cutout: Equatable {
        case pending
        case rejected
        case ready(CGImage)

        static func == (lhs: Cutout, rhs: Cutout) -> Bool {
            switch (lhs, rhs) {
            case (.pending, .pending), (.rejected, .rejected): true
            case (.ready(let lhs), .ready(let rhs)): lhs === rhs
            default: false
            }
        }
    }

    /// The width is not known yet, so no pixel size can be asked for.
    case measuring
    /// `preview` is the home thumbnail, when it is still in memory.
    case loading(preview: CGImage?)
    case photo(CGImage, source: Source, cutout: Cutout)
    case unavailable

    static func == (lhs: FoodHeroPhase, rhs: FoodHeroPhase) -> Bool {
        switch (lhs, rhs) {
        case (.measuring, .measuring), (.unavailable, .unavailable): true
        case (.loading(let lhs), .loading(let rhs)): lhs === rhs
        case (.photo(let lhsImage, let lhsSource, let lhsCutout), .photo(let rhsImage, let rhsSource, let rhsCutout)):
            lhsImage === rhsImage && lhsSource == rhsSource && lhsCutout == rhsCutout
        default: false
        }
    }

    /// The first frame of a request, from what memory already holds.
    static func opening(measured: Bool, photo: CGImage?, cutout: CGImage?, preview: CGImage?) -> FoodHeroPhase {
        guard measured else { return .measuring }
        guard let photo else { return .loading(preview: preview) }
        return .photo(photo, source: .detail, cutout: cutout.map { .ready($0) } ?? .pending)
    }
}

nonisolated enum FoodHeroEvent {
    case photoLoaded(CGImage, FoodHeroPhase.Source)
    case photoFailed
    /// Nil when the photo has no trustworthy cutout.
    case cutoutLoaded(CGImage?)
}

nonisolated struct FoodHeroLoadedPhoto {
    let image: CGImage
    let source: FoodHeroPhase.Source
}

/// The current request and the phase it is in. A late answer to an older request changes nothing, a failure never
/// removes a photo that is showing, and a detail photo is never replaced by a thumbnail.
nonisolated struct FoodHeroModel: Equatable {
    private(set) var request: FoodHeroRequest?
    private(set) var phase: FoodHeroPhase

    init(phase: FoodHeroPhase = .measuring) {
        self.phase = phase
    }

    /// Makes `request` the current one. A photo of the same food stays up while its next size loads; a different
    /// food starts from `opening`, never from the previous food's photo.
    mutating func begin(_ request: FoodHeroRequest, opening: FoodHeroPhase) {
        let keepsPhoto: Bool
        if case .photo = phase { keepsPhoto = self.request?.imageKey == request.imageKey } else { keepsPhoto = false }

        self.request = request
        if !keepsPhoto { phase = opening }
    }

    mutating func apply(_ event: FoodHeroEvent, from request: FoodHeroRequest) {
        guard request == self.request else { return }

        switch event {
        case .photoLoaded(let image, let source):
            showPhoto(image, source: source)
        case .photoFailed:
            if case .loading = phase { phase = .unavailable }
        case .cutoutLoaded(let cutout):
            if case .photo(let photo, .detail, _) = phase {
                phase = .photo(photo, source: .detail, cutout: cutout.map { .ready($0) } ?? .rejected)
            }
        }
    }

    private mutating func showPhoto(_ image: CGImage, source: FoodHeroPhase.Source) {
        switch phase {
        case .loading, .unavailable:
            phase = .photo(image, source: source, cutout: .pending)
        case .photo(_, let current, let cutout):
            if current == .detail && source == .thumbnailFallback { return }
            phase = .photo(image, source: source, cutout: source == current ? cutout : .pending)
        case .measuring:
            break
        }
    }
}

extension FoodImageStore {
    /// The hero's first frame, read from memory without waiting: the decoded photo and cutout at exactly this pixel
    /// size, else the home thumbnail as a preview.
    nonisolated func heroOpeningPhase(for key: FoodImageKey, pixelSize: Int, previewPixelSize: Int) -> FoodHeroPhase {
        .opening(
            measured: pixelSize > 0,
            photo: heroMemoryCache.image(for: key, pixelSize: pixelSize, kind: .detail),
            cutout: heroMemoryCache.image(for: key, pixelSize: pixelSize, kind: .cutout),
            preview: memoryCache.image(for: key, pixelSize: previewPixelSize))
    }
}
