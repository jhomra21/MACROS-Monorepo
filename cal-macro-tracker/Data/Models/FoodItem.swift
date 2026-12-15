import Foundation
import SwiftData

@Model
final class FoodItem {
    var id: UUID
    var name: String
    var brand: String?
    var source: String
    var sourceIdentifier: String?
    var barcode: String?
    var externalProductID: String?
    var sourceName: String?
    var sourceURL: String?
    var imageKey: String?
    var servingDescription: String
    var gramsPerServing: Double?
    var caloriesPerServing: Double
    var proteinPerServing: Double
    var fatPerServing: Double
    var carbsPerServing: Double
    var saturatedFatPerServing: Double?
    var fiberPerServing: Double?
    var sugarsPerServing: Double?
    var addedSugarsPerServing: Double?
    var sodiumPerServing: Double?
    var cholesterolPerServing: Double?
    var secondaryNutrientBackfillStateRaw: String?
    var searchableText: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        brand: String? = nil,
        source: FoodSource,
        sourceIdentifier: String? = nil,
        barcode: String? = nil,
        externalProductID: String? = nil,
        sourceName: String? = nil,
        sourceURL: String? = nil,
        imageKey: String? = nil,
        servingDescription: String,
        gramsPerServing: Double? = nil,
        caloriesPerServing: Double,
        proteinPerServing: Double,
        fatPerServing: Double,
        carbsPerServing: Double,
        saturatedFatPerServing: Double? = nil,
        fiberPerServing: Double? = nil,
        sugarsPerServing: Double? = nil,
        addedSugarsPerServing: Double? = nil,
        sodiumPerServing: Double? = nil,
        cholesterolPerServing: Double? = nil,
        secondaryNutrientBackfillState: SecondaryNutrientBackfillState? = .current,
        aliases: [String] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.brand = brand
        self.source = source.rawValue
        self.sourceIdentifier = sourceIdentifier
        self.barcode = barcode
        self.externalProductID = externalProductID
        self.sourceName = sourceName
        self.sourceURL = sourceURL
        self.imageKey = imageKey
        self.servingDescription = servingDescription
        self.gramsPerServing = gramsPerServing
        self.caloriesPerServing = caloriesPerServing
        self.proteinPerServing = proteinPerServing
        self.fatPerServing = fatPerServing
        self.carbsPerServing = carbsPerServing
        self.saturatedFatPerServing = saturatedFatPerServing
        self.fiberPerServing = fiberPerServing
        self.sugarsPerServing = sugarsPerServing
        self.addedSugarsPerServing = addedSugarsPerServing
        self.sodiumPerServing = sodiumPerServing
        self.cholesterolPerServing = cholesterolPerServing
        self.secondaryNutrientBackfillStateRaw = secondaryNutrientBackfillState?.rawValue
        self.searchableText = FoodItem.makeSearchableText(name: name, brand: brand, barcode: barcode, aliases: aliases)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var sourceKind: FoodSource {
        FoodSource(rawValue: source) ?? .custom
    }

    var isMissingAllSecondaryNutrients: Bool {
        saturatedFatPerServing == nil
            && fiberPerServing == nil
            && sugarsPerServing == nil
            && addedSugarsPerServing == nil
            && sodiumPerServing == nil
            && cholesterolPerServing == nil
    }

    var secondaryNutrientBackfillState: SecondaryNutrientBackfillState? {
        get {
            guard let secondaryNutrientBackfillStateRaw else { return nil }
            return SecondaryNutrientBackfillState(rawValue: secondaryNutrientBackfillStateRaw)
        }
        set {
            secondaryNutrientBackfillStateRaw = newValue?.rawValue
        }
    }

    var expectedSearchableText: String {
        FoodItem.makeSearchableText(name: name, brand: brand, barcode: barcode, aliases: [])
    }

    var needsSearchableTextRepair: Bool {
        searchableText != expectedSearchableText
    }

    func normalizeForPersistence() {
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        servingDescription = servingDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        brand = TextNormalization.trimmedNonEmpty(brand)
        barcode = TextNormalization.trimmedNonEmpty(barcode)
        externalProductID = TextNormalization.trimmedNonEmpty(externalProductID)
        sourceName = TextNormalization.trimmedNonEmpty(sourceName)
        sourceURL = TextNormalization.trimmedNonEmpty(sourceURL)
        imageKey = TextNormalization.trimmedNonEmpty(imageKey)

        updateSearchableText()
    }

    func updateSearchableText(with aliases: [String] = [], updateTimestamp: Bool = true) {
        searchableText = FoodItem.makeSearchableText(name: name, brand: brand, barcode: barcode, aliases: aliases)
        if updateTimestamp {
            updatedAt = .now
        }
    }

    private static func makeSearchableText(name: String, brand: String?, barcode: String?, aliases: [String]) -> String {
        var seen = Set<String>()
        return ([name, brand, barcode] + aliases)
            .compactMap(normalizedSearchValue)
            .map(FoodItemLocalSearch.searchableIndexValue)
            .filter { seen.insert($0).inserted }
            .joined(separator: FoodItemLocalSearch.searchableValueSeparator)
    }

    private static func normalizedSearchValue(_ value: String?) -> String? {
        guard let value = TextNormalization.trimmedNonEmpty(value) else { return nil }
        return FoodItemSearchQuery.normalize(value)
    }
}

nonisolated struct FoodItemSearchQuery: Hashable {
    let normalizedText: String
    let tokens: Set<String>

    init(_ query: String) {
        let normalizedText = Self.normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        self.normalizedText = normalizedText
        tokens = Set(Self.tokenize(normalizedText))
    }

    var searchTerm: String {
        tokens.sorted().first(where: { $0.allSatisfy(\.isNumber) })
            ?? tokens.sorted {
                $0.count == $1.count ? $0 < $1 : $0.count > $1.count
            }.first
            ?? normalizedText
    }

    var foldedSearchTokens: [String] {
        Array(Set(Self.tokenize(normalizedText).map(FoodItemLocalSearch.singularize)))
            .filter { $0.count > 1 || $0.allSatisfy(\.isNumber) }
            .sorted()
    }

    nonisolated static func normalize(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
    }

    nonisolated static func tokenize(_ value: String) -> [String] {
        normalize(value)
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    var isEmpty: Bool {
        normalizedText.isEmpty
    }
}

nonisolated enum FoodItemLocalSearch {
    static let searchableValueSeparator = "\n"
    nonisolated static let searchableIndexSeparator = "\u{001F}"

    nonisolated static func searchableIndexValue(_ value: String) -> String {
        let indexTokens = Set(FoodItemSearchQuery.tokenize(value).map(singularize)).sorted()
        return value + searchableIndexSeparator + indexTokens.joined(separator: " ")
    }

    static func fetchedCandidates(in context: ModelContext, matching query: String) throws -> [FoodItem] {
        let searchQuery = FoodItemSearchQuery(query)
        let normalizedQuery = searchQuery.normalizedText
        let fieldPrefixQuery = " \(normalizedQuery)"
        var candidates: [FoodItem] = []
        var seen = Set<UUID>()

        func append(_ foods: [FoodItem]) {
            for food in foods where seen.insert(food.id).inserted {
                candidates.append(food)
            }
        }

        var prefixDescriptor = FetchDescriptor<FoodItem>(
            predicate: #Predicate { food in
                food.searchableText.starts(with: normalizedQuery)
                    || food.searchableText.localizedStandardContains(fieldPrefixQuery)
            },
            sortBy: [SortDescriptor(\.name)]
        )
        prefixDescriptor.fetchLimit = 60
        append(try context.fetch(prefixDescriptor))

        for token in searchQuery.foldedSearchTokens {
            // Each fetch can scan a large table, so a search that was replaced stops before the next one.
            try Task.checkCancellation()
            var tokenDescriptor = FetchDescriptor<FoodItem>(
                predicate: #Predicate { food in
                    food.searchableText.localizedStandardContains(token)
                },
                sortBy: [SortDescriptor(\.name)]
            )
            tokenDescriptor.fetchLimit = 250
            append(try context.fetch(tokenDescriptor))
        }

        return candidates
    }

    private struct SearchMatch {
        let food: FoodItem
        let rank: Int
        let searchPriority: Int?
        let nameSegmentCount: Int
        let nameLength: Int
    }

    static func rankedFoods(
        _ foods: [FoodItem],
        matching query: String,
        priorities: [String: Int] = [:]
    ) -> [FoodItem] {
        let searchQuery = FoodItemSearchQuery(query)
        guard searchQuery.isEmpty == false else { return foods }

        let searchMatches: [SearchMatch] = foods.compactMap { food in
            guard let rank = rank(for: food, matching: searchQuery) else {
                return nil
            }
            return SearchMatch(
                food: food,
                rank: rank,
                searchPriority: priorities[food.name],
                nameSegmentCount: food.name.split(separator: ",").count,
                nameLength: food.name.count
            )
        }

        let rankedMatches = searchMatches.sorted { lhs, rhs in
            if lhs.rank != rhs.rank { return lhs.rank < rhs.rank }
            if lhs.searchPriority != rhs.searchPriority {
                switch (lhs.searchPriority, rhs.searchPriority) {
                case let (left?, right?): return left < right
                case (.some, .none): return true
                case (.none, .some): return false
                case (.none, .none): break
                }
            }
            if lhs.nameSegmentCount != rhs.nameSegmentCount {
                return lhs.nameSegmentCount < rhs.nameSegmentCount
            }
            if lhs.nameLength != rhs.nameLength { return lhs.nameLength < rhs.nameLength }
            let nameOrder = lhs.food.name.compare(
                rhs.food.name,
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: Locale(identifier: "en_US_POSIX")
            )
            if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
            return lhs.food.id.uuidString < rhs.food.id.uuidString
        }

        return rankedMatches.map { $0.food }
    }

    static func rank(for food: FoodItem, matching query: FoodItemSearchQuery) -> Int? {
        let queryWords = comparableWords(query.normalizedText)
        guard queryWords.isEmpty == false else { return nil }

        let nameSegments = food.name.split(separator: ",").map(String.init)
        let firstNameSegment = nameSegments.first ?? food.name
        let firstNameWords = comparableWords(firstNameSegment)
        let prefixValues = [food.name, food.brand, food.barcode]
            .compactMap { TextNormalization.trimmedNonEmpty($0).map(FoodItemSearchQuery.normalize) }
            .reduce(into: [String]()) { values, value in
                if values.contains(value) == false {
                    values.append(value)
                }
            }
        let searchableComponents = food.searchableText
            .components(separatedBy: Self.searchableValueSeparator)
            .map { $0.components(separatedBy: Self.searchableIndexSeparator).first ?? $0 }
        let aliasWords: [[String]]
        if searchableComponents.count > 1 {
            aliasWords = Array(searchableComponents.dropFirst(prefixValues.count)).map(comparableWords)
        } else {
            let prefixWordCount = prefixValues.reduce(into: 0) { count, value in
                count += comparableWords(value).count
            }
            aliasWords = [Array(comparableWords(food.searchableText).dropFirst(prefixWordCount))]
        }
        let brandWords = food.brand.map(comparableWords) ?? []
        let barcodeWords = food.barcode.map(comparableWords) ?? []
        // Lower tiers rank first: -1 barcode, 0 exact, 1 head noun, 2 name prefix, 3 brand, 4 later name segment or alias.
        let tier: Int
        if phraseEquals(barcodeWords, queryWords) {
            tier = -1
        } else if phraseEquals(firstNameWords, queryWords)
            || phraseEquals(brandWords, queryWords)
            || aliasWords.contains(where: { phraseEquals($0, queryWords) })
        {
            tier = 0
        } else if headNounMatches(firstNameWords, queryWords) {
            tier = 1
        } else if containsWords(firstNameWords, queryWords, allowingPrefix: true) {
            tier = 2
        } else if containsWords(brandWords, queryWords, allowingPrefix: true) {
            tier = 3
        } else {
            let laterNameSegments = nameSegments.dropFirst().map { comparableWords($0) }
            guard
                laterNameSegments.contains(where: { containsWords($0, queryWords, allowingPrefix: true) })
                    || aliasWords.contains(where: { containsWords($0, queryWords, allowingPrefix: true) })
            else { return nil }
            tier = 4
        }

        return tier
    }

    nonisolated private static func comparableWords(_ value: String) -> [String] {
        FoodItemSearchQuery.tokenize(value).map(singularize)
    }

    nonisolated static func singularize(_ word: String) -> String {
        if word.count > 4, word.hasSuffix("ies") {
            return String(word.dropLast(3)) + "y"
        }
        if word.count > 4, ["ches", "shes", "xes", "zes"].contains(where: word.hasSuffix) {
            return String(word.dropLast(2))
        }
        if word.count > 3, word.hasSuffix("s"), word.hasSuffix("ss") == false {
            return String(word.dropLast())
        }
        return word
    }

    nonisolated private static func phraseEquals(_ lhs: [String], _ rhs: [String]) -> Bool {
        lhs == rhs
    }

    nonisolated private static func headNounMatches(_ words: [String], _ query: [String]) -> Bool {
        query.count <= words.count && Array(words.suffix(query.count)) == query
    }

    nonisolated private static func containsWords(_ words: [String], _ query: [String], allowingPrefix: Bool) -> Bool {
        guard query.count <= words.count else { return false }
        return (0...(words.count - query.count)).contains { start in
            zip(words[start..<(start + query.count)], query).allSatisfy { word, queryWord in
                allowingPrefix ? word.hasPrefix(queryWord) : word == queryWord
            }
        }
    }
}
