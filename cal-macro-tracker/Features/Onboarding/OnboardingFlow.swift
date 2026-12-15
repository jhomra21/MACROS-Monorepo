import SwiftData
import StoreKit
import SwiftUI
import UserNotifications

struct OnboardingFlow: View {
    let onComplete: () -> Void
    @Environment(AppEntitlements.self) private var entitlements
    @Environment(PurchaseStore.self) private var purchaseStore
    @State private var profile = BodyProfileDraft()
    @State private var manual = OnboardingManualGoals()
    @State private var path: [OnboardingStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            OnboardingWelcomeScreen {
                path.append(.goal)
            }
            .navigationDestination(for: OnboardingStep.self) { step in
                destination(for: step)
            }
        }
        // 19 pt centers the 6 pt bar in the 44 pt inline navigation bar.
        .overlay(alignment: .top) {
            OnboardingProgressBar(progress: currentProgress).padding(.top, 19)
        }
        .task { await purchaseStore.loadProducts() }
    }

    @ViewBuilder
    private func destination(for step: OnboardingStep) -> some View {
        switch step {
        case .goal:
            OnboardingGoalScreen(
                profile: $profile,
                onContinue: { path.append(profile.goalDirection == .maintain ? .aboutYou : .pace) },
                onKnowNumbers: { path.append(.manualCalories) })
        case .pace:
            OnboardingPaceScreen(profile: $profile) { path.append(.aboutYou) }
        case .aboutYou:
            OnboardingAboutYouScreen(profile: $profile) { path.append(.height) }
        case .height:
            OnboardingHeightScreen(profile: $profile) { path.append(.weight) }
        case .weight:
            OnboardingWeightScreen(profile: $profile) { path.append(.activity) }
        case .activity:
            OnboardingActivityScreen(profile: $profile) { path.append(.reveal) }
        case .reveal:
            OnboardingRevealScreen(profile: $profile) {
                path.append(shouldOfferProTrial ? .proTrial : .sounds)
            }
        case .proTrial:
            OnboardingProTrialScreen { path.append(.sounds) }
        case .manualCalories:
            OnboardingManualCaloriesScreen(manual: $manual) {
                path.append(.manualMacros)
            }
        case .manualMacros:
            OnboardingManualMacrosScreen(manual: $manual) {
                path.append(.sounds)
            }
        case .sounds:
            OnboardingSoundsScreen { path.append(.reminders) }
        case .reminders:
            OnboardingRemindersScreen { path.append(.homeScreen) }
        case .homeScreen:
            OnboardingHomeScreenGuideScreen { path.append(.finish) }
        case .finish:
            OnboardingFinishScreen(onComplete: onComplete)
        }
    }

    /// The pages that count toward the bar. The hero pages (welcome, reveal, finish) show none. Pace is skipped when the
    /// goal is to stay where you are.
    private var currentProgress: OnboardingProgress? {
        guard let step = path.last, let index = pathSteps.firstIndex(of: step) else { return nil }
        return OnboardingProgress(index: index, total: pathSteps.count)
    }

    private var pathSteps: [OnboardingStep] {
        let closing: [OnboardingStep] = [.sounds, .reminders, .homeScreen]
        if path.contains(.manualCalories) { return [.goal, .manualCalories, .manualMacros] + closing }
        return [.goal] + (profile.goalDirection == .maintain ? [] : [.pace])
            + [.aboutYou, .height, .weight, .activity] + closing
    }

    private var shouldOfferProTrial: Bool {
        guard !entitlements.hasPro,
            purchaseStore.products[.yearly] != nil,
            purchaseStore.isEligibleForIntroOffer,
            let offer = purchaseStore.products[.yearly]?.subscription?.introductoryOffer,
            offer.paymentMode == .freeTrial
        else { return false }
        return offer.period.unit == .week && offer.period.value == 1
    }
}

enum OnboardingStep: Hashable {
    case goal
    case pace
    case aboutYou
    case height
    case weight
    case activity
    case reveal
    case proTrial
    case manualCalories
    case manualMacros
    case sounds
    case reminders
    case homeScreen
    case finish
}

private struct OnboardingProTrialScreen: View {
    @Environment(PurchaseStore.self) private var store
    @State private var isPresentingPro = false
    @State private var didContinue = false

    let onContinue: () -> Void

    private var hasSevenDayTrial: Bool {
        guard store.isEligibleForIntroOffer,
            let offer = store.products[.yearly]?.subscription?.introductoryOffer,
            offer.paymentMode == .freeTrial
        else { return false }
        return offer.period.unit == .week && offer.period.value == 1
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Try Pro free for 7 days")
                            .font(.largeTitle.weight(.bold))
                            .accessibilityAddTraits(.isHeader)
                        Text("Get more from your progress.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        ProTrialBenefitRow(title: "Unlimited meal photo scans", symbol: "camera")
                        ProTrialBenefitRow(
                            title: "Insights beyond 7 days and weight trends",
                            symbol: "chart.xyaxis.line"
                        )
                        ProTrialBenefitRow(
                            title: "Custom ring colors and widget backgrounds",
                            symbol: "paintpalette"
                        )
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, OnboardingLayout.pageInset)
                .padding(.vertical, OnboardingLayout.verticalPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 8) {
                if hasSevenDayTrial {
                    AppAccentActionButton(
                        title: "See Pro plans",
                        systemImage: "sparkles",
                        isCompact: false,
                        isDisabled: false
                    ) {
                        isPresentingPro = true
                    }
                }
                Button("Not now", action: onContinue)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityIdentifier("onboarding.proTrial.notNow")
            }
            .padding(.horizontal, OnboardingLayout.pageInset)
            .padding(.bottom, OnboardingLayout.verticalPadding)
        }
        .background(PlatformColors.groupedBackground)
        .navigationBarBackButtonHidden()
        .sheet(isPresented: $isPresentingPro, onDismiss: continueIfPro) {
            ProPaywallSheet(context: .general)
        }
        .task { await store.loadProducts() }
        .onAppear {
            if store.hasPro || !hasSevenDayTrial { onContinueIfNeeded() }
        }
        .onChange(of: store.hasPro) { _, _ in continueIfPro() }
        .onChange(of: hasSevenDayTrial) { _, hasTrial in
            if !hasTrial { onContinueIfNeeded() }
        }
    }

    private func continueIfPro() {
        guard store.hasPro else { return }
        onContinueIfNeeded()
    }

    private func onContinueIfNeeded() {
        guard !didContinue else { return }
        didContinue = true
        onContinue()
    }
}

private struct ProTrialBenefitRow: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.body)
            .labelStyle(.titleAndIcon)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct OnboardingWelcomeScreen: View {
    let onContinue: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var wordmarkSize: CGFloat = 52
    @State private var heroTotals = NutritionSnapshot.zero
    @State private var heroProgress: CGFloat = 0
    @State private var didAnimateHero = false
    @State private var arrived = false

    private static let heroGoals = MacroGoalsSnapshot(
        calorieGoal: 2_000,
        proteinGoalGrams: 150,
        fatGoalGrams: 65,
        carbGoalGrams: 200
    )

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: OnboardingLayout.headerSpacing) {
                        OnboardingHeroRings(
                            totals: heroTotals,
                            goals: Self.heroGoals,
                            diameter: OnboardingHeroMetrics.ringDiameter(regular: 240, for: dynamicTypeSize),
                            progress: heroProgress
                        )
                        VStack(spacing: 10) {
                            Text(AppBrand.displayName)
                                .font(.system(size: wordmarkSize, weight: .heavy, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .accessibilityAddTraits(.isHeader)
                                .onboardingArrival(arrived, delay: OnboardingArrivalDelay.title)
                            Text("Hit your macros. Every day.")
                                .font(.title3)
                                .foregroundStyle(OnboardingHeroPalette.secondaryText)
                                .onboardingArrival(arrived, delay: OnboardingArrivalDelay.subtitle)
                        }
                        Text("Private. No account needed.")
                            .font(.subheadline)
                            .foregroundStyle(OnboardingHeroPalette.secondaryText)
                            .onboardingArrival(arrived, delay: OnboardingArrivalDelay.footer)
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, OnboardingLayout.pageInset)
                    .padding(.vertical, OnboardingLayout.verticalPadding)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            BottomPinnedActionBar(
                title: "Get Started", systemImage: nil, isDisabled: false,
                edgeFadeColor: OnboardingHeroPalette.base, action: onContinue
            )
            .onboardingArrival(arrived, delay: OnboardingArrivalDelay.footer)
        }
        .onboardingHeroStyle()
        .navigationBarBackButtonHidden()
        .onAppear {
            guard !didAnimateHero else { return }
            didAnimateHero = true
            var generator = SystemRandomNumberGenerator()
            heroTotals = Self.randomHeroTotals(goals: Self.heroGoals, using: &generator)
            arrived = true
            if reduceMotion {
                heroProgress = 1
            } else {
                withAnimation(.timingCurve(0.23, 1, 0.32, 1, duration: 0.45).delay(0.05)) {
                    heroProgress = 1
                }
            }
        }
    }

    private static func randomHeroTotals<Generator: RandomNumberGenerator>(
        goals: MacroGoalsSnapshot,
        using generator: inout Generator
    ) -> NutritionSnapshot {
        let protein = goals.proteinGoalGrams * Double.random(in: 0.45...0.92, using: &generator)
        let carbs = goals.carbGoalGrams * Double.random(in: 0.45...0.92, using: &generator)
        let fat = goals.fatGoalGrams * Double.random(in: 0.45...0.92, using: &generator)
        return NutritionSnapshot(
            calories: protein * 4 + carbs * 4 + fat * 9,
            protein: protein,
            fat: fat,
            carbs: carbs
        )
    }
}

private struct OnboardingRemindersScreen: View {
    @Environment(AppEntitlements.self) private var entitlements
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settings = OnboardingReminderSettings()
    @State private var isRequestingPermission = false
    @State private var isShowingPermissionMessage = false
    @State private var permissionMessage = ""
    @State private var didFinish = false
    @State private var authorizationTask: Task<Void, Never>?
    @State private var isPresentingPro = false

    let onComplete: () -> Void

    private var selectedCount: Int {
        [
            settings.dailyEnabled, includesProChoices && settings.breakfastEnabled,
            includesProChoices && settings.lunchEnabled, includesProChoices && settings.dinnerEnabled,
            includesProChoices && settings.eveningEnabled
        ].filter { $0 }.count
    }

    private var includesProChoices: Bool {
        entitlements.canUse(.multipleReminders)
    }

    private var canEnableProReminder: Bool {
        entitlements.canUse(.multipleReminders) && selectedCount < ReminderLimits.maxCount
    }

    var body: some View {
        OnboardingPage(
            title: "Reminders", subtitle: "A nudge to log your day.",
            isContinueDisabled: isRequestingPermission || selectedCount > ReminderLimits.maxCount,
            isContinueLoading: isRequestingPermission, onContinue: continueOnboarding
        ) {
            VStack(alignment: .leading, spacing: OnboardingLayout.cardSpacing) {
                if selectedCount > ReminderLimits.maxCount {
                    Text("Choose no more than three reminders before continuing.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                reminderCards
            }
            .disabled(isRequestingPermission)
        }
        .navigationBarBackButtonHidden(isRequestingPermission)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Not now", action: skipReminders)
                    .disabled(isRequestingPermission)
            }
        }
        .onDisappear {
            authorizationTask?.cancel()
        }
        .alert("Notifications aren’t enabled", isPresented: $isShowingPermissionMessage) {
            if let settingsURL = AppSettingsURL.url {
                Button("Open Settings") { openURL(settingsURL) }
            }
            Button("Continue", role: .cancel) { finishOnboarding() }
        } message: {
            Text(permissionMessage)
        }
        .sheet(isPresented: $isPresentingPro) {
            ProPaywallSheet(context: .reminders)
        }
    }

    private var reminderCards: some View {
        VStack(spacing: OnboardingLayout.cardSpacing) {
            dailyReminderCard
            additionalReminderCard
        }
    }

    /// Text column starts after the 30 pt tile and its 12 pt gap. At accessibility sizes the text uses the full width, so
    /// the time picker keeps room for its label.
    private var rowTextInset: CGFloat { dynamicTypeSize.isAccessibilitySize ? 0 : 42 }

    @ViewBuilder
    private func reminderRow<Trailing: View>(
        _ title: String, subtitle: String? = nil, symbol: String, tint: Color,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        let tile = OnboardingIconTile(symbol: symbol, tint: tint)
        let texts = VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.headline)
            if let subtitle {
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }

        // At accessibility sizes the tile and control share a line above the text so the text keeps the full width.
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    tile
                    Spacer(minLength: 8)
                    trailing()
                }
                texts
            }
        } else {
            HStack(spacing: 12) {
                tile
                texts
                Spacer(minLength: 8)
                trailing()
            }
        }
    }

    private var dailyReminderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            reminderRow("Daily reminder", symbol: "bell.fill", tint: .accentColor) {
                Toggle("Daily reminder", isOn: $settings.dailyEnabled).labelsHidden()
            }

            if settings.dailyEnabled {
                Divider().padding(.leading, rowTextInset).transition(.opacity)
                timePicker("Daily reminder time", hour: $settings.dailyHour, minute: $settings.dailyMinute)
                    .padding(.leading, rowTextInset)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: settings.dailyEnabled)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCardBackground(cornerRadius: 20)
    }

    @ViewBuilder
    private var additionalReminderCard: some View {
        if includesProChoices {
            additionalReminderCardContent
        } else {
            Button {
                isPresentingPro = true
            } label: {
                additionalReminderCardContent.accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the Pro paywall")
        }
    }

    private var additionalReminderCardContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            reminderRow(
                "More reminders", subtitle: "Breakfast, lunch, dinner, evening", symbol: "clock.badge.fill",
                tint: .orange
            ) {
                if !includesProChoices {
                    Text("PRO")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.tint.opacity(0.15), in: Capsule())
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }

            if includesProChoices {
                Text("Up to three in total.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Divider()
                proToggle("Breakfast", enabled: $settings.breakfastEnabled)
                if settings.breakfastEnabled {
                    timePicker("Breakfast reminder time", hour: $settings.breakfastHour, minute: $settings.breakfastMinute)
                        .padding(.leading, rowTextInset)
                }
                Divider()
                proToggle("Lunch", enabled: $settings.lunchEnabled)
                if settings.lunchEnabled {
                    timePicker("Lunch reminder time", hour: $settings.lunchHour, minute: $settings.lunchMinute)
                        .padding(.leading, rowTextInset)
                }
                Divider()
                proToggle("Dinner", enabled: $settings.dinnerEnabled)
                if settings.dinnerEnabled {
                    timePicker("Dinner reminder time", hour: $settings.dinnerHour, minute: $settings.dinnerMinute)
                        .padding(.leading, rowTextInset)
                }
                Divider()
                proToggle("Evening check-in if nothing is logged", enabled: $settings.eveningEnabled)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCardBackground(cornerRadius: 20)
        .contentShape(RoundedRectangle(cornerRadius: 20))
    }

    private func timePicker(_ title: String, hour: Binding<Int>, minute: Binding<Int>) -> some View {
        DatePicker(
            "Time",
            selection: Binding(
                get: { Calendar.current.date(from: DateComponents(hour: hour.wrappedValue, minute: minute.wrappedValue)) ?? .now },
                set: {
                    hour.wrappedValue = Calendar.current.component(.hour, from: $0)
                    minute.wrappedValue = Calendar.current.component(.minute, from: $0)
                }
            ),
            displayedComponents: .hourAndMinute
        )
        // Capped so the "Time" label stays on one line next to the value.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityLabel(title)
    }

    @ViewBuilder
    private func proToggle(_ title: String, enabled: Binding<Bool>) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { enabled.wrappedValue },
                set: { value in
                    if value, !enabled.wrappedValue, !canEnableProReminder { return }
                    enabled.wrappedValue = value
                }
            )
        )
        .disabled(!enabled.wrappedValue && !canEnableProReminder)
    }

    private func continueOnboarding() {
        guard !isRequestingPermission, !didFinish else { return }
        settings.save(includeProChoices: includesProChoices)
        guard selectedCount > 0 else {
            NotificationCenter.default.post(name: .remindersDidChange, object: nil)
            finishOnboarding()
            return
        }

        isRequestingPermission = true
        authorizationTask = Task {
            let center = UNUserNotificationCenter.current()
            let status = await center.notificationSettings().authorizationStatus
            guard !Task.isCancelled else { return }
            switch status {
            case .authorized, .provisional:
                NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                finishOnboarding()
            case .ephemeral:
                NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                showPermissionMessage(
                    "These reminders can’t be delivered in this app session. Your choices are saved; you can continue and manage reminders later in Settings."
                )
            case .notDetermined:
                do {
                    let granted = try await center.requestAuthorization(options: [.alert, .sound])
                    guard !Task.isCancelled else { return }
                    NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                    if granted {
                        finishOnboarding()
                    } else {
                        showPermissionMessage(
                            "Notifications are off. Your reminder choices are saved, but iOS won’t deliver them. You can enable notifications in Settings."
                        )
                    }
                } catch {
                    guard !Task.isCancelled else { return }
                    NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                    showPermissionMessage(
                        "Your reminder choices are saved, but iOS couldn’t request notification permission. You can continue and manage reminders later in Settings."
                    )
                }
            case .denied:
                NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                showPermissionMessage(
                    "Notifications are off. Your reminder choices are saved, but iOS won’t deliver them. You can enable notifications in Settings."
                )
            @unknown default:
                NotificationCenter.default.post(name: .remindersDidChange, object: nil)
                showPermissionMessage(
                    "Notification permission is unavailable right now. Your reminder choices are saved; you can continue and manage reminders later in Settings."
                )
            }
        }
    }

    private func skipReminders() {
        guard !isRequestingPermission, !didFinish else { return }
        UserDefaults.standard.set(false, forKey: AppStorageKeys.reminderEnabled)
        NotificationCenter.default.post(name: .remindersDidChange, object: nil)
        finishOnboarding()
    }

    private func showPermissionMessage(_ message: String) {
        isRequestingPermission = false
        permissionMessage = message
        isShowingPermissionMessage = true
    }

    private func finishOnboarding() {
        guard !didFinish else { return }
        didFinish = true
        onComplete()
    }
}

/// Continue and Not now both lead to the finish page; the page counts as seen as soon as it appears, so Today never
/// offers the guide again.
private struct OnboardingHomeScreenGuideScreen: View {
    let onComplete: () -> Void
    @AppStorage(AppStorageKeys.hasSeenHomeScreenGuide) private var hasSeenGuide = false

    var body: some View {
        OnboardingPage(
            title: "Add the widget", subtitle: "Today's rings on your Home Screen.", onContinue: onComplete
        ) {
            OnboardingWidgetGuide()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Not now", action: onComplete)
            }
        }
        .onAppear { hasSeenGuide = true }
    }
}

private struct OnboardingReminderSettings {
    var dailyEnabled: Bool
    var dailyHour: Int
    var dailyMinute: Int
    var breakfastEnabled: Bool
    var breakfastHour: Int
    var breakfastMinute: Int
    var lunchEnabled: Bool
    var lunchHour: Int
    var lunchMinute: Int
    var dinnerEnabled: Bool
    var dinnerHour: Int
    var dinnerMinute: Int
    var eveningEnabled: Bool

    init() {
        let defaults = UserDefaults.standard
        let hasExistingReminderChoice = defaults.object(forKey: AppStorageKeys.reminderEnabled) != nil
        dailyEnabled = defaults.object(forKey: AppStorageKeys.reminderEnabled) as? Bool ?? true
        dailyHour = defaults.object(forKey: AppStorageKeys.reminderHour) as? Int ?? (hasExistingReminderChoice ? 20 : 19)
        dailyMinute = defaults.object(forKey: AppStorageKeys.reminderMinute) as? Int ?? 0
        breakfastEnabled = defaults.bool(forKey: AppStorageKeys.reminderBreakfastEnabled)
        breakfastHour = defaults.object(forKey: AppStorageKeys.reminderBreakfastHour) as? Int ?? 8
        breakfastMinute = defaults.object(forKey: AppStorageKeys.reminderBreakfastMinute) as? Int ?? 0
        lunchEnabled = defaults.bool(forKey: AppStorageKeys.reminderLunchEnabled)
        lunchHour = defaults.object(forKey: AppStorageKeys.reminderLunchHour) as? Int ?? 12
        lunchMinute = defaults.object(forKey: AppStorageKeys.reminderLunchMinute) as? Int ?? 0
        dinnerEnabled = defaults.bool(forKey: AppStorageKeys.reminderDinnerEnabled)
        dinnerHour = defaults.object(forKey: AppStorageKeys.reminderDinnerHour) as? Int ?? 18
        dinnerMinute = defaults.object(forKey: AppStorageKeys.reminderDinnerMinute) as? Int ?? 0
        eveningEnabled = defaults.bool(forKey: AppStorageKeys.reminderSmartEveningEnabled)
    }

    func save(includeProChoices: Bool) {
        let defaults = UserDefaults.standard
        defaults.set(dailyEnabled, forKey: AppStorageKeys.reminderEnabled)
        defaults.set(dailyHour, forKey: AppStorageKeys.reminderHour)
        defaults.set(dailyMinute, forKey: AppStorageKeys.reminderMinute)
        guard includeProChoices else { return }
        defaults.set(breakfastEnabled, forKey: AppStorageKeys.reminderBreakfastEnabled)
        defaults.set(breakfastHour, forKey: AppStorageKeys.reminderBreakfastHour)
        defaults.set(breakfastMinute, forKey: AppStorageKeys.reminderBreakfastMinute)
        defaults.set(lunchEnabled, forKey: AppStorageKeys.reminderLunchEnabled)
        defaults.set(lunchHour, forKey: AppStorageKeys.reminderLunchHour)
        defaults.set(lunchMinute, forKey: AppStorageKeys.reminderLunchMinute)
        defaults.set(dinnerEnabled, forKey: AppStorageKeys.reminderDinnerEnabled)
        defaults.set(dinnerHour, forKey: AppStorageKeys.reminderDinnerHour)
        defaults.set(dinnerMinute, forKey: AppStorageKeys.reminderDinnerMinute)
        defaults.set(eveningEnabled, forKey: AppStorageKeys.reminderSmartEveningEnabled)
    }
}
