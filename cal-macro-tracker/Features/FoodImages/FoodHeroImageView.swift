import SwiftUI
import UIKit

/// The large photo at the top of a food detail screen, with the Open Food Facts credit the CC BY-SA license requires.
/// It shows the product cutout when Vision produced a trustworthy one, and the original photo otherwise.
struct FoodHeroImageView: View {
    static let creditText = "Photo: Open Food Facts contributors, CC BY-SA 4.0"
    static let adaptedText = "Background removed"

    let imageKey: String
    let name: String

    @State private var photo: UIImage?
    @State private var cutout: UIImage?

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
        .task(id: imageKey) { await load() }
    }

    private var credit: String {
        cutout == nil ? Self.creditText : "\(Self.creditText). \(Self.adaptedText)."
    }

    private var stage: some View {
        ZStack {
            // A fixed light stage so cutouts look the same in light and dark mode.
            Color(white: 0.96)
            if let displayed = cutout ?? photo {
                Image(uiImage: displayed)
                    .resizable()
                    .scaledToFit()
                    .padding(cutout == nil ? 0 : 20)
            } else {
                FoodPlaceholderGlyph(placeholder: .resolve(name: name), emojiSize: 72)
            }
        }
        .frame(height: 220)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityHidden(true)
    }

    private func load() async {
        guard let key = FoodImageKey(imageKey),
            let data = await FoodImageStore.shared.data(for: key, size: .detail, persist: false),
            let decoded = UIImage(data: data)
        else {
            photo = nil
            cutout = nil
            return
        }

        photo = decoded

        if let cutoutData = await FoodImageStore.shared.cutout(for: key, photo: data) {
            cutout = UIImage(data: cutoutData)
        }
    }
}
