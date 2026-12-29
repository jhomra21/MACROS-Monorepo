import XCTest
import SwiftData
@testable import cal_macro_tracker

@MainActor
final class MealPhotoTests: XCTestCase {
    // MARK: Response parser

    private func response(status: String = "ok", foods: String = "[]") -> Data {
        Data(#"{"requestId":"r1","model":"gemini-3.5-flash-lite","status":"\#(status)","foods":\#(foods)}"#.utf8)
    }

    func testParsesTypicalPlate() throws {
        let estimate = try MealPhotoResponseParser.parse(
            response(
                foods: #"""
                    [{"name":" Grilled chicken ","grams":150.5,"lowGrams":120,"highGrams":180,"preparation":"grilled","hiddenFatLikely":true,"volumeMl":null},
                     {"name":"Rice","grams":null,"lowGrams":null,"highGrams":null,"preparation":null,"hiddenFatLikely":false,"volumeMl":200}]
                    """#))
        XCTAssertEqual(estimate.requestID, "r1")
        XCTAssertEqual(estimate.status, .ok)
        XCTAssertEqual(estimate.foods.map(\.name), ["Grilled chicken", "Rice"])
        XCTAssertEqual(estimate.foods[0].grams, 150.5)
        XCTAssertTrue(estimate.foods[0].hiddenFatLikely)
        XCTAssertNil(estimate.foods[1].grams)
        XCTAssertEqual(estimate.foods[1].volumeMl, 200)
    }

    func testParsesServerMatchAndToleratesMissingOrNullMatch() throws {
        let match =
            #"{"source":"usdaFNDDS","fdcId":2709719,"description":"Tomatoes, raw","per100g":{"calories":20,"protein":0.9,"carbs":3.9,"fat":0.2,"sodium":5}}"#
        let estimate = try MealPhotoResponseParser.parse(
            response(
                foods: """
                    [{"name":"Cherry tomatoes","grams":50,"match":\(match)},
                     {"name":"Lemon wedge","grams":20,"match":null},
                     {"name":"Legacy food","grams":30}]
                    """))
        XCTAssertEqual(estimate.foods[0].match?.fdcId, 2_709_719)
        XCTAssertEqual(estimate.foods[0].match?.per100g.sodium, 5)
        XCTAssertNil(estimate.foods[1].match)
        XCTAssertNil(estimate.foods[2].match)
    }

    func testDropsInvalidFoodsAndClampsGrams() throws {
        let estimate = try MealPhotoResponseParser.parse(
            response(
                foods: #"""
                    [{"name":"","grams":50},{"grams":50},{"name":"Zero","grams":0},{"name":"Negative","grams":-5},
                     {"name":"Huge","grams":99999},{"name":123,"grams":10},{"name":"Fine","grams":"12"}]
                    """#))
        XCTAssertEqual(estimate.foods.map(\.name), ["Zero", "Negative", "Huge", "Fine"])
        XCTAssertEqual(estimate.foods.map(\.grams), [nil, nil, 3_000, nil])
    }

    func testKeepsAtMostFifteenFoods() throws {
        let foods = (1...20).map { #"{"name":"Food \#($0)","grams":10}"# }.joined(separator: ",")
        let estimate = try MealPhotoResponseParser.parse(response(foods: "[\(foods)]"))
        XCTAssertEqual(estimate.foods.count, 15)
        XCTAssertEqual(estimate.foods.last?.name, "Food 15")
    }

    func testNonOkStatusesCarryNoFoods() throws {
        for status in ["not_food", "unclear", "packaged"] {
            let estimate = try MealPhotoResponseParser.parse(response(status: status, foods: #"[{"name":"Apple","grams":5}]"#))
            XCTAssertEqual(estimate.status.rawValue, status)
            XCTAssertTrue(estimate.foods.isEmpty)
        }
    }

    func testPackagedProductDecodingAndStatusIsolation() throws {
        let packaged = try MealPhotoResponseParser.parse(
            Data(
                #"{"requestId":"r1","model":"m","status":"packaged","foods":[],"product":{"brand":"High Noon","name":"Vodka Seltzer","variant":"Peach","size":"12 fl oz"}}"#
                    .utf8))
        XCTAssertEqual(packaged.product?.searchQuery, "High Noon Vodka Seltzer Peach")

        let legacy = try MealPhotoResponseParser.parse(response(status: "packaged"))
        XCTAssertNil(legacy.product)
        let ordinary = try MealPhotoResponseParser.parse(
            Data(
                #"{"requestId":"r1","model":"m","status":"ok","foods":[],"product":{"brand":"Ignored","name":"Ignored","variant":null,"size":null}}"#
                    .utf8))
        XCTAssertNil(ordinary.product)
    }

    func testMealNameAndHiddenFatAreSanitizedWithoutRejectingFoods() throws {
        let parsed = try MealPhotoResponseParser.parse(
            Data(
                #"""
                {"requestId":"r1","model":"m","status":"ok","mealName":"  Pasta night  ","foods":[
                {"name":"Pasta","grams":100,"hiddenFat":{"kind":"oil","teaspoons":2}},
                {"name":"Invalid fat","grams":50,"hiddenFat":{"kind":"unknown","teaspoons":2}},
                {"name":"Invalid type","grams":50,"hiddenFat":{"kind":"butter","teaspoons":"2"}},
                {"name":"Non-finite","grams":50,"hiddenFat":{"kind":"oil","teaspoons":1e999}}
                ]}
                """#.utf8
            )
        )
        XCTAssertEqual(parsed.mealName, "Pasta night")
        XCTAssertEqual(parsed.foods[0].hiddenFat?.kind, .oil)
        XCTAssertEqual(parsed.foods[0].hiddenFat?.teaspoons, 2)
        XCTAssertNil(parsed.foods[1].hiddenFat)
        XCTAssertNil(parsed.foods[2].hiddenFat)
        XCTAssertNil(parsed.foods[3].hiddenFat)
    }

    func testMealNameTooLongOrWrongTypeIsIgnored() throws {
        for value in [String(repeating: "x", count: 61), ""] {
            let parsed = try MealPhotoResponseParser.parse(
                Data(#"{"requestId":"r1","model":"m","status":"ok","mealName":"\#(value)","foods":[]}"#.utf8)
            )
            XCTAssertNil(parsed.mealName)
        }
        let parsed = try MealPhotoResponseParser.parse(
            Data(#"{"requestId":"r1","model":"m","status":"ok","mealName":42,"foods":[]}"#.utf8)
        )
        XCTAssertNil(parsed.mealName)
    }

    func testHiddenFatTeaspoonsClampToSupportedRange() throws {
        let parsed = try MealPhotoResponseParser.parse(
            Data(
                #"""
                {"requestId":"r1","model":"m","status":"ok","foods":[
                {"name":"Small","grams":10,"hiddenFat":{"kind":"oil","teaspoons":0.1}},
                {"name":"Large","grams":10,"hiddenFat":{"kind":"butter","teaspoons":9}}]}
                """#.utf8
            )
        )
        XCTAssertEqual(parsed.foods.map { $0.hiddenFat?.teaspoons }, [0.5, 6])
    }

    func testPackagedPhotoSearchQueryCleansAndDeduplicatesOCRText() {
        XCTAssertEqual(
            PackagedPhotoSearchQuery.fromVisibleText([
                "HIGH NOON", "High Noon", "Peach Vodka Seltzer", "Nutrition Facts", "Calories 100"
            ]),
            "HIGH NOON Peach Vodka Seltzer"
        )
        XCTAssertNil(PackagedPhotoSearchQuery.fromVisibleText(["Nutrition Facts", "Calories"]))
    }

    func testRejectsMalformedResponses() {
        let bad = [
            "", "not json", "{}", #"{"requestId":"r","model":"m","status":"weird","foods":[]}"#,
            #"{"requestId":"","model":"m","status":"ok","foods":[]}"#, #"{"model":"m","status":"ok"}"#
        ]
        for json in bad {
            XCTAssertThrowsError(try MealPhotoResponseParser.parse(Data(json.utf8)), json)
        }
    }

    func testDebugFixturesParse() throws {
        XCTAssertEqual(try MealPhotoMockFixtures.response(named: "typical-plate").foods.count, 3)
        XCTAssertEqual(try MealPhotoMockFixtures.response(named: "spaghetti-meatballs").mealName, "Spaghetti and meatballs")
        XCTAssertEqual(try MealPhotoMockFixtures.response(named: "not-food").status, .notFood)
        let drink = try MealPhotoMockFixtures.response(named: "volume-only-drink")
        XCTAssertNil(drink.foods[0].grams)
        XCTAssertEqual(drink.foods[0].volumeMl, 250)
        XCTAssertThrowsError(try MealPhotoMockFixtures.response(named: "error"))
    }

    func testDerivedMealNameUsesFatNamesWhenNoFoodRowsRemain() {
        let oil = FoodItem(
            name: "Olive oil", source: .custom, servingDescription: "1 tsp", gramsPerServing: 4.5,
            caloriesPerServing: 40, proteinPerServing: 0, fatPerServing: 4.5, carbsPerServing: 0
        )
        let butter = FoodItem(
            name: "Butter", source: .custom, servingDescription: "1 tsp", gramsPerServing: 4.7,
            caloriesPerServing: 34, proteinPerServing: 0, fatPerServing: 3.8, carbsPerServing: 0
        )
        let session = MealPhotoSession()
        session.items = [
            .oil(matching: FoodDraft(foodItem: oil)),
            .estimatedFat(matching: FoodDraft(foodItem: butter), kind: .butter, teaspoons: 1)
        ]

        XCTAssertTrue(session.mealNamePrompt.contains("Olive oil"))
        XCTAssertTrue(session.mealNamePrompt.contains("Butter"))
    }

    func testDuplicateMealComponentsMergeAmountsAndConvertMixedModes() throws {
        let foodID = UUID()
        let item = FoodItem(
            id: foodID, name: "Rice", source: .custom, servingDescription: "1 cup", gramsPerServing: 150,
            caloriesPerServing: 200, proteinPerServing: 4, fatPerServing: 1, carbsPerServing: 40
        )
        let merged = try MealComponentInput.mergingDuplicates(
            [
                MealComponentInput(foodItemID: foodID, quantityMode: .servings, quantityAmount: 1),
                MealComponentInput(foodItemID: foodID, quantityMode: .grams, quantityAmount: 75),
                MealComponentInput(foodItemID: foodID, quantityMode: .servings, quantityAmount: 0.5)
            ],
            foodsByID: [foodID: item]
        )
        XCTAssertEqual(merged, [MealComponentInput(foodItemID: foodID, quantityMode: .grams, quantityAmount: 300)])
    }

    func testCommonFoodDuplicateMixedModesLogsAndMergesWhenSaved() throws {
        let schema = Schema([FoodItem.self, LogEntry.self, Meal.self, MealComponent.self, LoggedMealComponentSnapshot.self])
        for saveToMeals in [false, true] {
            let container = try ModelContainer(
                for: schema,
                configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            )
            let context = container.mainContext
            let banana = FoodItem(
                name: "Banana", source: .common, sourceIdentifier: "legacy:banana",
                servingDescription: "1 medium banana", gramsPerServing: 118,
                caloriesPerServing: 105, proteinPerServing: 1.3, fatPerServing: 0.4, carbsPerServing: 27
            )
            context.insert(banana)
            try context.save()
            let draft = FoodDraft(foodItem: banana, saveAsCustomFood: false)
            let actions = [
                FoodDraftLoggingAction(
                    draft: draft, quantityMode: .grams, quantityAmount: 80, reusableFoodPersistenceMode: .none
                ),
                FoodDraftLoggingAction(
                    draft: draft, quantityMode: .servings, quantityAmount: 1, reusableFoodPersistenceMode: .none
                )
            ]
            try LogEntryRepository(modelContext: context).logMealPhoto(
                actions: actions, name: "Banana meal", saveToMeals: saveToMeals, loggedAt: .now
            )

            let verificationContext = ModelContext(container)
            let entries = try verificationContext.fetch(FetchDescriptor<LogEntry>())
            XCTAssertEqual(entries.count, 1)
            XCTAssertNotNil(entries[0].mealID)
            XCTAssertEqual(entries[0].servingsConsumed, 1)
            XCTAssertEqual(entries[0].caloriesConsumed, 105.0 * 80 / 118 + 105, accuracy: 0.0001)
            let entryID = entries[0].id
            let snapshotDescriptor = FetchDescriptor<LoggedMealComponentSnapshot>(
                predicate: #Predicate { snapshot in
                    snapshot.logEntryID == entryID
                }
            )
            let snapshots = try verificationContext.fetch(snapshotDescriptor)
            XCTAssertEqual(snapshots.count, 2)
            XCTAssertTrue(snapshots.allSatisfy { $0.foodItemID == banana.id })
            XCTAssertEqual(snapshots.filter { $0.quantityModeKind == .grams }.map(\.gramsAmount), [80])
            XCTAssertEqual(snapshots.filter { $0.quantityModeKind == .servings }.map(\.servingsAmount), [1])

            let meals = try verificationContext.fetch(FetchDescriptor<Meal>())
            let components = try verificationContext.fetch(FetchDescriptor<MealComponent>())
            if saveToMeals {
                XCTAssertEqual(meals.count, 1)
                XCTAssertEqual(components.count, 1)
                XCTAssertEqual(components[0].mealID, entries[0].mealID)
                XCTAssertEqual(components[0].foodItemID, banana.id)
                XCTAssertEqual(components[0].quantityModeKind, .grams)
                XCTAssertEqual(components[0].quantityAmount, 198, accuracy: 0.0001)
            } else {
                XCTAssertTrue(meals.isEmpty)
                XCTAssertTrue(components.isEmpty)
            }
        }
    }

    func testMealPhotoOilFallbackUpsertsOnlyOneReusableFoodAcrossLogs() throws {
        let schema = Schema([FoodItem.self, LogEntry.self, Meal.self, MealComponent.self, LoggedMealComponentSnapshot.self])
        let container = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let context = container.mainContext
        let banana = FoodItem(
            name: "Banana", source: .common, sourceIdentifier: "legacy:banana",
            servingDescription: "1 medium banana", gramsPerServing: 118,
            caloriesPerServing: 105, proteinPerServing: 1.3, fatPerServing: 0.4, carbsPerServing: 27
        )
        context.insert(banana)
        try context.save()
        let bananaDraft = FoodDraft(foodItem: banana, saveAsCustomFood: false)
        let bananaAction = FoodDraftLoggingAction(
            draft: bananaDraft, quantityMode: .grams, quantityAmount: 80, reusableFoodPersistenceMode: .none
        )
        guard let fallbackDraft = MealPhotoItem.oil(matching: nil).food else {
            XCTFail("Olive oil fallback missing")
            return
        }
        let oilAction = FoodDraftLoggingAction(
            draft: fallbackDraft, quantityMode: .grams, quantityAmount: 14, reusableFoodPersistenceMode: .none
        )
        let repository = LogEntryRepository(modelContext: context)
        for _ in 0..<2 {
            try repository.logMealPhoto(
                actions: [bananaAction, oilAction], name: "Banana with oil", saveToMeals: false, loggedAt: .now
            )
        }
        let fallbackID = "meal-photo-fallback:olive-oil"
        let descriptor = FetchDescriptor<FoodItem>(
            predicate: #Predicate { food in
                food.externalProductID == fallbackID
            }
        )
        XCTAssertEqual(try context.fetchCount(descriptor), 1)
    }

    func testClientMapsFailures() {
        XCTAssertEqual(MealPhotoClient.error(forStatus: 429, body: "daily_limit"), .dailyLimit)
        XCTAssertEqual(MealPhotoClient.error(forStatus: 429, body: "rate_limited"), .rateLimited)
        XCTAssertEqual(MealPhotoClient.error(forStatus: 504, body: "upstream_timeout"), .timeout)
        XCTAssertEqual(MealPhotoClient.error(forStatus: 502, body: nil), .unavailable)
        XCTAssertEqual(MealPhotoClient.error(for: URLError(.notConnectedToInternet)), .offline)
    }

    // MARK: Trial

    func testTrialCounting() {
        XCTAssertEqual(MealPhotoTrial.remaining(used: 0), 5)
        XCTAssertEqual(MealPhotoTrial.remaining(used: 4), 1)
        XCTAssertEqual(MealPhotoTrial.remaining(used: 5), 0)
        XCTAssertEqual(MealPhotoTrial.remaining(used: 99), 0)
        XCTAssertTrue(MealPhotoTrial.canScan(hasPro: false, used: 4))
        XCTAssertFalse(MealPhotoTrial.canScan(hasPro: false, used: 5))
        XCTAssertTrue(MealPhotoTrial.canScan(hasPro: true, used: 5))
        XCTAssertEqual(MealPhotoTrial.used(afterSuccessfulScan: 2, hasPro: false), 3)
        XCTAssertEqual(MealPhotoTrial.used(afterSuccessfulScan: 5, hasPro: false), 5)
        XCTAssertEqual(MealPhotoTrial.used(afterSuccessfulScan: 2, hasPro: true), 2)
    }

    // MARK: Grams to nutrition

    private func food(name: String = "Rice", servingGrams: Double?, calories: Double = 200) -> FoodDraft {
        var draft = FoodDraft()
        draft.name = name
        draft.servingDescription = "1 cup"
        draft.gramsPerServing = servingGrams
        draft.caloriesPerServing = calories
        draft.proteinPerServing = 4
        draft.carbsPerServing = 40
        draft.fatPerServing = 1
        return draft
    }

    func testGramsScaleFromGramWeightedFood() {
        let item = MealPhotoItem.suggested(MealPhotoSuggestedFood(name: "Rice", grams: 79), food: food(servingGrams: 158))
        XCTAssertEqual(item.quantityMode, .grams)
        XCTAssertEqual(item.amount, 79)
        XCTAssertEqual(item.nutrients.calories, 100, accuracy: 0.0001)
        XCTAssertEqual(item.nutrients.carbs, 20, accuracy: 0.0001)
        XCTAssertEqual(item.loggingAction?.quantityMultiplier ?? 0, 0.5, accuracy: 0.0001)
    }

    func testServerMatchBuildsPer100GramDraft() throws {
        let match = MealPhotoFoodMatch(
            source: "usdaFNDDS",
            fdcId: 2_709_719,
            description: "Tomatoes, raw",
            per100g: .init(
                calories: 20, protein: 0.9, carbs: 3.9, fat: 0.2, saturatedFat: nil, fiber: 1.2,
                sugars: 2.6, sodium: 5, cholesterol: 0
            )
        )
        let container = try ModelContainer(
            for: FoodItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let draft = MealPhotoMatcher(modelContext: container.mainContext).serverMatch(match)
        XCTAssertEqual(draft?.name, "Tomatoes, raw")
        XCTAssertEqual(draft?.servingDescription, "100 g")
        XCTAssertEqual(draft?.gramsPerServing, 100)
        XCTAssertEqual(draft?.caloriesPerServing, 20)
        XCTAssertEqual(draft?.externalProductID, "usda-fndds:2709719")
        XCTAssertEqual(draft?.sourceURL, "https://fdc.nal.usda.gov/food-details/2709719/nutrients")
        XCTAssertEqual(
            MealPhotoItem.suggested(MealPhotoSuggestedFood(name: "Cherry tomatoes", grams: 50), food: draft)
                .nutrients.calories,
            10
        )
    }

    func testServingsOnlyFoodNeedsUserQuantity() {
        let item = MealPhotoItem.suggested(MealPhotoSuggestedFood(name: "Rice", grams: 150), food: food(servingGrams: nil))
        XCTAssertEqual(item.quantityMode, .servings)
        XCTAssertNil(item.amount, "Grams must not be converted without a gram weight")
        XCTAssertFalse(item.isReadyToLog)
        XCTAssertNil(item.loggingAction)
        var confirmed = item
        confirmed.amount = 1.5
        XCTAssertEqual(confirmed.nutrients.calories, 300, accuracy: 0.0001)
        XCTAssertNil(confirmed.gramsEaten)
    }

    func testVolumeOnlySuggestionGetsNoInventedGrams() {
        let drink = MealPhotoSuggestedFood(name: "Orange juice", grams: nil, volumeMl: 250)
        let item = MealPhotoItem.suggested(drink, food: food(name: "Orange juice", servingGrams: 248))
        XCTAssertNil(item.amount)
        XCTAssertFalse(item.isReadyToLog)
    }

    func testReplacingFoodCarriesGramsOnlyToGramWeightedFoods() {
        var item = MealPhotoItem.suggested(MealPhotoSuggestedFood(name: "Rice", grams: 120), food: food(servingGrams: 100))
        item.amount = 90
        item.replaceFood(with: food(name: "Other", servingGrams: 50))
        XCTAssertEqual(item.amount, 90)
        item.replaceFood(with: food(name: "Servings only", servingGrams: nil))
        XCTAssertNil(item.amount)
        item.amount = 2
        item.replaceFood(with: food(name: "Back", servingGrams: 100))
        XCTAssertEqual(item.amount, 120, "Falls back to the suggested grams, not servings treated as grams")
    }

    func testOilItemIsEditableTablespoon() {
        let oil = MealPhotoItem.oil(matching: nil)
        XCTAssertEqual(oil.origin, .oil)
        XCTAssertEqual(oil.amount, 14)
        XCTAssertEqual(oil.nutrients.calories, 126, accuracy: 0.0001)
    }

    // MARK: Feedback calculator

    private func feedback(
        suggested: [MealPhotoSuggestedFood], final: [MealPhotoItem], answer: MealPhotoHiddenFatAnswer = .skipped
    ) -> MealPhotoFeedback {
        .make(requestID: "r1", model: "m", suggested: suggested, final: final, hiddenFatAnswer: answer)
    }

    func testFeedbackCountsKeptEditedRemovedAndAdded() {
        let a = MealPhotoSuggestedFood(name: "A", grams: 100)
        let b = MealPhotoSuggestedFood(name: "B", grams: 200)
        let c = MealPhotoSuggestedFood(name: "C", grams: 50)
        let d = MealPhotoSuggestedFood(name: "D", grams: 80)
        let rice = food(servingGrams: 100)
        let itemA = MealPhotoItem.suggested(a, food: rice)
        var itemB = MealPhotoItem.suggested(b, food: rice)
        itemB.amount = 300
        var itemC = MealPhotoItem.suggested(c, food: rice)
        itemC.amount = 40
        let added = MealPhotoItem.added(food: rice)
        let result = feedback(suggested: [a, b, c, d], final: [itemA, itemB, itemC, added, .oil(matching: nil)], answer: .yes)
        XCTAssertEqual(result.suggested, 4)
        XCTAssertEqual(result.keptUnchanged, 1)
        XCTAssertEqual(result.gramsEdited, 2)
        XCTAssertEqual(result.removed, 1)
        XCTAssertEqual(result.added, 1, "The oil item is reported through the hidden fat answer")
        XCTAssertEqual(result.medianGramChangePct ?? 0, 35, accuracy: 0.0001)  // +50% and -20%: median of |50|, |20|
        XCTAssertEqual(result.hiddenFatAnswer, .yes)
    }

    func testFeedbackWithNoEditsHasNullMedian() throws {
        let a = MealPhotoSuggestedFood(name: "A", grams: 100)
        let result = feedback(suggested: [a], final: [MealPhotoItem.suggested(a, food: food(servingGrams: 100))])
        XCTAssertNil(result.medianGramChangePct)
        let json = try XCTUnwrap(String(data: JSONEncoder().encode(result), encoding: .utf8))
        XCTAssertTrue(json.contains(#""medianGramChangePct":null"#), json)
        XCTAssertFalse(json.contains("name"), "Feedback must not contain food names")
    }

    func testVolumeOnlyConfirmationCountsAsEditWithoutPercentage() {
        let drink = MealPhotoSuggestedFood(name: "Juice", grams: nil, volumeMl: 250)
        var item = MealPhotoItem.suggested(drink, food: food(servingGrams: 248))
        item.amount = 248
        let result = feedback(suggested: [drink], final: [item])
        XCTAssertEqual(result.gramsEdited, 1)
        XCTAssertNil(result.medianGramChangePct)
    }

    // MARK: Household portions, chain items, packaged ranking

    /// The container must outlive the matcher: a context whose container is gone crashes the test process.
    private var container: ModelContainer?

    private func matcher() throws -> MealPhotoMatcher {
        let container = try ModelContainer(
            for: FoodItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        self.container = container
        return MealPhotoMatcher(modelContext: container.mainContext)
    }

    private func parsedFirstFood(_ json: String) throws -> MealPhotoSuggestedFood {
        try XCTUnwrap(MealPhotoResponseParser.parse(response(foods: "[\(json)]")).foods.first)
    }

    private let pancakeMatch =
        #"{"source":"usdaFNDDS","fdcId":2708304,"description":"Pancakes, plain","per100g":{"calories":282,"protein":7.41,"carbs":35.32,"fat":12.07},"portions":[{"label":"1 medium pancake","grams":50},{"label":"1 large pancake","grams":90}],"portionUnitMatched":true}"#

    func testPortionDraftScalesPer100GramValuesByGramWeight() throws {
        let food = try parsedFirstFood(#"{"name":"Pancakes","grams":120,"count":3,"unit":"pancake","match":\#(pancakeMatch)}"#)
        let resolved = try XCTUnwrap(try matcher().resolve(food))
        XCTAssertEqual(resolved.draft.servingDescription, "1 medium pancake (50 g)")
        XCTAssertEqual(resolved.draft.gramsPerServing, 50)
        XCTAssertEqual(resolved.draft.caloriesPerServing, 141, accuracy: 0.0001)
        XCTAssertEqual(resolved.draft.externalProductID, "usda-fndds:2708304:1-medium-pancake")
        XCTAssertEqual(resolved.servings, 3)
        let item = MealPhotoItem.suggested(food, food: resolved.draft, servings: resolved.servings)
        XCTAssertEqual(item.quantityMode, .servings)
        XCTAssertEqual(item.amount, 3)
        XCTAssertEqual(item.nutrients.calories, 423, accuracy: 0.0001)
        XCTAssertEqual(item.gramsEaten ?? 0, 150, accuracy: 0.0001)
    }

    func testPortionIsIgnoredWithoutAUnitMatchAndGramsStayTheDefault() throws {
        let unmatched = pancakeMatch.replacingOccurrences(of: #","portionUnitMatched":true"#, with: "")
        let food = try parsedFirstFood(#"{"name":"Pancakes","grams":120,"count":3,"unit":"bowl","match":\#(unmatched)}"#)
        let resolved = try XCTUnwrap(try matcher().resolve(food))
        XCTAssertEqual(resolved.draft.servingDescription, "100 g")
        XCTAssertNil(resolved.servings)
        let item = MealPhotoItem.suggested(food, food: resolved.draft, servings: resolved.servings)
        XCTAssertEqual(item.quantityMode, .grams)
        XCTAssertEqual(item.amount, 120)
    }

    func testUnitWithoutCountDefaultsToOneServingAndBadCountsAreDropped() throws {
        let one = try parsedFirstFood(#"{"name":"Pancake","grams":50,"unit":"pancake","match":\#(pancakeMatch)}"#)
        XCTAssertNil(one.count)
        XCTAssertEqual(try matcher().resolve(one)?.servings, 1)
        for bad in ["0", "-2", "1e999"] {
            let food = try parsedFirstFood(#"{"name":"Pancake","grams":50,"count":\#(bad),"unit":"pancake"}"#)
            XCTAssertNil(food.count, "count \(bad) must be ignored")
        }
        XCTAssertEqual(try parsedFirstFood(#"{"name":"Toast","grams":50,"count":4000,"unit":"slice"}"#).count, 100)
    }

    func testVolumeOnlyDrinkWithoutCountStillAsksForAnAmountEvenWhenPortionsExist() throws {
        let latte =
            #"{"source":"usdaFNDDS","fdcId":2710386,"description":"Coffee, Latte","per100g":{"calories":43,"protein":2.81,"carbs":4.35,"fat":1.61},"portions":[{"label":"1 fl oz","grams":30},{"label":"1 cup (8 fl oz)","grams":240}]}"#
        let food = try parsedFirstFood(#"{"name":"Latte","grams":null,"volumeMl":350,"match":\#(latte)}"#)
        let resolved = try XCTUnwrap(try matcher().resolve(food))
        let item = MealPhotoItem.suggested(food, food: resolved.draft, servings: resolved.servings)
        XCTAssertNil(resolved.servings)
        XCTAssertNil(item.amount)
        XCTAssertFalse(item.isReadyToLog)
    }

    private let chainEntry =
        #"{"source":"restaurantMenus","id":"restaurant:starbucks:caffe latte:grande 16 fl oz","externalProductID":"restaurant:starbucks:caffe latte:grande 16 fl oz","name":"Starbucks Caffè Latte","brand":"Starbucks","servingDescription":"Grande 16 fl oz","nutrition":{"calories":190,"protein":13,"carbs":19,"fat":7},"requiredReviewNutrients":[]}"#

    func testChainEntryIsOneServingWithNoGramClaim() throws {
        let food = try parsedFirstFood(#"{"name":"Starbucks Caffè Latte","grams":null,"chain":\#(chainEntry),"alternates":[]}"#)
        let resolved = try XCTUnwrap(try matcher().resolve(food))
        let item = MealPhotoItem.suggested(food, food: resolved.draft, servings: resolved.servings)
        XCTAssertEqual(item.quantityMode, .servings)
        XCTAssertEqual(item.amount, 1)
        XCTAssertNil(item.gramsEaten, "A volume row must not claim grams")
        XCTAssertEqual(item.nutrients.calories, 190, accuracy: 0.0001)
        XCTAssertTrue(item.isReadyToLog)
    }

    func testChainEntryWithMissingNutritionFallsBackToTheGenericMatch() throws {
        let review = chainEntry.replacingOccurrences(of: #""requiredReviewNutrients":[]"#, with: #""requiredReviewNutrients":["fat"]"#)
        let latte =
            #"{"source":"usdaFNDDS","fdcId":2710386,"description":"Coffee, Latte","per100g":{"calories":43,"protein":2.81,"carbs":4.35,"fat":1.61}}"#
        let food = try parsedFirstFood(#"{"name":"Latte","grams":null,"volumeMl":350,"match":\#(latte),"chain":\#(review)}"#)
        XCTAssertEqual(try matcher().resolve(food)?.draft.name, "Coffee, Latte")
    }

    func testChangingAPortionFoodReturnsToGrams() throws {
        let food = try parsedFirstFood(#"{"name":"Pancakes","grams":120,"count":3,"unit":"pancake","match":\#(pancakeMatch)}"#)
        let resolved = try XCTUnwrap(try matcher().resolve(food))
        var item = MealPhotoItem.suggested(food, food: resolved.draft, servings: resolved.servings)
        item.replaceFood(with: self.food(servingGrams: 100))
        XCTAssertEqual(item.quantityMode, .grams)
        XCTAssertEqual(item.amount, 150)
    }

    func testOldWorkerPayloadWithoutNewFieldsStillParses() throws {
        let food = try parsedFirstFood(
            #"{"name":"Rice","grams":150,"match":{"source":"usdaFNDDS","fdcId":1,"description":"Rice","per100g":{"calories":130}}}"#)
        XCTAssertNil(food.count)
        XCTAssertNil(food.chain)
        XCTAssertTrue(food.alternates.isEmpty)
        XCTAssertNil(food.match?.portions)
    }

    private func remote(_ name: String, serving: String, calories: Double? = 100) -> RemoteSearchResult {
        let nutrition = calories.map { #"{"calories":\#($0),"protein":1,"fat":1,"carbs":1}"# } ?? "{}"
        let review = calories == nil ? #"["calories"]"# : "[]"
        let key = "\(name)|\(serving)"
        let json =
            #"{"id":"\#(key)","source":"openFoodFacts","externalProductID":"\#(key)","name":"\#(name)","#
            + #""servingDescription":"\#(serving)","nutrition":\#(nutrition),"requiredReviewNutrients":\#(review)}"#
        return try! JSONDecoder().decode(RemoteSearchResult.self, from: Data(json.utf8))
    }

    func testPackagedRankingDemotesBasisAndWholeContainerRowsWithoutDroppingThem() {
        let rows = [
            remote("Half & Half", serving: "100 g", calories: 133),
            remote("Half", serving: "1 container (946 g)", calories: 1200),
            remote("No nutrition", serving: "2 tbsp", calories: nil),
            remote("Half and half", serving: "2 Tbsp (30 g)", calories: 40),
            remote("Creamer", serving: "1 creamer", calories: 10),
            remote("Half & Half", serving: "100 ml", calories: 130)
        ]
        let ranked = PackagedSearchRanking.ranked(rows)
        let expected = ["2 Tbsp (30 g)", "1 creamer", "100 g", "1 container (946 g)", "100 ml", "2 tbsp"]
        XCTAssertEqual(ranked.map(\.servingDescription), expected)
        XCTAssertEqual(ranked.count, rows.count)
        XCTAssertEqual(PackagedSearchRanking.ranked(rows.filter { $0.servingDescription.hasPrefix("100") }).count, 2)
    }
}
