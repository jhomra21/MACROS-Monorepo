import SwiftUI

/// Hero, title and subtitle shared by every onboarding step so they sit in the same place at the same size.
struct OnboardingHeader<Hero: View>: View {
    let title: String
    let subtitle: String?
    @ViewBuilder let hero: () -> Hero

    var body: some View {
        VStack(spacing: 0) {
            hero().accessibilityHidden(true)
            Text(title)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 16)
            if let subtitle {
                Text(subtitle).font(.body).foregroundStyle(.secondary).padding(.top, 8)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
    }
}

struct OnboardingHeaderSymbol: View {
    let symbol: String
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 44

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .medium))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.tint)
    }
}

extension OnboardingHeader where Hero == OnboardingHeaderSymbol {
    init(symbol: String, title: String, subtitle: String?) {
        self.init(title: title, subtitle: subtitle) { OnboardingHeaderSymbol(symbol: symbol) }
    }
}

/// Spacing shared by every onboarding step.
enum OnboardingLayout {
    static let horizontalInset: CGFloat = 16
    /// The paged flow's inset. It matches the pinned action bar's, so card edges and button edges line up.
    static let pageInset: CGFloat = 20
    static let verticalPadding: CGFloat = 24
    static let pageTopPadding: CGFloat = 20
    static let sectionSpacing: CGFloat = 28
    static let headerSpacing: CGFloat = 28
    static let cardSpacing: CGFloat = 14
}

/// The 30 pt rounded tile that leads a row in an onboarding card.
struct OnboardingIconTile: View {
    let symbol: String
    var tint: Color = .accentColor

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(tint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .accessibilityHidden(true)
    }
}
