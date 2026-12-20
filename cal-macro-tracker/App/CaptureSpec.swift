#if DEBUG
import Foundation

/// Marketing-capture dataset read from the JSON file named by `MACROS_FIXTURE_CAPTURE_SPEC` (UI fixture only).
/// It only feeds the in-memory fixture store and the DEBUG meal photo mock; nothing here ships.
struct CaptureSpec: Decodable {
    struct Per100g: Decodable {
        let kcal: Double
        let protein: Double
        let carbs: Double
        let fat: Double
    }

    struct Ingredient: Decodable {
        let name: String
        let grams: Double
        let per100g: Per100g
    }

    struct SavedMeal: Decodable {
        let name: String
        let components: [Ingredient]
    }

    /// One logged food on Today. Nutrition is per serving; `servings` defaults to 1.
    struct TodayFood: Decodable {
        let name: String
        let serving: String?
        let grams: Double?
        let kcal: Double
        let protein: Double
        let carbs: Double
        let fat: Double
        let servings: Double?
    }

    struct Goals: Decodable {
        let kcal: Double
        let protein: Double
        let carbs: Double
        let fat: Double
    }

    struct PhotoFood: Decodable {
        let name: String
        let grams: Double
        let per100g: Per100g
    }

    let savedMeal: SavedMeal?
    let today: [TodayFood]?
    let goals: Goals?
    let mealPhoto: [PhotoFood]?

    static let current: CaptureSpec? = {
        guard UITestFixture.current != nil,
            let path = ProcessInfo.processInfo.environment["MACROS_FIXTURE_CAPTURE_SPEC"],
            let data = FileManager.default.contents(atPath: path)
        else { return nil }
        return try? JSONDecoder().decode(CaptureSpec.self, from: data)
    }()

    /// A worker-shaped estimate for the meal photo mock, built from `mealPhoto`.
    var mealPhotoResponseJSON: String? {
        guard let mealPhoto else { return nil }
        let foods: [[String: Any]] = mealPhoto.enumerated().map { index, food in
            [
                "name": food.name, "grams": food.grams, "preparation": NSNull(), "hiddenFatLikely": false,
                "volumeMl": NSNull(),
                "match": [
                    "source": "usdaFNDDS", "fdcId": 9_000_000 + index, "description": food.name,
                    "per100g": [
                        "calories": food.per100g.kcal, "protein": food.per100g.protein,
                        "carbs": food.per100g.carbs, "fat": food.per100g.fat
                    ]
                ]
            ]
        }
        let body: [String: Any] = ["requestId": "capture-spec", "model": "capture-spec", "status": "ok", "foods": foods]
        return (try? JSONSerialization.data(withJSONObject: body)).flatMap { String(data: $0, encoding: .utf8) }
    }
}
#endif
