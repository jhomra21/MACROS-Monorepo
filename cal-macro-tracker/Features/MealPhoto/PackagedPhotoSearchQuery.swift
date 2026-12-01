import Foundation
import Vision
import UIKit

nonisolated enum PackagedPhotoSearchQuery {
    private static let ignoredWords: Set<String> = [
        "nutrition", "facts", "ingredients", "ingredient", "calories", "calorie", "serving", "servings",
        "amount", "daily", "value", "percent", "protein", "carbohydrate", "carbs", "fat", "saturated",
        "trans", "sodium", "cholesterol", "fiber", "sugar", "sugars", "contains", "allergen", "warning",
        "alcohol", "volume", "distributed", "government", "surgeon", "general", "health", "www", "com"
    ]

    static func fromProduct(_ product: PackagedMealPhotoProduct) -> String? {
        query([product.brand, product.name, product.variant])
    }

    static func fromVisibleText(_ lines: [String]) -> String? {
        let prominent =
            lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(12)
        return query(
            prominent.map { line in
                line.split(whereSeparator: \.isWhitespace)
                    .filter { token in
                        let word = token.trimmingCharacters(in: .punctuationCharacters).lowercased()
                        return !ignoredWords.contains(word) && !word.allSatisfy(\.isNumber)
                    }
                    .joined(separator: " ")
            })
    }

    static func recognizedText(in image: UIImage) -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        do {
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            return (request.results ?? [])
                .sorted { $0.boundingBox.height > $1.boundingBox.height }
                .prefix(12)
                .compactMap { $0.topCandidates(1).first?.string }
        } catch {
            return []
        }
    }

    private static func query(_ components: [String?]) -> String? {
        var seen = Set<String>()
        let words = components.compactMap { $0 }
            .flatMap { $0.split(whereSeparator: \.isWhitespace).map(String.init) }
            .compactMap { word -> String? in
                let cleaned = word.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
                guard !cleaned.isEmpty, seen.insert(cleaned.lowercased()).inserted else { return nil }
                return cleaned
            }
        let result = words.joined(separator: " ")
        return result.count >= 3 ? result : nil
    }
}
