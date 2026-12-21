import Observation
import SwiftUI
import UIKit

struct MealPhotoMessage: Equatable {
    enum FallbackReason: Equatable {
        case notFood
        case unclear
        case packaged
        case other
    }

    let title: String
    let detail: String
    let fallbackReason: FallbackReason
    let product: PackagedMealPhotoProduct?

    init(title: String, detail: String, fallbackReason: FallbackReason = .other, product: PackagedMealPhotoProduct? = nil) {
        self.title = title
        self.detail = detail
        self.fallbackReason = fallbackReason
        self.product = product
    }

    static func scanFailed(_ error: MealPhotoError) -> Self {
        Self(title: "Scan didn't work", detail: error.errorDescription ?? "")
    }

    static func unreadablePhoto() -> Self {
        Self(title: "Couldn't read this photo", detail: "Try another photo, or search for the foods instead.")
    }

    static func forStatus(_ status: MealPhotoEstimate.Status, product: PackagedMealPhotoProduct? = nil) -> Self? {
        switch status {
        case .ok:
            nil
        case .notFood:
            Self(
                title: "No food found",
                detail: "Try a photo with the meal in view, or search for the foods instead.",
                fallbackReason: .notFood
            )
        case .unclear:
            Self(
                title: "Couldn't tell what's here",
                detail: "Try a closer, brighter photo, or search for the foods instead.",
                fallbackReason: .unclear
            )
        case .packaged:
            Self(
                title: "This looks like packaged food",
                detail: "Scan its barcode or nutrition label with Camera for exact values.",
                fallbackReason: .packaged,
                product: product
            )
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
    var hiddenFatAnswer: MealPhotoHiddenFatAnswer?

    private var estimate: MealPhotoEstimate?
    private var didSendFeedback = false
    private let client: MealPhotoClient

    init(client: MealPhotoClient = MealPhotoClient()) {
        self.client = client
    }

    var canLog: Bool {
        phase == .review && !items.isEmpty && items.allSatisfy(\.isReadyToLog)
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
        hiddenFatAnswer = .yes
        items.append(.oil(matching: matcher.localMatch(for: "Olive oil")))
    }

    func replaceFood(of id: UUID, with food: FoodDraft) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].replaceFood(with: food)
    }

    func log(using repository: LogEntryRepository, at date: Date) throws {
        let final = items
        for item in final {
            guard let action = item.loggingAction else { continue }
            try repository.logFood(action: action, loggedAt: date, operation: "Log meal photo food")
            items.removeAll { $0.id == item.id }
        }
        sendFeedback(final: final)
    }

    /// Reports once if the user leaves the review screen without logging.
    func finish() {
        if phase == .review { sendFeedback(final: items) }
    }

    private func present(_ estimate: MealPhotoEstimate, matcher: MealPhotoMatcher) {
        self.estimate = estimate
        items = estimate.foods.map { suggestion in
            let resolved = matcher.resolve(suggestion)
            return .suggested(suggestion, food: resolved?.draft, servings: resolved?.servings)
        }
        phase = .review
    }

    private func sendFeedback(final: [MealPhotoItem]) {
        guard let estimate, !didSendFeedback else { return }
        didSendFeedback = true
        let feedback = MealPhotoFeedback.make(
            requestID: estimate.requestID,
            model: estimate.model,
            suggested: estimate.foods,
            final: final,
            hiddenFatAnswer: hiddenFatAnswer ?? .skipped
        )
        let client = client
        Task { await client.send(feedback) }
    }
}
