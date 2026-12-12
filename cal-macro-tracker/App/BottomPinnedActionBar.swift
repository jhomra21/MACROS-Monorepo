import SwiftUI
#if os(iOS)
import UIKit
#endif

enum BottomPinnedActionBarDisplayMode {
    case expanded
    case compactIcon
}

struct BottomPinnedActionBar: View {
    private let compactButtonSize: CGFloat = 60
    private let horizontalPadding: CGFloat = 20

    let title: String
    let systemImage: String?
    let isDisabled: Bool
    var isLoading = false
    var displayMode: BottomPinnedActionBarDisplayMode = .expanded
    var topPadding: CGFloat = 10
    var bottomOffset: CGFloat = 0
    var transitionSourceID: String? = nil
    var transitionNamespace: Namespace.ID? = nil
    var edgeFadeColor: Color = PlatformColors.systemBackground
    let action: () -> Void

    @State private var isKeyboardVisible = false

    private var isCompact: Bool {
        displayMode == .compactIcon
    }

    private var bottomPadding: CGFloat {
        isKeyboardVisible ? BottomPinnedActionBarMetrics.keyboardGap + bottomOffset : BottomPinnedActionBarMetrics.bottomPadding
    }

    var body: some View {
        BottomPinnedActionContainer(height: bottomBarHeight, bottomOffset: bottomOffset, fadeColor: edgeFadeColor) {
            buttonContent
        }
        .bottomPinnedKeyboardVisibility($isKeyboardVisible)
    }

    @ViewBuilder
    private var buttonContent: some View {
        if #available(iOS 26, macOS 26, *) {
            GeometryReader { proxy in
                GlassEffectContainer(spacing: 20) {
                    glassButton(buttonWidth: buttonWidth(for: proxy.size.width))
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .trailing)
            }
        } else {
            fallbackButton
        }
    }

    private func glassButton(buttonWidth: CGFloat) -> some View {
        let button = AppAccentActionButton(
            title: title,
            systemImage: systemImage,
            isCompact: isCompact,
            isDisabled: isDisabled,
            isLoading: isLoading,
            labelWidth: buttonWidth,
            action: action
        )
        return transitionSource(for: button)
            .clipped()
            .frame(width: buttonWidth, height: compactButtonSize)
            .padding(.horizontal, horizontalPadding)
            .padding(.top, topPadding)
            .padding(.bottom, bottomPadding)
            .accessibilityLabel(title)
    }

    @ViewBuilder
    private func transitionSource(for button: some View) -> some View {
        if let sourceID = transitionSourceID, let namespace = transitionNamespace {
            GlassEffectContainer(spacing: 0) {
                button
            }
            .matchedTransitionSource(id: sourceID, in: namespace) {
                $0.clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            }
        } else {
            button
        }
    }

    private var fallbackButton: some View {
        AppAccentActionButton(
            title: title,
            systemImage: systemImage,
            isCompact: isCompact,
            isDisabled: isDisabled,
            isLoading: isLoading,
            labelWidth: fallbackLabelWidth,
            action: action
        )
        .padding(.horizontal, horizontalPadding)
        .padding(.top, topPadding)
        .padding(.bottom, bottomPadding)
        .accessibilityLabel(title)
        .frame(maxWidth: isCompact ? nil : .infinity, alignment: .trailing)
        .background(.ultraThinMaterial)
    }

    private var bottomBarHeight: CGFloat {
        topPadding + bottomPadding + compactButtonSize
    }

    private func buttonWidth(for availableWidth: CGFloat) -> CGFloat {
        isCompact ? compactButtonSize : max(compactButtonSize, availableWidth - horizontalPadding * 2)
    }

    private var fallbackLabelWidth: CGFloat {
        isCompact ? compactButtonSize : 124
    }

}

private struct BottomPinnedKeyboardVisibilityModifier: ViewModifier {
    @Binding var isKeyboardVisible: Bool

    func body(content: Content) -> some View {
        content
            .onAppear {
                isKeyboardVisible = false
            }
            .onDisappear {
                isKeyboardVisible = false
            }
            .onReceive(NotificationCenter.default.publisher(for: keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
            }
            .onReceive(NotificationCenter.default.publisher(for: keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
    }

    private var keyboardWillShowNotification: Notification.Name {
        #if os(iOS)
        UIResponder.keyboardWillShowNotification
        #else
        Notification.Name("BottomPinnedActionBarKeyboardWillShow")
        #endif
    }

    private var keyboardWillHideNotification: Notification.Name {
        #if os(iOS)
        UIResponder.keyboardWillHideNotification
        #else
        Notification.Name("BottomPinnedActionBarKeyboardWillHide")
        #endif
    }
}

extension View {
    func bottomPinnedKeyboardVisibility(_ isKeyboardVisible: Binding<Bool>) -> some View {
        modifier(BottomPinnedKeyboardVisibilityModifier(isKeyboardVisible: isKeyboardVisible))
    }
}

enum BottomPinnedActionBarMetrics {
    static let bottomPadding: CGFloat = 8
    static let keyboardGap: CGFloat = 44
}

struct AppAccentActionButton: View {
    let title: String
    let systemImage: String?
    let isCompact: Bool
    var isDisabled = false
    var isLoading = false
    var labelWidth: CGFloat?
    var tint: Color? = nil
    let action: () -> Void

    private let buttonHeight: CGFloat = 60
    var role: ButtonRole? = nil

    var body: some View {
        if #available(iOS 26, macOS 26, *) {
            Button(role: role, action: action) {
                label
                    .glassEffect(.regular.tint(role == .destructive ? .red : (tint ?? .accentColor)).interactive(), in: .capsule)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isDisabled)
            .opacity(isDisabled ? 0.65 : 1)
        } else {
            Button(role: role, action: action) {
                label
                    .background(isDisabled ? Color.secondary.opacity(0.5) : (tint ?? .black))
                    .clipShape(Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isDisabled)
            .opacity(isDisabled ? 0.65 : 1)
        }
    }

    private var label: some View {
        AppAccentActionLabel(title: title, systemImage: systemImage, isCompact: isCompact, isLoading: isLoading)
            .foregroundStyle(.white)
            .frame(width: labelWidth, alignment: .trailing)
            .frame(maxWidth: labelWidth == nil ? .infinity : nil)
            .frame(height: buttonHeight)
    }
}

struct AppAccentActionLabel: View {
    let title: String
    let systemImage: String?
    let isCompact: Bool
    var isLoading = false

    var body: some View {
        HStack(spacing: isCompact ? 0 : 8) {
            if let systemImage {
                // Plain symbol in the label's foreground: the glass capsule is the container, so no circle behind it.
                Image(systemName: systemImage)
                    .font(.headline.weight(.semibold))
                    .imageScale(isCompact ? .large : .medium)
                    // The compact button is a fixed 60 pt circle, so its lone glyph stops growing before it clips.
                    .dynamicTypeSize(isCompact ? .xSmall ... .xxxLarge : .xSmall ... .accessibility5)
            } else if isCompact {
                Text(title.prefix(1))
                    .font(.headline.weight(.semibold))
            }

            if !isCompact {
                Text(title)
                    .font(.headline.weight(.semibold))
                    .transition(.opacity)
            }
        }
        // The spinner overlays the label, which keeps its space, so the title does not shift when loading starts.
        .opacity(isLoading ? 0 : 1)
        .overlay {
            if isLoading { ProgressView().tint(.white) }
        }
        .frame(maxWidth: .infinity)
    }
}

struct BottomPinnedActionContainer<Content: View>: View {
    let height: CGFloat
    let bottomOffset: CGFloat
    var fadeColor: Color = PlatformColors.systemBackground
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .bottom) {
            BottomPinnedEdgeFade(color: fadeColor)
            content.offset(y: bottomOffset)
        }
        .frame(height: height, alignment: .bottom)
    }
}

private struct BottomPinnedEdgeFade: View {
    let color: Color

    var body: some View {
        LinearGradient(
            stops: [
                .init(color: color.opacity(0), location: 0),
                .init(color: color.opacity(0.72), location: 0.52),
                .init(color: color, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea(.container, edges: .bottom)
        .allowsHitTesting(false)
    }
}
