import StoreKit
import SwiftData
import SwiftUI
#if os(iOS)
import ObjectiveC
#endif

struct SettingsScreen: View {
    @Query private var goals: [DailyGoals]
    @AppStorage(AppStorageKeys.isFoodSuggestionsEnabled) private var isFoodSuggestionsEnabled = true
    @AppStorage(AppStorageKeys.hasCompletedDashboardTutorial) private var hasCompletedDashboardTutorial = false
    @AppStorage(AppStorageKeys.celebrationSoundsEnabled) private var celebrationSoundsEnabled = false
    @AppStorage(AppStorageKeys.mealPhotoEstimatesAllowed) private var allowsMealPhotoEstimates = false
    @AppStorage(AppStorageKeys.customProteinRingColor, store: .macroRingColors) private var customProteinRingColor =
        MacroRingColorStorage.defaultProteinHex
    @AppStorage(AppStorageKeys.customCarbRingColor, store: .macroRingColors) private var customCarbRingColor =
        MacroRingColorStorage.defaultCarbHex
    @AppStorage(AppStorageKeys.customFatRingColor, store: .macroRingColors) private var customFatRingColor =
        MacroRingColorStorage.defaultFatHex
    @FocusState private var focusedField: DailyGoalsField?
    @State private var paywallContext: ProPaywallContext?
    @State private var isWhatsNewPresented = false

    var body: some View {
        Form {
            ProSettingsSection(paywallContext: $paywallContext)

            if let goals = activeGoals {
                SettingsGoalsEditorSection(goals: goals, focusedField: $focusedField)
            }

            Section {
                Toggle("Food Suggestions", isOn: $isFoodSuggestionsEnabled)
            } footer: {
                Text("Suggest foods from your on-device logging history.")
            }

            MacroRingColorSettingsSection(
                proteinHex: $customProteinRingColor,
                carbHex: $customCarbRingColor,
                fatHex: $customFatRingColor
            )

            #if os(iOS)
            WidgetBackgroundSettingsSection()
            AddWidgetGuideSection()
            #endif

            ReminderSettingsSection()

            Section {
                Toggle("Celebration sounds", isOn: $celebrationSoundsEnabled)
            } footer: {
                Text("Plays a short sound for streak moments and badges. Silent mode keeps it quiet.")
            }

            HealthSettingsSection()

            Section {
                NavigationLink {
                    WeightScreen()
                } label: {
                    Label("Weight", systemImage: "scalemass")
                }
            } header: {
                Text("Weight")
            }

            Section {
                NavigationLink {
                    SharingScreen()
                } label: {
                    Label("Sharing", systemImage: "person.2")
                }
            } header: {
                Text("Sharing")
            }

            SavedFoodsSection(
                title: "Saved Custom Foods",
                emptyState: "Custom foods you save while logging will show up here.",
                descriptor: Self.customFoodsDescriptor
            )
            SavedFoodsSection(
                title: "Saved External Foods",
                emptyState: "Foods you save from searches and scans will show up here.",
                descriptor: Self.externalFoodsDescriptor
            )

            BackupSettingsSection()

            #if os(iOS)
            Section {
                Toggle("Meal photo estimates", isOn: $allowsMealPhotoEstimates)
            } footer: {
                Text("Sends meal photos to Google Gemini to identify foods.")
            }
            #endif

            Section {
                if whatsNewRelease != nil {
                    Button("What's New") {
                        isWhatsNewPresented = true
                    }
                    .accessibilityIdentifier("settings-whats-new")
                }
                Button("Show Dashboard Tips") {
                    hasCompletedDashboardTutorial = false
                }
                Link("Privacy Policy", destination: ProLegalLinks.privacy)
                Link("Terms of Use", destination: ProLegalLinks.terms)
                NavigationLink {
                    SupportRequestScreen()
                } label: {
                    Text("Contact Support")
                }
                Link(
                    "Rate MACROS on the App Store",
                    destination: URL(string: "https://apps.apple.com/app/id6767565938?action=write-review")!
                )
            } header: {
                Text("About")
            } footer: {
                Text(
                    "\(AppBrand.displayName) \(Self.versionDescription)\n\n"
                        + "Product photos: Open Food Facts contributors, licensed CC BY-SA 4.0. "
                        + "Photos are shown on this device and may have their background removed."
                )
            }

            #if DEBUG
            DeveloperSettingsSection()
            #endif
        }
        .scrollDismissesKeyboard(.interactively)
        .keyboardNavigationToolbar(focusedField: $focusedField, fields: DailyGoalsField.formOrder)
        .savedFoodDeletion()
        .navigationTitle("Settings")
        .inlineNavigationTitle()
        .onDisappear {
            dismissKeyboard($focusedField)
        }
        .sheet(item: $paywallContext) { context in
            ProPaywallSheet(context: context)
        }
        .sheet(isPresented: $isWhatsNewPresented) {
            if let release = whatsNewRelease {
                NavigationStack {
                    WhatsNewSheet(release: release) {
                        isWhatsNewPresented = false
                    }
                }
                .presentationDetents([.large])
            }
        }
    }

    private var whatsNewRelease: WhatsNewRelease? {
        WhatsNewRelease.forSettings(appVersion: WhatsNewRelease.currentAppVersion)
    }

    private var activeGoals: DailyGoals? {
        DailyGoals.activeRecord(from: goals)
    }

    private static var versionDescription: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    private static var customFoodsDescriptor: FetchDescriptor<FoodItem> {
        let customSource = FoodSource.custom.rawValue
        return FetchDescriptor<FoodItem>(
            predicate: #Predicate<FoodItem> { food in
                food.source == customSource
            },
            sortBy: [SortDescriptor(\FoodItem.name)]
        )
    }

    private static var externalFoodsDescriptor: FetchDescriptor<FoodItem> {
        let barcodeLookupSource = FoodSource.barcodeLookup.rawValue
        let labelScanSource = FoodSource.labelScan.rawValue
        let searchLookupSource = FoodSource.searchLookup.rawValue
        return FetchDescriptor<FoodItem>(
            predicate: #Predicate<FoodItem> { food in
                food.source == barcodeLookupSource
                    || food.source == labelScanSource
                    || food.source == searchLookupSource
            },
            sortBy: [SortDescriptor(\FoodItem.name)]
        )
    }
}

private struct MacroRingColorSettingsSection: View {
    @Environment(AppEntitlements.self) private var entitlements
    @Binding var proteinHex: String
    @Binding var carbHex: String
    @Binding var fatHex: String

    var body: some View {
        let changedMetrics = changedMetrics

        Section {
            PaidFeatureGate(.customMacroRingColors) {
                ForEach(MacroMetric.allCases) { metric in
                    colorRow(for: metric)
                }

                if changedMetrics.count > 1 {
                    Button("Reset Ring Colors") {
                        for metric in changedMetrics {
                            setHex(defaultHex(for: metric), for: metric, reloadWidgets: false)
                        }
                        WidgetTimelineReloader.reloadAppearanceWidgets()
                    }
                }
            } locked: {
                ProLockedRow(title: "Customize Macro Ring Colors", context: .ringColors)
            }
        } header: {
            Text("Macro Ring Colors")
        } footer: {
            if entitlements.canUse(.customMacroRingColors) {
                Text("Color changes update the dashboard rings immediately.")
            }
        }
    }

    private var changedMetrics: [MacroMetric] {
        MacroMetric.allCases.filter { hex(for: $0).wrappedValue != defaultHex(for: $0) }
    }

    private func colorRow(for metric: MacroMetric) -> some View {
        let title = "\(metric.title) Ring"
        let hex = hex(for: metric)
        let defaultHex = defaultHex(for: metric)
        let color = Color(hex: hex.wrappedValue) ?? .accentColor
        let isChanged = hex.wrappedValue != defaultHex

        return HStack(spacing: 16) {
            Button {
                presentColorPicker(for: metric)
            } label: {
                HStack(spacing: 12) {
                    Circle()
                        .fill(color)
                        .frame(width: 14, height: 14)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                        Text(isChanged ? "Custom color" : "Default color")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .tint(color)

            if isChanged {
                Button("Reset") {
                    setHex(defaultHex, for: metric)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func hex(for metric: MacroMetric) -> Binding<String> {
        switch metric {
        case .protein:
            $proteinHex
        case .carbs:
            $carbHex
        case .fat:
            $fatHex
        }
    }

    private func defaultHex(for metric: MacroMetric) -> String {
        MacroRingColorStorage.defaultHex(for: metric)
    }

    private func setHex(_ newHex: String, for metric: MacroMetric, reloadWidgets: Bool = true) {
        let hex = hex(for: metric)
        guard hex.wrappedValue != newHex else { return }

        hex.wrappedValue = newHex
        if reloadWidgets {
            WidgetTimelineReloader.reloadAppearanceWidgets()
        }
    }

    private func presentColorPicker(for metric: MacroMetric) {
        #if os(iOS)
        MacroRingColorPickerPresenter.present(for: metric, hex: hex(for: metric))
        #endif
    }
}

private struct SavedFoodsSection: View {
    private static let previewDisplayLimit = 5
    private static let previewFetchLimit = previewDisplayLimit + 1

    let title: String
    let emptyState: String
    let allFoodsDescriptor: FetchDescriptor<FoodItem>
    @Query private var foods: [FoodItem]

    init(title: String, emptyState: String, descriptor: FetchDescriptor<FoodItem>) {
        self.title = title
        self.emptyState = emptyState
        self.allFoodsDescriptor = descriptor

        var previewDescriptor = descriptor
        previewDescriptor.fetchLimit = Self.previewFetchLimit
        _foods = Query(previewDescriptor)
    }

    var body: some View {
        Section(title) {
            if foods.isEmpty {
                Text(emptyState)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(previewFoods) { food in
                    SavedFoodNavigationLink(food: food)
                }

                if hasMoreFoods {
                    NavigationLink {
                        SavedFoodsListScreen(
                            title: title,
                            emptyState: emptyState,
                            descriptor: allFoodsDescriptor
                        )
                    } label: {
                        Text("Show All")
                    }
                }
            }
        }
    }

    private var previewFoods: [FoodItem] {
        Array(foods.prefix(Self.previewDisplayLimit))
    }

    private var hasMoreFoods: Bool {
        foods.count > Self.previewDisplayLimit
    }
}

private struct SavedFoodsListScreen: View {
    let title: String
    let emptyState: String
    @Query private var foods: [FoodItem]

    init(title: String, emptyState: String, descriptor: FetchDescriptor<FoodItem>) {
        self.title = title
        self.emptyState = emptyState
        _foods = Query(descriptor)
    }

    var body: some View {
        List {
            if foods.isEmpty {
                Text(emptyState)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(foods) { food in
                    SavedFoodNavigationLink(food: food)
                }
            }
        }
        .savedFoodDeletion()
        .navigationTitle(title)
        .inlineNavigationTitle()
    }
}

private struct SavedFoodNavigationLink: View {
    let food: FoodItem

    var body: some View {
        NavigationLink {
            ReusableFoodEditorScreen(food: food)
        } label: {
            SavedFoodRow(food: food)
        }
        .savedFoodDeleteSwipeAction(foodID: food.id)
    }
}

private struct SavedFoodRow: View {
    let food: FoodItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(food.name)
                .font(.headline)
            if let brand = FoodBrandDisplay.format(food.brand) {
                Text(brand)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text("\(food.caloriesPerServing.roundedForDisplay) kcal • \(food.servingDescription)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
