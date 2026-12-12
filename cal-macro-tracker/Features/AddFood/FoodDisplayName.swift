import Foundation

enum FoodDisplayName {
    /// Search rows show "X, X" product names (a long description that ends by repeating the product name) as just X.
    /// Display only: stored names, Log Food and VoiceOver keep the full text. It collapses only when the last comma part is
    /// at least two words, starts the rest of the name on a word boundary, and is no longer than it, so a real name
    /// such as "Chicken pie, chicken" or "Wine, Light" is never changed.
    static func searchRow(_ name: String) -> String {
        guard let comma = name.lastIndex(of: ",") else { return name }
        let head = name[..<comma].trimmingCharacters(in: .whitespacesAndNewlines)
        let tail = name[name.index(after: comma)...].trimmingCharacters(in: .whitespacesAndNewlines)
        guard tail.contains(" "), tail.count >= 12, head.count >= tail.count,
            let match = head.range(of: tail, options: [.anchored, .caseInsensitive, .diacriticInsensitive]),
            head[match.upperBound...].first?.isLetter != true
        else { return name }
        return tail
    }
}
