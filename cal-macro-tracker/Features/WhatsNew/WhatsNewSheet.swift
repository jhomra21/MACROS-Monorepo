import SwiftUI

struct WhatsNewItem: Identifiable {
    let symbol: String
    let title: String
    let detail: String

    var id: String { title }
}

struct WhatsNewRelease {
    let version: String
    let items: [WhatsNewItem]

    static let current = WhatsNewRelease(
        version: "1.3",
        items: [
            WhatsNewItem(
                symbol: "camera",
                title: "Log a meal photo",
                detail: "Review calories and macros before logging."
            ),
            WhatsNewItem(
                symbol: "flame",
                title: "Keep a logging streak",
                detail: "Log by the next day. One flex day each week."
            ),
            WhatsNewItem(
                symbol: "rosette",
                title: "Show friend badges",
                detail: "Choose your badge and streak to share."
            )
        ]
    )
}

enum WhatsNewPresentation {
    static func shouldPresent(
        currentVersion: String,
        lastSeenVersion: String,
        isExistingUser: Bool,
        isOtherPresentationActive: Bool
    ) -> Bool {
        !currentVersion.isEmpty && lastSeenVersion != currentVersion && isExistingUser && !isOtherPresentationActive
    }
}

struct WhatsNewSheet: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @State private var ringProgress: CGFloat = 0

    let release: WhatsNewRelease
    let onContinue: () -> Void

    init(release: WhatsNewRelease, onContinue: @escaping () -> Void = {}) {
        self.release = release
        self.onContinue = onContinue
    }

    private var ringAnimationDuration: Double {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-ForceWhatsNew"),
            let durationIndex = arguments.firstIndex(of: "-WhatsNewRingAnimationDuration"),
            arguments.indices.contains(durationIndex + 1),
            let duration = Double(arguments[durationIndex + 1]),
            duration > 0
        {
            return duration
        }
        #endif
        return 1.1
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(spacing: 6) {
                        Text("What's new in MACROS")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                        Text("Version \(release.version)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    MacroRingSetView(
                        totals: NutritionSnapshot(
                            calories: 1_500,
                            protein: 1_500,
                            fat: 1_500,
                            carbs: 1_500
                        ),
                        goals: MacroGoalsSnapshot(
                            calorieGoal: 1_500,
                            proteinGoalGrams: 1_500,
                            fatGoalGrams: 1_500,
                            carbGoalGrams: 1_500
                        ),
                        ringDiameter: 150,
                        ringProgress: ringProgress,
                        centerValueFontSize: nil,
                        minimumLineWidth: 8,
                        showsGoalSubtitle: false,
                        usesGlassEffect: false
                    )
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                    .task {
                        guard !reduceMotion else {
                            ringProgress = 1
                            return
                        }

                        // Let the sheet finish presenting before starting its entrance animation.
                        try? await Task.sleep(for: .milliseconds(500))
                        guard !Task.isCancelled else { return }

                        withAnimation(.easeOut(duration: ringAnimationDuration)) {
                            ringProgress = 1
                        }
                    }

                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(release.items) { item in
                            WhatsNewRow(item: item)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 16)
            }
            .accessibilityIdentifier("whats-new-content")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button {
                    onContinue()
                } label: {
                    Text("Continue")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("whats-new-continue")
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 12)
                .background(.bar)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
            }
        }
    }
}

private struct WhatsNewRow: View {
    @ScaledMetric(relativeTo: .title3) private var iconWidth: CGFloat = 28

    let item: WhatsNewItem

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: item.symbol)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: iconWidth)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.headline)
                Text(item.detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("whats-new-row-\(item.symbol)")
    }
}
