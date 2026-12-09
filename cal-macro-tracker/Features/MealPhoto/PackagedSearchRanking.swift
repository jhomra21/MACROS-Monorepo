import Foundation

/// Orders packaged-product matches so a row the user can log straight away is never buried under one with no nutrition.
enum PackagedSearchRanking {
    static func ranked(_ results: [RemoteSearchResult]) -> [RemoteSearchResult] {
        var seen = Set<String>()
        let unique = results.filter { seen.insert(identity(of: $0)).inserted }
        return unique.filter { $0.nutritionPreview != nil } + unique.filter { $0.nutritionPreview == nil }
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
