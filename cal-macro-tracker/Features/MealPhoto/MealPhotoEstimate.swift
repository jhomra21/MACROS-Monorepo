import Foundation

/// A validated meal photo estimate. The model only names foods and weights; nutrition always comes from matched food data.
nonisolated struct MealPhotoEstimate: Equatable, Sendable {
    enum Status: String, Sendable {
        case ok
        case notFood = "not_food"
        case unclear
        case packaged
    }

    let requestID: String
    let model: String
    let status: Status
    let foods: [MealPhotoSuggestedFood]
    let product: PackagedMealPhotoProduct?
    let mealName: String?
}

nonisolated struct PackagedMealPhotoProduct: Decodable, Equatable, Sendable {
    let brand: String?
    let name: String?
    let variant: String?
    let size: String?

    var searchQuery: String? {
        PackagedPhotoSearchQuery.fromProduct(self)
    }
}

/// A household portion from the FNDDS portion table, with its published gram weight.
nonisolated struct MealPhotoPortion: Decodable, Equatable, Sendable {
    let label: String
    let grams: Double
}

nonisolated struct MealPhotoFoodMatch: Decodable, Equatable, Sendable {
    let source: String
    let fdcId: Int
    let description: String
    let per100g: Nutrients
    /// Absent from older Workers. When present, `portions[0]` is first only if `portionUnitMatched` says it is the unit the photo showed.
    var portions: [MealPhotoPortion]? = nil
    var portionUnitMatched: Bool? = nil

    struct Nutrients: Decodable, Equatable, Sendable {
        let calories: Double?
        let protein: Double?
        let carbs: Double?
        let fat: Double?
        let saturatedFat: Double?
        let fiber: Double?
        let sugars: Double?
        let sodium: Double?
        let cholesterol: Double?
    }
}

nonisolated struct MealPhotoSuggestedFood: Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let grams: Double?
    let preparation: String?
    let hiddenFatLikely: Bool
    let hiddenFat: MealPhotoHiddenFat?
    let volumeMl: Double?
    let match: MealPhotoFoodMatch?
    /// Countable items the photo showed (3 pancakes) and the household unit they were counted in.
    let count: Double?
    let unit: String?
    /// The official menu entry for a chain item the photo showed. Its per-serving values come from the Worker's menu tables.
    let chain: RemoteSearchResult?
    /// Generic matches for the parts of a chain item, offered behind Change food.
    let alternates: [MealPhotoFoodMatch]

    init(
        id: UUID = UUID(), name: String, grams: Double?, preparation: String? = nil,
        hiddenFatLikely: Bool = false, hiddenFat: MealPhotoHiddenFat? = nil,
        volumeMl: Double? = nil, match: MealPhotoFoodMatch? = nil,
        count: Double? = nil, unit: String? = nil, chain: RemoteSearchResult? = nil, alternates: [MealPhotoFoodMatch] = []
    ) {
        self.id = id
        self.name = name
        self.grams = grams
        self.preparation = preparation
        self.hiddenFatLikely = hiddenFatLikely
        self.hiddenFat = hiddenFat
        self.volumeMl = volumeMl
        self.match = match
        self.count = count
        self.unit = unit
        self.chain = chain
        self.alternates = alternates
    }
}

nonisolated struct MealPhotoHiddenFat: Decodable, Equatable, Sendable {
    enum Kind: String, Decodable, CaseIterable, Sendable { case oil, butter, dressing }
    let kind: Kind
    let teaspoons: Double
}

/// Parses and sanitizes the Worker response. Malformed foods are dropped instead of failing the whole scan.
nonisolated enum MealPhotoResponseParser {
    static let maximumFoods = 15
    static let maximumGrams = 3_000.0
    static let maximumNameLength = 80
    static let maximumCount = 100.0
    static let maximumMealNameLength = 60

    enum ParseError: Error { case invalidResponse }

    private struct Raw: Decodable {
        let requestId: String?
        let model: String?
        let status: String?
        let foods: [RawFood]?
        let product: PackagedMealPhotoProduct?
        let mealName: String?

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: Key.self)
            requestId = try? container.decode(String.self, forKey: .requestId)
            model = try? container.decode(String.self, forKey: .model)
            status = try? container.decode(String.self, forKey: .status)
            foods = try? container.decode([RawFood].self, forKey: .foods)
            product = try? container.decodeIfPresent(PackagedMealPhotoProduct.self, forKey: .product)
            mealName = try? container.decode(String.self, forKey: .mealName)
        }

        private enum Key: String, CodingKey { case requestId, model, status, foods, product, mealName }
    }

    private struct RawFood: Decodable {
        let name: String?
        let grams: Double?
        let preparation: String?
        let hiddenFatLikely: Bool?
        let volumeMl: Double?
        let match: MealPhotoFoodMatch?
        let count: Double?
        let unit: String?
        let chain: RemoteSearchResult?
        let alternates: [MealPhotoFoodMatch]?
        let hiddenFat: RawHiddenFat?

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: Key.self)
            name = try? container.decode(String.self, forKey: .name)
            grams = try? container.decode(Double.self, forKey: .grams)
            preparation = try? container.decode(String.self, forKey: .preparation)
            hiddenFatLikely = try? container.decode(Bool.self, forKey: .hiddenFatLikely)
            volumeMl = try? container.decode(Double.self, forKey: .volumeMl)
            match = try? container.decodeIfPresent(MealPhotoFoodMatch.self, forKey: .match)
            count = try? container.decode(Double.self, forKey: .count)
            unit = try? container.decode(String.self, forKey: .unit)
            chain = try? container.decodeIfPresent(RemoteSearchResult.self, forKey: .chain)
            alternates = try? container.decodeIfPresent([MealPhotoFoodMatch].self, forKey: .alternates)
            hiddenFat = try? container.decodeIfPresent(RawHiddenFat.self, forKey: .hiddenFat)
        }

        private enum Key: String, CodingKey {
            case name, grams, preparation, hiddenFatLikely, hiddenFat, volumeMl, match, count, unit, chain, alternates
        }
    }

    private struct RawHiddenFat: Decodable {
        let kind: String?
        let teaspoons: Double?

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: Key.self)
            kind = try? container.decode(String.self, forKey: .kind)
            teaspoons = try? container.decode(Double.self, forKey: .teaspoons)
        }

        private enum Key: String, CodingKey { case kind, teaspoons }
    }

    static func parse(_ data: Data) throws -> MealPhotoEstimate {
        guard let raw = try? JSONDecoder().decode(Raw.self, from: data),
            let requestID = raw.requestId, !requestID.isEmpty,
            let model = raw.model,
            let status = raw.status.flatMap(MealPhotoEstimate.Status.init(rawValue:))
        else { throw ParseError.invalidResponse }
        let foods = status == .ok ? (raw.foods ?? []).compactMap(sanitized).prefix(maximumFoods) : []
        return MealPhotoEstimate(
            requestID: requestID,
            model: model,
            status: status,
            foods: Array(foods),
            product: status == .packaged ? raw.product : nil,
            mealName: status == .ok ? raw.mealName.flatMap(sanitizedMealName) : nil
        )
    }

    private static func sanitized(_ raw: RawFood) -> MealPhotoSuggestedFood? {
        guard let name = raw.name?.trimmingCharacters(in: .whitespacesAndNewlines),
            !name.isEmpty, name.count <= maximumNameLength
        else { return nil }
        // A zero or non-finite weight is not a usable estimate; the user is asked for a quantity instead.
        let grams = raw.grams.flatMap { $0.isFinite && $0 > 0 ? min($0, maximumGrams) : nil }
        let volumeMl = raw.volumeMl.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        return MealPhotoSuggestedFood(
            name: name,
            grams: grams,
            preparation: raw.preparation.flatMap(TextNormalization.trimmedNonEmpty),
            hiddenFatLikely: raw.hiddenFatLikely ?? false,
            hiddenFat: sanitized(raw.hiddenFat),
            volumeMl: volumeMl,
            match: raw.match,
            count: raw.count.flatMap { $0.isFinite && $0 > 0 ? min($0, maximumCount) : nil },
            unit: raw.unit.flatMap(TextNormalization.trimmedNonEmpty),
            chain: raw.chain,
            alternates: raw.alternates ?? []
        )
    }

    private static func sanitizedMealName(_ value: String) -> String? {
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return !name.isEmpty && name.count <= maximumMealNameLength ? name : nil
    }

    private static func sanitized(_ raw: RawHiddenFat?) -> MealPhotoHiddenFat? {
        guard let raw, let kind = raw.kind.flatMap(MealPhotoHiddenFat.Kind.init(rawValue:)),
            let teaspoons = raw.teaspoons, teaspoons.isFinite, teaspoons > 0
        else { return nil }
        return MealPhotoHiddenFat(kind: kind, teaspoons: min(6, max(0.5, teaspoons)))
    }
}
