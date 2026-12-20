#if DEBUG
import Foundation
import SwiftData

/// Replaces local data with a fixed sample dataset for App Store captures. DEBUG builds only.
@MainActor
enum DemoDataSeeder {
    static func seed(into container: ModelContainer, now: Date = .now) async throws {
        try await BackupImporter.apply(makeBackup(now: now), to: container, mode: .replace)
        UserDefaults.standard.set(true, forKey: AppStorageKeys.hasCompletedGoalSetup)
        UserDefaults.standard.set(true, forKey: AppStorageKeys.hasCompletedDashboardTutorial)
        WidgetTimelineReloader.reloadMacroWidgets(publishingHabitFrom: container)
        NotificationCenter.default.post(name: .remindersDidChange, object: nil)
    }

    static func makeBackup(now: Date) throws -> MACROSBackup {
        let weights = try weightEntries(now: now)
        let profile = BodyProfile(
            sex: .male,
            birthYear: Calendar.current.component(.year, from: now) - 34,
            heightCm: 177.8,
            weightKg: weights.last?.weightKg,
            activityLevel: .moderate,
            macroPreset: .balanced,
            unitSystem: .imperial,
            createdAt: now,
            updatedAt: now
        )
        let spec = CaptureSpec.current
        let goals = DailyGoals(
            calorieGoal: spec?.goals?.kcal ?? 2_200, proteinGoalGrams: spec?.goals?.protein ?? 150,
            fatGoalGrams: spec?.goals?.fat ?? 70, carbGoalGrams: spec?.goals?.carbs ?? 240,
            createdAt: now, updatedAt: now
        )
        let savedMeal = spec?.savedMeal.map { captureMeal($0, now: now) }
        return MACROSBackup(
            version: 1,
            exportedAt: now,
            appVersion: "demo",
            goals: [BackupGoals(goals)],
            bodyProfile: [BackupBodyProfile(profile)],
            foods: (DemoFoods.all + longNameFoods).map { BackupFood($0.foodItem(now: now)) }
                + (savedMeal?.foods ?? []).map(BackupFood.init),
            meals: savedMeal.map { [$0.meal] } ?? [],
            logEntries: todayEntries(now: now) + pastEntries(now: now) + longNameEntries(now: now),
            weightEntries: weights,
            settings: .default
        )
    }

    private static func todayEntries(now: Date) -> [BackupLogEntry] {
        if let fixture = UITestFixture.current, fixture.firstLogEver || fixture.emptyToday { return [] }
        if let foods = CaptureSpec.current?.today {
            return foods.enumerated().map { index, food in
                let demo = DemoFood(
                    slot: 100 + index, name: food.name, serving: food.serving ?? "1 serving", grams: food.grams ?? 100,
                    kcal: food.kcal, protein: food.protein, carbs: food.carbs, fat: food.fat)
                let slot = slotTimes[index % slotTimes.count]
                return logEntry(
                    demo, servings: food.servings ?? 1, at: date(daysAgo: 0, hour: slot.hour, minute: slot.minute, now: now))
            }
        }
        if let multiples = UITestFixture.current?.ringMultiples, multiples.count == 3 {
            let food = DemoFood(
                slot: 22, name: "Ring multiple bowl", serving: "1 bowl", grams: 300, kcal: 1_800,
                protein: 150 * multiples[0], carbs: 240 * multiples[1], fat: 70 * multiples[2])
            return [logEntry(food, servings: 1, at: date(daysAgo: 0, hour: 12, minute: 0, now: now))]
        }
        return [
            logEntry(DemoFoods.oatmeal, servings: 1, at: date(daysAgo: 0, hour: 7, minute: 30, now: now)),
            logEntry(DemoFoods.greekYogurt, servings: 1, at: date(daysAgo: 0, hour: 10, minute: 0, now: now)),
            logEntry(DemoFoods.chickenBowl, servings: 1, at: date(daysAgo: 0, hour: 12, minute: 45, now: now)),
            logEntry(DemoFoods.proteinBar, servings: 1, at: date(daysAgo: 0, hour: 15, minute: 30, now: now))
        ] + fractionalFixtureEntries(now: now) + overGoalFixtureEntries(now: now)
    }

    /// A saved meal whose ingredients are stored per 100 g and quantified in grams, like a meal built in the editor.
    private static func captureMeal(_ spec: CaptureSpec.SavedMeal, now: Date) -> (foods: [FoodItem], meal: BackupMeal) {
        let mealID = UUID()
        let pairs = spec.components.map { ingredient -> (FoodItem, MealComponent) in
            let food = FoodItem(
                name: ingredient.name, source: .custom, servingDescription: "100 g", gramsPerServing: 100,
                caloriesPerServing: ingredient.per100g.kcal, proteinPerServing: ingredient.per100g.protein,
                fatPerServing: ingredient.per100g.fat, carbsPerServing: ingredient.per100g.carbs,
                createdAt: now, updatedAt: now)
            let component = MealComponent(
                mealID: mealID, foodItemID: food.id, quantityMode: .grams, quantityAmount: ingredient.grams,
                createdAt: now, updatedAt: now)
            return (food, component)
        }
        let meal = BackupMeal(
            id: mealID, name: spec.name, createdAt: now, updatedAt: now,
            components: pairs.map { BackupMealComponent($0.1) })
        return (pairs.map(\.0), meal)
    }

    private static func overGoalFixtureEntries(now: Date) -> [BackupLogEntry] {
        guard UITestFixture.current?.seedsOverGoal == true else { return [] }
        return [logEntry(DemoFoods.chickenBowl, servings: 2, at: date(daysAgo: 0, hour: 18, minute: 0, now: now))]
    }

    /// Only the UI-test fixture logs a food with fractional nutrients, so Today's row rounding can be checked.
    private static func fractionalFixtureEntries(now: Date) -> [BackupLogEntry] {
        guard UITestFixture.current?.seedsFractionalFood == true else { return [] }
        return [logEntry(DemoFoods.fractionalBowl, servings: 1, at: date(daysAgo: 0, hour: 18, minute: 0, now: now))]
    }

    /// Read straight from the environment so this capture-only data stays out of the shared fixture type.
    private static var seedsLongNames: Bool {
        UITestFixture.current != nil && ProcessInfo.processInfo.environment["MACROS_FIXTURE_LONG_NAMES"] == "1"
    }

    private static var longNameFoods: [DemoFood] { seedsLongNames ? DemoFoods.longNames : [] }

    /// A branded long name and an all-caps USDA name, each logged on three recent days so they become suggestion pills.
    private static func longNameEntries(now: Date) -> [BackupLogEntry] {
        longNameFoods.flatMap { food in
            (1...13).map {
                logEntry(
                    food, servings: 1,
                    at: date(daysAgo: $0, hour: Calendar.current.component(.hour, from: now), minute: 0, now: now))
            }
        }
    }

    /// Performance runs only: `MACROS_FIXTURE_HISTORY_DAYS` replaces the 89-day demo history with this many days of six entries each.
    private static var largeHistoryDays: Int? {
        guard UITestFixture.current != nil else { return nil }
        return ProcessInfo.processInfo.environment["MACROS_FIXTURE_HISTORY_DAYS"].flatMap(Int.init).flatMap { $0 > 0 ? $0 : nil }
    }

    /// Days before today that have food. The fixture can shorten the demo history to a streak, a broken streak or nothing.
    private static var historyDaysAgo: [Int] {
        if let largeHistoryDays { return Array(1...largeHistoryDays) }
        guard let fixture = UITestFixture.current else { return Array(1...89) }
        if fixture.firstLogEver { return [] }
        if let streakDays = fixture.streakDays { return streakDays > 1 ? Array(1..<streakDays) : [] }
        if fixture.brokenStreak { return Array(10...16) }
        return Array(1...89)
    }

    private static func pastEntries(now: Date) -> [BackupLogEntry] {
        historyDaysAgo.flatMap { daysAgo -> [BackupLogEntry] in
            var portions = lightDays.contains(daysAgo) ? DemoDays.light : DemoDays.rotation[daysAgo % DemoDays.rotation.count]
            if largeHistoryDays != nil {
                portions = Array((portions + [(DemoFoods.apple, 1), (DemoFoods.riceCakes, 1), (DemoFoods.banana, 1)]).prefix(6))
            }
            return portions.enumerated().map { index, portion in
                let slot = slotTimes[index]
                let at = date(daysAgo: daysAgo, hour: slot.hour, minute: slot.minute, now: now)
                return logEntry(portion.food, servings: portion.servings, at: at)
            }
        }
    }

    /// Weights in pounds, oldest first. Stored as kilograms; the imperial profile shows pounds.
    private static let weightPounds: [Double] = [
        182.4, 182.1, 182.3, 181.8, 181.9, 181.4, 181.6, 181.1, 181.3, 180.9,
        181.0, 180.7, 180.9, 180.5, 180.8, 180.6, 180.7, 180.5, 180.8, 180.6
    ]

    private static func weightEntries(now: Date) throws -> [BackupWeightEntry] {
        try weightPounds.enumerated().map { index, pounds in
            // Every 3 days, from 58 days ago through yesterday.
            let recordedAt = date(daysAgo: 58 - 3 * index, hour: 7, minute: 0, now: now)
            let kilograms = try GoalCalculator.kg(fromPounds: pounds)
            return BackupWeightEntry(
                WeightEntry(
                    day: CalendarDay(date: recordedAt).sharingDayKey,
                    recordedAt: recordedAt,
                    weightKg: kilograms,
                    createdAt: recordedAt,
                    updatedAt: recordedAt
                ))
        }
    }

    private static let lightDays: Set<Int> = [9, 31, 58]
    private static let slotTimes: [(hour: Int, minute: Int)] = [(7, 30), (10, 0), (12, 45), (15, 30), (19, 0), (21, 0)]

    private static func logEntry(_ food: DemoFood, servings: Double, at date: Date) -> BackupLogEntry {
        BackupLogEntry(
            LogEntry(
                foodItemID: food.id,
                dateLogged: date,
                foodName: food.name,
                brand: food.brand,
                source: .custom,
                imageKey: food.imageKey,
                servingDescription: food.serving,
                gramsPerServing: food.grams,
                caloriesPerServing: food.kcal,
                proteinPerServing: food.protein,
                fatPerServing: food.fat,
                carbsPerServing: food.carbs,
                quantityMode: .servings,
                servingsConsumed: servings,
                caloriesConsumed: food.kcal * servings,
                proteinConsumed: food.protein * servings,
                fatConsumed: food.fat * servings,
                carbsConsumed: food.carbs * servings,
                createdAt: date,
                updatedAt: date
            ),
            componentSnapshots: []
        )
    }

    private static func date(daysAgo: Int, hour: Int, minute: Int, now: Date) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }
}

/// Per-serving nutrition. `slot` fixes the UUID so every run produces identical rows.
private struct DemoFood {
    let slot: Int
    let name: String
    let serving: String
    let grams: Double
    let kcal: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    var brand: String?

    var id: UUID {
        UUID(uuidString: "00000000-0000-4000-8000-\(String(format: "%012d", slot))") ?? UUID()
    }

    /// Only the UI-test image fixture gives a demo food a photo, so captures and Developer seeding stay unchanged.
    var imageKey: String? {
        guard UITestFixture.current?.foodImages != nil, name == "Protein bar" else { return nil }
        return "000/000/000/0000/front_en.4"
    }

    func foodItem(now: Date) -> FoodItem {
        FoodItem(
            id: id, name: name, brand: brand, source: .custom, imageKey: imageKey, servingDescription: serving, gramsPerServing: grams,
            caloriesPerServing: kcal, proteinPerServing: protein, fatPerServing: fat, carbsPerServing: carbs,
            createdAt: now, updatedAt: now
        )
    }
}

private enum DemoFoods {
    static let oatmeal = DemoFood(
        slot: 1, name: "Oatmeal with banana", serving: "1 bowl", grams: 250, kcal: 350, protein: 12, carbs: 62, fat: 7)
    static let greekYogurt = DemoFood(
        slot: 2, name: "Plain Greek yogurt cup", serving: "1 cup", grams: 170, kcal: 150, protein: 15, carbs: 8, fat: 6)
    static let chickenBowl = DemoFood(
        slot: 3, name: "Chicken and rice bowl", serving: "1 bowl", grams: 400, kcal: 600, protein: 48, carbs: 70, fat: 14)
    static let proteinBar = DemoFood(
        slot: 4, name: "Protein bar", serving: "1 bar", grams: 60, kcal: 210, protein: 20, carbs: 22, fat: 7)
    static let scrambledEggs = DemoFood(
        slot: 5, name: "Scrambled eggs", serving: "2 eggs", grams: 130, kcal: 180, protein: 13, carbs: 2, fat: 13)
    static let wholeWheatToast = DemoFood(
        slot: 6, name: "Whole wheat toast", serving: "1 slice", grams: 35, kcal: 90, protein: 4, carbs: 15, fat: 1)
    static let apple = DemoFood(
        slot: 7, name: "Apple", serving: "1 medium", grams: 182, kcal: 95, protein: 0, carbs: 25, fat: 0)
    static let almonds = DemoFood(
        slot: 8, name: "Almonds", serving: "1 oz", grams: 28, kcal: 165, protein: 6, carbs: 6, fat: 14)
    static let salmon = DemoFood(
        slot: 9, name: "Salmon fillet", serving: "4 oz", grams: 113, kcal: 230, protein: 25, carbs: 0, fat: 14)
    static let brownRice = DemoFood(
        slot: 10, name: "Brown rice", serving: "1 cup cooked", grams: 195, kcal: 215, protein: 5, carbs: 45, fat: 2)
    static let mixedSalad = DemoFood(
        slot: 11, name: "Mixed salad", serving: "2 cups", grams: 100, kcal: 35, protein: 2, carbs: 7, fat: 0)
    static let turkeySandwich = DemoFood(
        slot: 12, name: "Turkey sandwich", serving: "1 sandwich", grams: 200, kcal: 390, protein: 26, carbs: 42, fat: 12)
    static let banana = DemoFood(
        slot: 13, name: "Banana", serving: "1 medium", grams: 118, kcal: 105, protein: 1, carbs: 27, fat: 0)
    static let cottageCheese = DemoFood(
        slot: 14, name: "Cottage cheese", serving: "1/2 cup", grams: 113, kcal: 110, protein: 13, carbs: 4, fat: 5)
    static let pasta = DemoFood(
        slot: 15, name: "Pasta with tomato sauce", serving: "1 cup", grams: 250, kcal: 280, protein: 9, carbs: 52, fat: 4)
    static let blackBeans = DemoFood(
        slot: 16, name: "Black beans", serving: "1/2 cup", grams: 86, kcal: 115, protein: 8, carbs: 20, fat: 0.5)
    static let sweetPotato = DemoFood(
        slot: 17, name: "Sweet potato", serving: "1 medium", grams: 114, kcal: 100, protein: 2, carbs: 23, fat: 0)
    static let peanutButter = DemoFood(
        slot: 18, name: "Peanut butter", serving: "1 tbsp", grams: 16, kcal: 95, protein: 4, carbs: 3, fat: 8)
    static let orange = DemoFood(
        slot: 19, name: "Orange", serving: "1 medium", grams: 131, kcal: 62, protein: 1, carbs: 15, fat: 0)
    static let riceCakes = DemoFood(
        slot: 20, name: "Rice cakes", serving: "2 cakes", grams: 18, kcal: 70, protein: 1, carbs: 15, fat: 0.5)

    /// Fractional nutrients for the UI-test fixture only. Left out of `all`, so the demo library never shows it.
    static let fractionalBowl = DemoFood(
        slot: 21, name: "Fractional test bowl", serving: "1 bowl", grams: 300, kcal: 247.2, protein: 26.5, carbs: 0, fat: 14.9)

    static let longNames = [
        DemoFood(
            slot: 23, name: "Barebells Protein Bar Cookies & Cream", serving: "1 bar", grams: 55, kcal: 200, protein: 20.4,
            carbs: 17.1, fat: 6.6, brand: "Barebells"),
        DemoFood(
            slot: 24, name: "CHICKEN, BROILERS OR FRYERS, BREAST, MEAT ONLY, COOKED, ROASTED", serving: "100 g", grams: 100,
            kcal: 165, protein: 31, carbs: 0, fat: 3.6)
    ]

    static let all: [DemoFood] = [
        oatmeal, greekYogurt, chickenBowl, proteinBar, scrambledEggs, wholeWheatToast, apple, almonds, salmon,
        brownRice, mixedSalad, turkeySandwich, banana, cottageCheese, pasta, blackBeans, sweetPotato, peanutButter,
        orange, riceCakes
    ]
}

private typealias DemoPortion = (food: DemoFood, servings: Double)

/// Rotating day patterns. Each rotation day totals 1,925 to 2,230 kcal. The light pattern totals 1,325 kcal.
private enum DemoDays {
    static let rotation: [[DemoPortion]] = [
        [(DemoFoods.oatmeal, 1), (DemoFoods.turkeySandwich, 1), (DemoFoods.chickenBowl, 1), (DemoFoods.almonds, 1), (DemoFoods.pasta, 2)],
        [(DemoFoods.chickenBowl, 1), (DemoFoods.pasta, 2), (DemoFoods.salmon, 2), (DemoFoods.turkeySandwich, 1)],
        [
            (DemoFoods.oatmeal, 1), (DemoFoods.salmon, 2), (DemoFoods.chickenBowl, 1), (DemoFoods.brownRice, 2),
            (DemoFoods.turkeySandwich, 1)
        ],
        [
            (DemoFoods.chickenBowl, 1), (DemoFoods.turkeySandwich, 1), (DemoFoods.pasta, 2), (DemoFoods.proteinBar, 1),
            (DemoFoods.almonds, 1)
        ],
        [(DemoFoods.oatmeal, 1), (DemoFoods.chickenBowl, 1), (DemoFoods.salmon, 2), (DemoFoods.brownRice, 2), (DemoFoods.pasta, 1)],
        [
            (DemoFoods.turkeySandwich, 1), (DemoFoods.chickenBowl, 1), (DemoFoods.pasta, 2), (DemoFoods.proteinBar, 1),
            (DemoFoods.brownRice, 2)
        ]
    ]

    static let light: [DemoPortion] = [(DemoFoods.oatmeal, 1), (DemoFoods.chickenBowl, 1), (DemoFoods.pasta, 1), (DemoFoods.apple, 1)]
}
#endif
