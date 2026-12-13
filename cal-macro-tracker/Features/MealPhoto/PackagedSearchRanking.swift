import Foundation

/// Orders packaged-product matches so a row the user can log straight away is never buried under one with no nutrition,
/// and a row with a real serving sits above one whose only serving is a 100 g basis or a whole container.
enum PackagedSearchRanking {
    static func ranked(_ results: [RemoteSearchResult]) -> [RemoteSearchResult] {
        var seen = Set<String>()
        let unique = results.filter { seen.insert(identity(of: $0)).inserted }
        // A sort key, not a filter: every row stays, and rows within a tier keep the server's order.
        let tiers = unique.map { tier(of: $0) }
        return unique.indices.sorted { (tiers[$0], $0) < (tiers[$1], $1) }.map { unique[$0] }
    }

    /// 0 usable with a real serving, 1 usable but only a basis or whole container, 2 needs nutrition review.
    private static func tier(of result: RemoteSearchResult) -> Int {
        guard result.nutritionPreview != nil else { return 2 }
        return isBasisOrWholeContainer(result.servingDescription) ? 1 : 0
    }

    private static let basisOrContainer = try! Regex(
        #"^(100\s?(g|gr|grams?|ml)|1\s+(whole\s+|entire\s+)?(container|package|pack|tub|jar|carton|bag|box)(\s*\(.*\))?)$"#
    ).ignoresCase()

    static func isBasisOrWholeContainer(_ serving: String) -> Bool {
        serving.trimmingCharacters(in: .whitespacesAndNewlines).wholeMatch(of: basisOrContainer) != nil
    }

    private static func identity(of result: RemoteSearchResult) -> String {
        [
            result.name, result.brand ?? "", result.servingDescription,
            result.nutritionPreview.map { String($0.calories) } ?? "none"
        ]
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        .joined(separator: "|")
    }
}
