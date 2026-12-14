import SwiftUI

/// Where a question page sits in its path, for the progress dots.
struct OnboardingProgress {
    let index: Int
    let total: Int
}

struct OnboardingProgressDots: View {
    let progress: OnboardingProgress

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<progress.total, id: \.self) { index in
                Capsule()
                    .fill(index <= progress.index ? Color.accentColor : Color.secondary.opacity(0.3))
                    .frame(width: index == progress.index ? 24 : 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(progress.index + 1) of \(progress.total)")
    }
}

/// A tappable choice card. The accent border and the selected trait show the current pick.
struct OnboardingOptionCard: View {
    let title: String
    var subtitle: String?
    var trailing: String?
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    if let subtitle {
                        Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                if let trailing {
                    Text(trailing).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .appCardBackground(cornerRadius: 20)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// One question: dots, a title, an optional line, the controls, and the pinned Continue bar.
struct OnboardingQuestionPage<Content: View>: View {
    let title: String
    var subtitle: String?
    let progress: OnboardingProgress
    var isContinueDisabled = false
    let onContinue: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: OnboardingLayout.headerSpacing) {
                    OnboardingProgressDots(progress: progress)
                    VStack(spacing: 8) {
                        Text(title)
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)
                        if let subtitle {
                            Text(subtitle).font(.body).foregroundStyle(.secondary)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    content
                }
                .padding(.horizontal, OnboardingLayout.horizontalInset)
                .padding(.vertical, OnboardingLayout.verticalPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)

            BottomPinnedActionBar(
                title: "Continue", systemImage: nil, isDisabled: isContinueDisabled,
                edgeFadeColor: PlatformColors.groupedBackground, action: onContinue
            )
            .accessibilityIdentifier("onboarding.continue")
        }
        .background(PlatformColors.groupedBackground)
        .navigationTitle("")
        .inlineNavigationTitle()
    }
}

struct OnboardingGoalScreen: View {
    @Binding var profile: BodyProfileDraft
    let progress: OnboardingProgress
    let onContinue: () -> Void
    let onKnowNumbers: () -> Void
    @State private var hasChosen = false

    private static let options: [(direction: GoalDirection, title: String)] = [
        (.lose, "Lose weight"), (.maintain, "Stay where I am"), (.gain, "Gain muscle")
    ]

    var body: some View {
        OnboardingQuestionPage(
            title: "What's your goal?", progress: progress, isContinueDisabled: !hasChosen, onContinue: onContinue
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
                .accessibilityIdentifier("onboarding.knowNumbers")
        }
    }
}

struct OnboardingPaceScreen: View {
    @AppStorage(AppStorageKeys.weightUnit) private var weightUnit = WeightUnit.initial(profileUnitSystem: nil)
    @Binding var profile: BodyProfileDraft
    let progress: OnboardingProgress
    let onContinue: () -> Void

    private static let titles = ["Steady", "Recommended", "Faster"]

    var body: some View {
        OnboardingQuestionPage(title: "How fast?", progress: progress, onContinue: onContinue) {
            VStack(spacing: OnboardingLayout.cardSpacing) {
                ForEach(Array(profile.goalDirection.weeklyRates.enumerated()), id: \.offset) { index, rate in
                    OnboardingOptionCard(
                        title: Self.titles[index],
                        trailing: BodyProfileFormScreen.rateLabel(rate, unit: weightUnit),
                        isSelected: profile.weeklyRate == rate,
                        identifier: "onboarding.pace.\(index)"
                    ) {
                        profile.weeklyRate = rate
                    }
                }
            }
        }
    }
}

struct OnboardingAboutYouScreen: View {
    @Binding var profile: BodyProfileDraft
    let progress: OnboardingProgress
    let onContinue: () -> Void

    private var ageBinding: Binding<Int> {
        Binding(
            get: { min(max(profile.age ?? 30, 13), 100) },
            set: { profile.ageText = String($0) }
        )
    }

    var body: some View {
        OnboardingQuestionPage(
            title: "About you", subtitle: "For your calorie estimate", progress: progress, onContinue: onContinue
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
    let progress: OnboardingProgress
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
        OnboardingQuestionPage(title: "How tall are you?", progress: progress, onContinue: onContinue) {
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
    let progress: OnboardingProgress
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
        OnboardingQuestionPage(title: "How much do you weigh?", progress: progress, onContinue: onContinue) {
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
    let progress: OnboardingProgress
    let onContinue: () -> Void

    private static let options: [(level: GoalActivityLevel, title: String, detail: String?)] = [
        (.sedentary, "Mostly sitting", nil),
        (.light, "Light", "1–3 workouts a week"),
        (.moderate, "Moderate", "3–5 a week"),
        (.active, "Active", "6–7 a week"),
        (.veryActive, "Very active", "Physical job")
    ]

    var body: some View {
        OnboardingQuestionPage(title: "How active are you?", progress: progress, onContinue: onContinue) {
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
