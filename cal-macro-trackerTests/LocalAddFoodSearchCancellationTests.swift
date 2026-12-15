import SwiftData
import XCTest

@testable import cal_macro_tracker

/// Failure list: build/evidence/2026-12-14-perf-fixes/failure-modes.md (R4).
final class LocalAddFoodSearchCancellationTests: XCTestCase {
    private var container: ModelContainer!

    @MainActor
    override func setUpWithError() throws {
        container = try AppModelContainerFactory.makePreviewContainer()
        try CommonFoodSeedLoader.reconcile(modelContext: container.mainContext)
        try container.mainContext.save()
        XCTAssertGreaterThan(try container.mainContext.fetchCount(FetchDescriptor<FoodItem>()), 1_000)
    }

    func testASearchThatIsNotCancelledStillFindsFoods() async throws {
        let container = try XCTUnwrap(container)
        let (candidates, results) = await Task.detached { () -> (Int, Int) in
            let context = ModelContext(container)
            let candidates = (try? FoodItemLocalSearch.fetchedCandidates(in: context, matching: "chicken rice").count) ?? 0
            return (candidates, LocalAddFoodSearch.results(matching: "chicken", in: ModelContext(container)).count)
        }.value
        XCTAssertGreaterThan(candidates, 0)
        XCTAssertGreaterThan(results, 0)
    }

    func testACancelledSearchStopsBeforeTheNextFetchAndReturnsNothing() async throws {
        let container = try XCTUnwrap(container)
        let outcome = await Task.detached { () -> (cancelledError: Bool, results: Int) in
            withUnsafeCurrentTask { $0?.cancel() }
            var threwCancellation = false
            do {
                _ = try FoodItemLocalSearch.fetchedCandidates(in: ModelContext(container), matching: "chicken rice")
            } catch is CancellationError {
                threwCancellation = true
            } catch {}
            let results = LocalAddFoodSearch.results(matching: "chicken", in: ModelContext(container)).count
            return (threwCancellation, results)
        }.value
        XCTAssertTrue(outcome.cancelledError, "fetchedCandidates must notice the cancellation between its fetches")
        XCTAssertEqual(outcome.results, 0)
    }

    @MainActor
    func testACancelledEmptyQueryAndMealSearchReturnNothingAndStopBetweenMealFetches() async throws {
        let container = try XCTUnwrap(container)
        let context = container.mainContext
        let food = FoodItem(
            name: "Rice", source: .custom, servingDescription: "1 cup", caloriesPerServing: 200, proteinPerServing: 4,
            fatPerServing: 1, carbsPerServing: 44)
        let meal = Meal(name: "Rice bowl")
        context.insert(food)
        context.insert(meal)
        context.insert(MealComponent(mealID: meal.id, foodItemID: food.id, quantityMode: .servings, quantityAmount: 1))
        try context.save()
        let outcome = await Task.detached { () -> (live: [Int], cancelled: [Int], summaryThrew: Bool) in
            let live = ["", "rice"].map {
                LocalAddFoodSearch.results(matching: $0, in: ModelContext(container)).count
            }
            let meals = (try? ModelContext(container).fetch(FetchDescriptor<Meal>())) ?? []
            withUnsafeCurrentTask { $0?.cancel() }
            let cancelled = ["", "rice"].map {
                LocalAddFoodSearch.results(matching: $0, in: ModelContext(container)).count
            }
            var threw = false
            do {
                _ = try MealRepository.nutritionSummaries(for: meals, in: ModelContext(container))
            } catch is CancellationError {
                threw = true
            } catch {}
            return (live, cancelled, threw)
        }.value
        XCTAssertTrue(outcome.live.allSatisfy { $0 > 0 }, "an uncancelled search finds foods and the meal")
        XCTAssertEqual(outcome.cancelled, [0, 0])
        XCTAssertTrue(outcome.summaryThrew, "meal summaries stop between their two fetches")
    }

    /// Cancelling while the work runs ends it early: the search finishes far sooner than the same search left alone.
    func testCancellingARunningSearchEndsItEarly() async throws {
        let container = try XCTUnwrap(container)
        let queries = ["a", "chicken rice", "e", "salmon", "pasta", "o", "bread"]
        let fullRun = await Task.detached {
            let start = ContinuousClock.now
            for _ in 0..<20 { for query in queries { _ = LocalAddFoodSearch.results(matching: query, in: ModelContext(container)) } }
            return ContinuousClock.now - start
        }.value
        let task = Task.detached {
            let start = ContinuousClock.now
            for _ in 0..<20 {
                for query in queries {
                    // Each pass checks for cancellation on its own; the loop does not.
                    let rows = LocalAddFoodSearch.results(matching: query, in: ModelContext(container))
                    if Task.isCancelled { return (ContinuousClock.now - start, rows.isEmpty) }
                }
            }
            return (ContinuousClock.now - start, false)
        }
        try await Task.sleep(for: fullRun / 10)
        task.cancel()
        let (elapsed, lastWasEmpty) = await task.value
        XCTAssertLessThan(elapsed, fullRun / 2, "cancelled after a tenth of the full run, finished at \(elapsed) of \(fullRun)")
        XCTAssertTrue(lastWasEmpty, "the search that saw the cancellation returned no rows")
    }
}
