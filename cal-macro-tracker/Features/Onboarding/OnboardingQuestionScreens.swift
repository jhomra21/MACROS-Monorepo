import SwiftUI

/// Where a page sits in its path. The bar above the flow fills as the path advances.
struct OnboardingProgress: Equatable {
    let index: Int
    let total: Int

    var fraction: CGFloat { CGFloat(index + 1) / CGFloat(max(total, 1)) }
    var label: String { "Step \(index + 1) of \(total)" }
}

/// One bar for the whole flow. It sits above the navigation stack, so it animates from page to page instead of being
/// replaced by a fresh copy on every pushed page, and it stays out of the page layout.
struct OnboardingProgressBar: View {
    let progress: OnboardingProgress?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let width: CGFloat = 96
    private let height: CGFloat = 6

    var body: some View {
        let fraction = progress?.fraction ?? 0
        Capsule()
            .fill(Color.secondary.opacity(0.25))
            .frame(width: width, height: height)
            .overlay(alignment: .leading) {
                Capsule().fill(Color.accentColor).frame(width: width * fraction)
            }
            .opacity(progress == nil ? 0 : 1)
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .smooth(duration: 0.35), value: fraction)
            .animation(.easeOut(duration: 0.2), value: progress == nil)
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(progress?.label ?? "")
            .accessibilityHidden(progress == nil)
    }
}

/// A tappable choice card. The accent border and checkmark, and the selected trait, show the current pick.
struct OnboardingOptionCard: View {
    let title: String
    var subtitle: String?
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    // Capped so a long word such as "Recommended" fits the card next to the checkmark instead of breaking mid-word at AX5.
                    Text(title).font(.title3.weight(.semibold)).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    if let subtitle {
                        Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                // Always laid out so a pick never changes the card's text width.
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .opacity(isSelected ? 1 : 0)
                    .scaleEffect(isSelected || reduceMotion ? 1 : 0.6)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .appCardBackground(cornerRadius: 20)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            }
            .animation(reduceMotion ? .easeOut(duration: 0.12) : .spring(duration: 0.3, bounce: 0.15), value: isSelected)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(OnboardingPressStyle())
        .sensoryFeedback(.selection, trigger: isSelected) { _, picked in picked }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// Our own cards give a small press response on touch-down; system controls keep what iOS gives them.
private struct OnboardingPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// One page of the flow: a leading title block and its controls as one group at a fixed position, then the pinned bar.
struct OnboardingPage<Content: View>: View {
    let title: String
    var subtitle: String?
    var continueTitle = "Continue"
    var isContinueDisabled = false
    var isContinueLoading = false
    let onContinue: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: OnboardingLayout.sectionSpacing) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)
                        if let subtitle {
                            Text(subtitle).font(.body).foregroundStyle(.secondary)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, OnboardingLayout.pageInset)
                .padding(.top, OnboardingLayout.pageTopPadding)
                .padding(.bottom, OnboardingLayout.verticalPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)

            BottomPinnedActionBar(
                title: continueTitle, systemImage: nil, isDisabled: isContinueDisabled, isLoading: isContinueLoading,
                edgeFadeColor: PlatformColors.groupedBackground, action: onContinue
            )
            .animation(.easeOut(duration: 0.2), value: isContinueDisabled)
            .accessibilityIdentifier("onboarding.continue")
        }
        .background(PlatformColors.groupedBackground)
        .navigationTitle("")
        .inlineNavigationTitle()
    }
}

struct OnboardingGoalScreen: View {
    @Binding var profile: BodyProfileDraft
    let onContinue: () -> Void
    let onKnowNumbers: () -> Void
    @State private var hasChosen = false

    private static let options: [(direction: GoalDirection, title: String)] = [
        (.lose, "Lose weight"), (.maintain, "Stay where I am"), (.gain, "Gain muscle")
    ]

    var body: some View {
        OnboardingPage(
            title: "What's your goal?", isContinueDisabled: !hasChosen, onContinue: onContinue
        ) {
            VStack(spacing: OnboardingLayout.cardSpacing) {
                ForEach(Array(Self.options.enumerated()), id: \.offset) { _, option in
                    OnboardingOptionCard(
                        title: option.title,
                        isSelected: hasChosen && profile.goalDirection == option.direction,
                        identifier: "onboarding.goal.\(option.direction.rawValue)"
                    ) {
                        profile.goalDirection = option.direction
                        hasChosen = true
                    }
                }
            }
            Button("I know my numbers", action: onKnowNumbers)
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier("onboarding.knowNumbers")
        }
    }
}

/// Optional. The answer stays on the phone and is only sent inside a trial or purchase event.
struct OnboardingHeardAboutScreen: View {
    @AppStorage(AppStorageKeys.heardAbout) private var answer = ""
    let onContinue: () -> Void

    var body: some View {
        OnboardingPage(
            title: "How did you hear about MACROS?", subtitle: "Optional. It helps us know what's working.",
            isContinueDisabled: HeardAbout(rawValue: answer) == nil, onContinue: onContinue
        ) {
            VStack(spacing: OnboardingLayout.cardSpacing) {
                ForEach(HeardAbout.allCases, id: \.self) { option in
                    OnboardingOptionCard(
                        title: option.title, isSelected: answer == option.rawValue,
                        identifier: "onboarding.heardAbout.\(option.rawValue)"
                    ) {
                        answer = option.rawValue
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Skip") {
                    answer = ""
                    onContinue()
                }
                .accessibilityIdentifier("onboarding.heardAbout.skip")
            }
        }
    }
}

extension HeardAbout {
    var title: String {
        switch self {
        case .tiktok: "TikTok"
        case .instagram: "Instagram"
        case .youtube: "YouTube"
        case .appStore: "App Store search"
        case .friend: "Friend or family"
        case .other: "Other"
        }
    }
}

struct OnboardingPaceScreen: View {
    @AppStorage(AppStorageKeys.weightUnit) private var weightUnit = WeightUnit.initial(profileUnitSystem: nil)
    @Binding var profile: BodyProfileDraft
    let onContinue: () -> Void

    private static let titles = ["Steady", "Recommended", "Faster"]

    var body: some View {
        OnboardingPage(title: "How fast?", onContinue: onContinue) {
            VStack(spacing: OnboardingLayout.cardSpacing) {
                ForEach(Array(profile.goalDirection.weeklyRates(for: weightUnit).enumerated()), id: \.offset) { index, rate in
                    OnboardingOptionCard(
                        title: Self.titles[index],
                        subtitle: BodyProfileFormScreen.rateLabel(rate, unit: weightUnit),
                        isSelected: profile.weeklyRate == rate,
                        identifier: "onboarding.pace.\(index)"
                    ) {
                        profile.weeklyRate = rate
                    }
                }
            }
        }
        .onAppear { profile.changeWeightUnit(to: weightUnit) }
    }
}

struct OnboardingAboutYouScreen: View {
    @Binding var profile: BodyProfileDraft
    let onContinue: () -> Void

    private var ageBinding: Binding<Int> {
        Binding(
            get: { min(max(profile.age ?? 30, 13), 100) },
            set: { profile.ageText = String($0) }
        )
    }

    var body: some View {
        OnboardingPage(
            title: "About you", subtitle: "For your calorie estimate", onContinue: onContinue
        ) {
            Picker("Sex", selection: $profile.sex) {
                Text("Female").tag(GoalSex.female)
                Text("Male").tag(GoalSex.male)
                Text("Skip").tag(GoalSex.unspecified)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("onboarding.sex")

            HStack {
                Picker("Age", selection: ageBinding) {
                    ForEach(13...100, id: \.self) { age in
                        Text("\(age)").tag(age)
                    }
                }
                .pickerStyle(.wheel)
                .accessibilityIdentifier("onboarding.age")
                Text("years old").foregroundStyle(.secondary)
            }
        }
    }
}

struct OnboardingHeightScreen: View {
    @Binding var profile: BodyProfileDraft
    let onContinue: () -> Void

    private static let defaultCm = 170.0

    private var currentCm: Double { profile.heightCm ?? Self.defaultCm }

    private var centimetersBinding: Binding<Int> {
        Binding(
            get: { min(max(Int(currentCm.rounded()), 120), 230) },
            set: { profile.setHeight(cm: Double($0)) }
        )
    }

    private var feetBinding: Binding<Int> {
        Binding(
            get: { min(max(GoalCalculator.feetAndInches(fromCm: currentCm).feet, 4), 7) },
            set: { setImperial(feet: $0, inches: inches) }
        )
    }

    private var inchesBinding: Binding<Int> {
        Binding(get: { inches }, set: { setImperial(feet: feetBinding.wrappedValue, inches: $0) })
    }

    private var inches: Int {
        let value = Int(GoalCalculator.feetAndInches(fromCm: currentCm).inches)
        return min(max(value, 0), 11)
    }

    var body: some View {
        OnboardingPage(title: "How tall are you?", onContinue: onContinue) {
            Picker(
                "Height units",
                selection: Binding(
                    get: { profile.unitSystem },
                    set: { profile.changeUnitSystem(to: $0) }
                )
            ) {
                Text("cm").tag(GoalUnitSystem.metric)
                Text("ft / in").tag(GoalUnitSystem.imperial)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("onboarding.height.units")

            if profile.unitSystem == .metric {
                HStack {
                    Picker("Height in centimeters", selection: centimetersBinding) {
                        ForEach(120...230, id: \.self) { cm in
                            Text("\(cm)").tag(cm)
                        }
                    }
                    .pickerStyle(.wheel)
                    .accessibilityIdentifier("onboarding.height.cm")
                    Text("cm").foregroundStyle(.secondary)
                }
            } else {
                HStack {
                    Picker("Height, feet", selection: feetBinding) {
                        ForEach(4...7, id: \.self) { feet in
                            Text("\(feet)").tag(feet)
                        }
                    }
                    .pickerStyle(.wheel)
                    .accessibilityIdentifier("onboarding.height.feet")
                    Text("ft").foregroundStyle(.secondary)
                    Picker("Height, inches", selection: inchesBinding) {
                        ForEach(0...11, id: \.self) { inches in
                            Text("\(inches)").tag(inches)
                        }
                    }
                    .pickerStyle(.wheel)
                    .accessibilityIdentifier("onboarding.height.inches")
                    Text("in").foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            if profile.heightCm == nil { profile.setHeight(cm: Self.defaultCm) }
        }
    }

    private func setImperial(feet: Int, inches: Int) {
        guard let cm = try? GoalCalculator.cm(fromFeet: feet, inches: Double(inches)) else { return }
        profile.setHeight(cm: cm)
    }
}

struct OnboardingWeightScreen: View {
    @AppStorage(AppStorageKeys.weightUnit) private var weightUnit = WeightUnit.initial(profileUnitSystem: nil)
    @Binding var profile: BodyProfileDraft
    let onContinue: () -> Void

    private var defaultKg: Double { weightUnit == .kilograms ? 70 : weightUnit.fromDisplay(155) }

    private var range: ClosedRange<Int> { weightUnit == .kilograms ? 30...250 : 66...550 }

    private var weightBinding: Binding<Int> {
        Binding(
            get: {
                let display = weightUnit.toDisplay(profile.weightKg ?? defaultKg).rounded()
                return min(max(Int(display), range.lowerBound), range.upperBound)
            },
            set: { profile.setWeight(kg: weightUnit.fromDisplay(Double($0))) }
        )
    }

    var body: some View {
        OnboardingPage(title: "How much do you weigh?", onContinue: onContinue) {
            Picker("Weight units", selection: $weightUnit) {
                Text("kg").tag(WeightUnit.kilograms)
                Text("lb").tag(WeightUnit.pounds)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("onboarding.weight.units")

            HStack {
                Picker("Weight", selection: weightBinding) {
                    ForEach(range, id: \.self) { value in
                        Text("\(value)").tag(value)
                    }
                }
                .pickerStyle(.wheel)
                .accessibilityIdentifier("onboarding.weight.value")
                Text(weightUnit.symbol).foregroundStyle(.secondary)
            }
        }
        .onAppear {
            profile.changeWeightUnit(to: weightUnit)
            if profile.weightKg == nil { profile.setWeight(kg: defaultKg) }
        }
        .onChange(of: weightUnit) { _, newUnit in profile.changeWeightUnit(to: newUnit) }
    }
}

struct OnboardingActivityScreen: View {
    @Binding var profile: BodyProfileDraft
    let onContinue: () -> Void

    private static let options: [(level: GoalActivityLevel, title: String, detail: String?)] = [
        (.sedentary, "Mostly sitting", nil),
        (.light, "Light", "1–3 workouts a week"),
        (.moderate, "Moderate", "3–5 a week"),
        (.active, "Active", "6–7 a week"),
        (.veryActive, "Very active", "Physical job")
    ]

    var body: some View {
        OnboardingPage(title: "How active are you?", onContinue: onContinue) {
            VStack(spacing: OnboardingLayout.cardSpacing) {
                ForEach(Array(Self.options.enumerated()), id: \.offset) { _, option in
                    OnboardingOptionCard(
                        title: option.title,
                        subtitle: option.detail,
                        isSelected: profile.activity == option.level,
                        identifier: "onboarding.activity.\(option.level.rawValue)"
                    ) {
                        profile.activity = option.level
                    }
                }
            }
        }
    }
}
