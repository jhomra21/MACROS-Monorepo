import Foundation

enum FoodDisplayName {
    /// Search rows show "X, X" product names (a long description that ends by repeating the product name) as just X.
    /// Display only: stored names, Log Food and VoiceOver keep the full text. It collapses only when the last comma part is
    /// at least two words, starts the rest of the name on a word boundary, and is no longer than it, so a real name
    /// such as "Chicken pie, chicken" or "Wine, Light" is never changed.
    static func searchRow(_ name: String) -> String {
        titleCased(collapsingRepeat(name))
    }

    private static let acronyms: Set<String> = ["USDA", "BBQ", "PB&J"]

    /// Display only: a name stored without a single lowercase letter (USDA style "CHICKEN, BROILERS") becomes "Chicken, Broilers".
    /// Mixed-case names are untouched, and so are the few acronyms in `acronyms`.
    static func titleCased(_ name: String) -> String {
        guard name.contains(where: \.isLetter), !name.contains(where: \.isLowercase) else { return name }
        return name.split(separator: " ", omittingEmptySubsequences: false).map { token in
            let core = token.trimmingCharacters(in: .punctuationCharacters.subtracting(CharacterSet(charactersIn: "&")))
            if acronyms.contains(core) { return String(token) }
            var previous: Character = " "
            var result = ""
            for character in token {
                let startsWord = !previous.isLetter && previous != "'" && previous != "\u{2019}"
                result += startsWord ? character.uppercased() : character.lowercased()
                previous = character
            }
            return result
        }.joined(separator: " ")
    }

    private static func collapsingRepeat(_ name: String) -> String {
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
