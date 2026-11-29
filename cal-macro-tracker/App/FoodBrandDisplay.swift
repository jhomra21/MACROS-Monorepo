import Foundation

enum FoodBrandDisplay {
    private static let canonicalBrands = [
        "mcdonald's": "McDonald's",
        "domino's": "Domino's",
        "dunkin'": "Dunkin'",
        "raising cane's": "Raising Cane's",
        "chick-fil-a": "Chick-fil-A",
        "burger king": "Burger King",
        "five guys": "Five Guys",
        "panda express": "Panda Express",
        "taco bell": "Taco Bell",
        "panera bread": "Panera Bread",
        "starbucks": "Starbucks",
        "chipotle": "Chipotle",
        "popeyes": "Popeyes"
    ]

    static func format(_ value: String?) -> String? {
        guard let value else { return nil }

        let cleanValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(
                of: #"(?:,\s*|\s+)(?:inc\.?|llc|corp\.?|corporation|co\.?|company|limited|ltd\.?)$"#,
                with: "",
                options: [.regularExpression, .caseInsensitive]
            )
        var seen = Set<String>()
        let brands = cleanValue.split(separator: ",").compactMap { part -> String? in
            let brand = part.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: #"^[a-z]{2,3}:\s*"#, with: "", options: .regularExpression)
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " ")
            guard !brand.isEmpty else { return nil }

            guard seen.insert(brand.lowercased()).inserted else { return nil }
            return displayCase(brand)
        }

        return brands.isEmpty ? nil : brands.joined(separator: ", ")
    }

    private static func displayCase(_ brand: String) -> String {
        let lowercaseBrand = brand.lowercased()
        if let canonicalBrand = canonicalBrands[lowercaseBrand] {
            return canonicalBrand
        }
        guard !brand.unicodeScalars.contains(where: { CharacterSet.uppercaseLetters.contains($0) }) else {
            return brand
        }

        return brand.split(separator: " ").map { word in
            word.split(separator: "-", omittingEmptySubsequences: false).enumerated().map { index, part in
                guard let first = part.first else { return String(part) }
                let tail = part.dropFirst().lowercased()
                return (index == 0 ? String(first).uppercased() : String(first)) + tail
            }.joined(separator: "-")
        }.joined(separator: " ")
    }
}
