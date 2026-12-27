import Observation
import SwiftUI
import UIKit

struct MealPhotoMessage: Equatable {
    let text: String
    var isPackaged = false
    var product: PackagedMealPhotoProduct?

    static func scanFailed(_ error: MealPhotoError) -> Self { Self(text: error.message) }

    static func unreadablePhoto() -> Self {
        Self(text: "Couldn't read that photo. Enter foods manually or try another photo.")
    }

    static func forStatus(_ status: MealPhotoEstimate.Status, product: PackagedMealPhotoProduct? = nil) -> Self? {
        switch status {
        case .ok:
            nil
        case .notFood:
            Self(text: "No meal found. Enter food manually or try another photo.")
        case .unclear:
            Self(text: "Couldn't identify the meal. Enter foods manually or try another photo.")
        case .packaged:
            Self(text: "This looks packaged. Scan its barcode or nutrition label with the camera.", isPackaged: true, product: product)
        }
    }
}

/// Owns one meal photo scan: network, matching and review edits stay separate steps so any of them can fail on its own.
@MainActor
@Observable
final class MealPhotoSession {
    enum Phase: Equatable {
        case estimating
        case message(MealPhotoMessage)
        case review
    }

    private(set) var phase: Phase = .estimating
    var items: [MealPhotoItem] = []
    var userMealName: String?
    var saveToMeals = false
    private var serverMealName: String?
    private var hiddenFatWasOffered = false

    private var estimate: MealPhotoEstimate?
    private var didSendFeedback = false
    private let client: MealPhotoClient

    init(client: MealPhotoClient = MealPhotoClient()) {
        self.client = client
    }

    var canLog: Bool {
        phase == .review && items.contains(where: { !$0.isFatItem }) && items.allSatisfy(\.isReadyToLog)
    }

    var effectiveMealName: String {
        let edited = userMealName?.trimmingCharacters(in: .whitespacesAndNewlines)
        return Self.nameWithinLimit(edited.flatMap { $0.isEmpty ? nil : $0 } ?? baseMealName)
    }

    var mealNameText: String {
        get { userMealName ?? "" }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            userMealName = trimmed.isEmpty ? nil : String(newValue.prefix(MealPhotoResponseParser.maximumMealNameLength))
        }
    }

    var mealNamePrompt: String {
        Self.nameWithinLimit(baseMealName)
    }

    var hasFatItem: Bool {
        items.contains(where: \.isFatItem)
    }

    var canAddCookingOil: Bool {
        !hasFatItem && items.contains(where: { !$0.isFatItem })
    }

    var hiddenFatAnswer: MealPhotoHiddenFatAnswer {
        hiddenFatAnswer(for: items, logged: true)
    }

    private func hiddenFatAnswer(for items: [MealPhotoItem], logged: Bool) -> MealPhotoHiddenFatAnswer {
        if logged && items.contains(where: \.isFatItem) {
            return .yes
        }
        return hiddenFatWasOffered && !items.contains(where: \.isFatItem) ? .no : .skipped
    }

    func scan(_ image: UIImage, matcher: MealPhotoMatcher, onScanned: () -> Void) async {
        phase = .estimating
        let prepared = SendableScanImage(value: image)
        guard
            let jpeg = await Task.detached(
                priority: .userInitiated,
                operation: {
                    MealPhotoImagePreparer.jpegData(from: prepared.value)
                }
            ).value
        else {
            phase = .message(.unreadablePhoto())
            return
        }
        guard !Task.isCancelled else { return }
        do {
            let estimate = try await client.estimate(jpeg: jpeg)
            guard !Task.isCancelled else { return }
            let status = estimate.status == .ok && estimate.foods.isEmpty ? .unclear : estimate.status
            if let message = MealPhotoMessage.forStatus(status, product: estimate.product) {
                phase = .message(message)
                return
            }
            onScanned()
            present(estimate, matcher: matcher)
        } catch {
            guard !Task.isCancelled else { return }
            ReviewPromptSession.recordProblem("meal photo estimate failed")
            phase = .message(.scanFailed(error as? MealPhotoError ?? .unavailable))
        }
    }

    func addOilItem(matcher: MealPhotoMatcher) {
        guard canAddCookingOil else { return }
        items.append(.oil(matching: matcher.localMatch(for: "Olive oil")))
    }

    func replaceFood(of id: UUID, with food: FoodDraft) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].replaceFood(with: food)
    }

    func log(using repository: LogEntryRepository, at date: Date) throws {
        let final = items
        if final.count >= 2 {
            let actions = try final.map { item -> FoodDraftLoggingAction in
                guard let action = item.loggingAction else { throw FoodDraftValidationError.invalidQuantity }
                return action
            }
            try repository.logMealPhoto(
                actions: actions, name: effectiveMealName, saveToMeals: saveToMeals, loggedAt: date
            )
            items.removeAll()
        } else if let item = final.first, let action = item.loggingAction {
            try repository.logFood(action: action, loggedAt: date, operation: "Log meal photo food")
            items.removeAll { $0.id == item.id }
        }
        sendFeedback(final: final, logged: true)
    }

    /// Reports once if the user leaves the review screen without logging.
    func finish() {
        if phase == .review { sendFeedback(final: items, logged: false) }
    }

    private func present(_ estimate: MealPhotoEstimate, matcher: MealPhotoMatcher) {
        self.estimate = estimate
        serverMealName = estimate.mealName
        userMealName = nil
        let resolvedFoods = estimate.foods.map(matcher.resolve)
        items = zip(estimate.foods, resolvedFoods).map { suggestion, resolved in
            return .suggested(suggestion, food: resolved?.draft, servings: resolved?.servings)
        }
        let totals = Dictionary(
            grouping: zip(estimate.foods, resolvedFoods).compactMap { suggestion, resolved -> (MealPhotoHiddenFat.Kind, Double)? in
                guard let fat = suggestion.hiddenFat else { return nil }
                if let chain = suggestion.chain, resolved?.draft.externalProductID == chain.externalProductID {
                    return nil
                }
                return (fat.kind, fat.teaspoons)
            },
            by: { $0.0 }
        )
        for kind in MealPhotoHiddenFat.Kind.allCases {
            guard let entries = totals[kind], !entries.isEmpty else { continue }
            let teaspoons = min(6, entries.reduce(0) { $0 + $1.1 })
            let catalogFood = matcher.localMatch(sourceIdentifier: Self.catalogIdentifier(for: kind))
            guard let food = catalogFood ?? (kind == .oil ? MealPhotoItem.oilFallbackFood : nil) else { continue }
            items.append(.estimatedFat(matching: food, kind: kind, teaspoons: teaspoons))
            hiddenFatWasOffered = true
        }
        phase = .review
    }

    private var derivedMealName: String {
        let names = items.compactMap(\.mealNameComponent).prefix(3)
        return Array(names).formatted(.list(type: .and, width: .narrow))
    }

    private var baseMealName: String {
        serverMealName ?? derivedMealName
    }

    private static func nameWithinLimit(_ name: String) -> String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(MealPhotoResponseParser.maximumMealNameLength))
    }

    private static func catalogIdentifier(for kind: MealPhotoHiddenFat.Kind) -> String {
        switch kind {
        case .oil: "fndds:82104000"
        case .butter: "fndds:81101000"
        case .dressing: "fndds:83113500"
        }
    }

    private func sendFeedback(final: [MealPhotoItem], logged: Bool) {
        guard let estimate, !didSendFeedback else { return }
        didSendFeedback = true
        let feedback = MealPhotoFeedback.make(
            requestID: estimate.requestID,
            model: estimate.model,
            suggested: estimate.foods,
            final: final,
            hiddenFatAnswer: hiddenFatAnswer(for: final, logged: logged)
        )
        let client = client
        Task { await client.send(feedback) }
    }
}
