import SwiftUI

/// The large photo at the top of a food detail screen, with the Open Food Facts credit the CC BY-SA license requires.
/// It shows the product cutout when Vision produced a trustworthy one, and the original photo otherwise.
struct FoodHeroImageView: View {
    static let creditText = "Photo: Open Food Facts contributors, CC BY-SA 4.0"
    static let adaptedText = "Background removed"

    let imageKey: String
    let name: String

    private static let stageHeight: CGFloat = 220
    private static let cutoutPadding: CGFloat = 20

    /// The hero is as wide on every open, so the last measured width lets a reopened food find its decoded photo in
    /// memory on the first frame, before this view has been measured. Only the main actor reads or writes it.
    private static var lastMeasuredWidth: CGFloat = 0

    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = FoodHeroModel()
    @State private var width = FoodHeroImageView.lastMeasuredWidth

    var body: some View {
        let phase = displayedPhase
        VStack(spacing: 10) {
            stage(phase)
            creditArea(phase)
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) {
            width = $0
            Self.lastMeasuredWidth = $0
        }
        .task(id: request) { await load(request) }
    }

    private var request: FoodHeroRequest {
        FoodHeroRequest(imageKey: imageKey, pixelSize: pixelSize)
    }

    /// The photo is fitted inside the stage, so its long edge never needs more than the wider side. Zero until the
    /// stage has been measured, which holds the load back so the photo is decoded once, at the right size.
    private var pixelSize: Int {
        width > 0 ? FoodImageDownsampler.pixelSize(points: max(width, Self.stageHeight), scale: displayScale) : 0
    }

    private var previewPixelSize: Int {
        FoodImageDownsampler.pixelSize(points: FoodThumbnailView.side, scale: displayScale)
    }

    /// Until the load for this food has begun, the first frame comes straight from memory.
    private var displayedPhase: FoodHeroPhase {
        if model.request?.imageKey == imageKey { return model.phase }
        guard let key = FoodImageKey(imageKey) else { return .unavailable }
        return FoodImageStore.shared.heroOpeningPhase(for: key, pixelSize: pixelSize, previewPixelSize: previewPixelSize)
    }

    private func stage(_ phase: FoodHeroPhase) -> some View {
        ZStack {
            // A fixed light stage so cutouts look the same in light and dark mode.
            Color(white: 0.96)
            switch phase {
            case .measuring, .unavailable:
                placeholder
            case .loading(let preview):
                if let preview { fitted(preview, padding: 0) } else { placeholder }
            case .photo(let photo, _, let cutout):
                // The photo stays underneath so the cutout can fade in over it.
                fitted(photo, padding: 0)
                    .opacity(cutout.image == nil ? 1 : 0)
                if let cutoutImage = cutout.image {
                    fitted(cutoutImage, padding: Self.cutoutPadding)
                        .transition(.opacity)
                }
            }
        }
        .frame(height: Self.stageHeight)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("food-hero-stage")
    }

    private var placeholder: some View {
        FoodPlaceholderGlyph(placeholder: .resolve(name: name), emojiSize: 72)
    }

    private func fitted(_ image: CGImage, padding: CGFloat) -> some View {
        Image(decorative: image, scale: displayScale)
            .resizable()
            .scaledToFit()
            .padding(padding)
    }

    /// Always as tall as the longest credit, so nothing below the stage moves when the photo or the cutout arrives.
    private func creditArea(_ phase: FoodHeroPhase) -> some View {
        let credit = credit(for: phase)
        return ZStack(alignment: .top) {
            Text(Self.longestCredit)
                .hidden()
                .accessibilityHidden(true)
            if let credit { Text(credit) }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("food-hero-credit")
    }

    private static let longestCredit = "\(creditText). \(adaptedText)."

    private func credit(for phase: FoodHeroPhase) -> String? {
        guard case .photo(_, _, let cutout) = phase else { return nil }
        return cutout.image == nil ? Self.creditText : Self.longestCredit
    }

    private func load(_ request: FoodHeroRequest) async {
        let store = FoodImageStore.shared
        guard let key = FoodImageKey(request.imageKey) else { return }

        model.begin(
            request,
            opening: store.heroOpeningPhase(for: key, pixelSize: request.pixelSize, previewPixelSize: previewPixelSize))
        guard request.pixelSize > 0 else { return }

        guard let loaded = await store.heroPhoto(for: key, maxPixelSize: request.pixelSize) else {
            model.apply(.photoFailed, from: request)
            return
        }
        model.apply(.photoLoaded(loaded.image, loaded.source), from: request)

        // A cutout is only made from the detail photo; a thumbnail stands in when that photo cannot be had.
        guard loaded.source == .detail else { return }
        let cutout = await store.heroCutout(for: key, maxPixelSize: request.pixelSize)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            model.apply(.cutoutLoaded(cutout), from: request)
        }
    }
}

private extension FoodHeroPhase.Cutout {
    var image: CGImage? {
        if case .ready(let image) = self { image } else { nil }
    }
}
