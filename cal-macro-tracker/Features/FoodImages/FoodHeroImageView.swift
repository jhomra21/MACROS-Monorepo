import SwiftUI

/// The large photo at the top of a food detail screen, with the Open Food Facts credit the CC BY-SA license requires.
/// It shows the product cutout when Vision produced a trustworthy one, and the original photo otherwise.
struct FoodHeroImageView: View {
    static let creditText = "Photo: Open Food Facts contributors, CC BY-SA 4.0"
    static let adaptedText = "Background removed"

    let imageKey: String
    let name: String

    private static let stageHeight: CGFloat = 220

    @Environment(\.displayScale) private var displayScale
    @State private var photo: CGImage?
    @State private var cutout: CGImage?
    @State private var width: CGFloat = 0

    var body: some View {
        VStack(spacing: 10) {
            stage
            if photo != nil {
                Text(credit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
        .task(id: LoadRequest(imageKey: imageKey, pixelSize: pixelSize)) { await load() }
    }

    private struct LoadRequest: Equatable {
        let imageKey: String
        let pixelSize: Int
    }

    /// The photo is fitted inside the stage, so its long edge never needs more than the wider side. Zero until the
    /// stage has been measured, which holds the load back so the photo is decoded once, at the right size.
    private var pixelSize: Int {
        width > 0 ? FoodImageDownsampler.pixelSize(points: max(width, Self.stageHeight), scale: displayScale) : 0
    }

    private var credit: String {
        cutout == nil ? Self.creditText : "\(Self.creditText). \(Self.adaptedText)."
    }

    private var stage: some View {
        ZStack {
            // A fixed light stage so cutouts look the same in light and dark mode.
            Color(white: 0.96)
            if let displayed = cutout ?? photo {
                Image(decorative: displayed, scale: displayScale)
                    .resizable()
                    .scaledToFit()
                    .padding(cutout == nil ? 0 : 20)
            } else {
                FoodPlaceholderGlyph(placeholder: .resolve(name: name), emojiSize: 72)
            }
        }
        .frame(height: Self.stageHeight)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityHidden(true)
    }

    private func load() async {
        guard pixelSize > 0 else { return }

        guard let key = FoodImageKey(imageKey),
            let decoded = await FoodImageStore.shared.heroPhoto(for: key, maxPixelSize: pixelSize)
        else {
            photo = nil
            cutout = nil
            return
        }

        photo = decoded
        cutout = await FoodImageStore.shared.heroCutout(for: key, maxPixelSize: pixelSize)
    }
}
