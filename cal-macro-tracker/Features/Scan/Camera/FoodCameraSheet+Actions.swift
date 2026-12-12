#if os(iOS)
import AVFoundation
import SwiftData
import SwiftUI
import UIKit
import VisionKit

private struct ScannerNotReady: Error {}

extension FoodCameraSheet {
    var foodRepository: FoodItemRepository {
        FoodItemRepository(modelContext: modelContext)
    }

    func selectPackagedSearchResult(_ selected: RemoteSearchResult) {
        guard case let .packagedSearch(title, results) = result else { return }
        let draft: FoodDraft
        if let cachedFood = try? selected.cachedFood(using: foodRepository) {
            var cachedDraft = FoodDraft(foodItem: cachedFood, saveAsCustomFood: true)
            cachedDraft.imageKey = cachedDraft.imageKey ?? selected.imageKey
            draft = cachedDraft
        } else {
            draft = selected.makeDraft()
        }
        morphPackaged(.keeping(selected.id)) {
            send(.remoteResultSelected)
            send(.contentChanged(.remoteFood(title, results, selected, draft, servings: 1, logged: false)))
        }
    }

    func showPackagedSearchResults() {
        guard case let .remoteFood(title, results, _, _, _, _) = result else { return }
        morphPackaged(.detail) {
            send(.remoteResultsShown)
            send(.contentChanged(.packagedSearch(title, results)))
        }
    }

    /// Fades what leaves, and once that finishes (event-driven, no timer) swaps the content in one spring. Taps during the fade are ignored.
    private func morphPackaged(_ exit: PackagedMorph.Exit, change: @escaping () -> Void) {
        guard packagedExit == nil else { return }
        guard !reduceMotion else {
            withAnimation(resultSelectionAnimation, change)
            return
        }
        withAnimation(PackagedMorph.exitFade, completionCriteria: .logicallyComplete) {
            packagedExit = exit
        } completion: {
            withAnimation(resultSelectionAnimation) {
                packagedExit = nil
                change()
            }
        }
    }

    /// The frame must be captured before `.barcodeRecognized` stops scanning; on failure the card shows the dim only.
    func foundBarcode(_ barcode: String) {
        guard barcodeCaptureTask == nil else { return }
        let request = flow.request
        barcodeCaptureTask = Task {
            var photo: UIImage?
            if let scanner = scannerController?.scanner, scanner.isScanning {
                photo = try? await scanner.capturePhoto()
            }
            guard Task.isCancelled == false else { return }
            barcodeCaptureTask = nil
            send(.barcodeRecognized(barcode, still: photo.map { FoodCameraFlow.Photo($0).still }), request: request)
        }
    }

    func resolveBarcode(_ barcode: String, request: FoodCameraFlow.RequestID) async {
        detectionFeedbackToken += 1
        do {
            let resolver = BarcodeLookupResolver(foodRepository: foodRepository, client: OpenFoodFactsClient())
            let draft: FoodDraft
            if let cachedDraft = try resolver.cachedDraft(for: barcode) {
                draft = cachedDraft
            } else {
                draft = try await resolver.resolveRemoteDraft(barcode: barcode)
            }
            try Task.checkCancellation()
            send(.lookupFinished, request: request)
            send(.contentChanged(.barcode(draft, servings: flow.servings, logged: false)), request: request)
        } catch {
            guard ScanCancellation.isCancellation(error) == false, Task.isCancelled == false else { return }
            let recovery = BarcodeScanErrorRecovery(
                error: error,
                destination: BarcodeManualFallbackFactory.destination(for: barcode)
            )
            send(.lookupFailed(recovery.message, destination: recovery.destination), request: request)
        }
    }

    func captureLabel() {
        send(.shutterTapped(hasLiveScanner: canLiveScan))
    }

    /// The shutter wakes a stopped live scanner (the flow asks for `.startScanning` first); only a device without one uses the system camera.
    private func capturedImage() async throws -> UIImage? {
        #if DEBUG
        if let path = UITestFixture.current?.cameraCapturePath, let image = UIImage(contentsOfFile: path) { return image }
        #endif
        guard canLiveScan else { return nil }
        guard let scannerController else { throw ScannerNotReady() }
        return try await scannerController.scanner.capturePhoto()
    }

    func capturePhoto(request: FoodCameraFlow.RequestID) async {
        do {
            guard let image = try await capturedImage() else {
                let canCaptureStill =
                    UIImagePickerController.isSourceTypeAvailable(.camera)
                    && AVCaptureDevice.authorizationStatus(for: .video) != .denied
                useStillCamera = canCaptureStill
                if canCaptureStill == false {
                    send(.captureFailed("Camera capture is unavailable. Choose a photo from your library."), request: request)
                }
                return
            }
            try Task.checkCancellation()
            send(.photoCaptured(FoodCameraFlow.Photo(image)), request: request)
        } catch {
            guard Task.isCancelled == false else { return }
            send(
                .captureFailed("Couldn’t capture that photo. Try again or choose a photo from your library."),
                request: request)
        }
    }

    func processImage(_ photo: FoodCameraFlow.Photo, request: FoodCameraFlow.RequestID) async {
        do {
            let barcode = try await barcodeScanner.scanBarcode(from: photo.full)
            try Task.checkCancellation()
            send(.barcodeFromImage(barcode), request: request)
        } catch {
            guard ScanCancellation.isCancellation(error) == false, Task.isCancelled == false else { return }
            send(.imageBarcodeMissing(photo), request: request)
        }
    }

    func readLabel(_ photo: FoodCameraFlow.Photo, request: FoodCameraFlow.RequestID) async {
        do {
            async let recognizedText = labelRecognizer.recognizeText(in: photo.full)
            async let jpegData = ImageJPEGEncoder.jpegData(from: photo.full, compressionQuality: 0.9)
            let parsed = NutritionLabelParser.parse(recognizedText: try await recognizedText)
            let encodedImage = await jpegData
            try Task.checkCancellation()
            guard parsed.missingRequiredNutrients.count < 4 else {
                send(.ocrFailed(photo), request: request)
                return
            }
            captureImageData = encodedImage
            labelInitialDraft = parsed.draft
            send(.ocrFinished, request: request)
            send(
                .contentChanged(
                    .label(
                        parsed.draft,
                        notes: parsed.notes,
                        missingNutrients: parsed.missingRequiredNutrients,
                        servings: 1,
                        logged: false
                    )), request: request)
        } catch {
            guard ScanCancellation.isCancellation(error) == false, Task.isCancelled == false else { return }
            send(.ocrFailed(photo), request: request)
        }
    }

    func logBarcode() {
        if let editor = detailsEditor {
            guard editor.canSave, let multiplier = editor.loggingAction?.quantityMultiplier else { return }
            send(.servingsChanged(multiplier))
            send(.logTapped)
            return
        }
        guard let loggable = loggableResult, !hasInvalidTypedServings else { return }
        let action = loggable.draft.loggingAction(
            initialDraft: loggable.initialDraft,
            quantityMode: .servings,
            quantityAmount: loggable.servings
        )
        guard action.canLog else {
            if case .label = result { return }
            send(.logRejected(action.validationError?.localizedDescription ?? "Review the food details before logging."))
            return
        }
        send(.logTapped)
    }

    func logBarcode(servings amount: Double) {
        guard let loggable = loggableResult, flow.isSaving else { return }
        let action =
            detailsEditor?.loggingAction
            ?? loggable.draft.loggingAction(
                initialDraft: loggable.initialDraft,
                quantityMode: .servings,
                quantityAmount: amount
            )
        do {
            try LogEntryRepository(
                modelContext: modelContext,
                onDailyTotalsChanged: sharingSyncService.syncAfterDailyTotalsChange
            ).logFood(action: action, loggedAt: loggingDay?.date(matchingTimeOf: .now) ?? .now, operation: "Log food")
            send(.logFinished)
            feedbackToken += 1
            detailsEditor = nil
            detailsExpanded = false
            let loggedServings = action.quantityMultiplier ?? amount
            switch result {
            case .barcode:
                send(.contentChanged(.barcode(action.draft, servings: loggedServings, logged: true)))
            case let .label(_, notes, missing, _, _):
                send(.contentChanged(.label(action.draft, notes: notes, missingNutrients: missing, servings: loggedServings, logged: true)))
            case let .remoteFood(title, results, selected, _, _, _):
                send(.contentChanged(.remoteFood(title, results, selected, action.draft, servings: loggedServings, logged: true)))
            default:
                break
            }
        } catch {
            send(.logFinished)
            logError = error.localizedDescription
        }
    }

    private var loggableResult: (draft: FoodDraft, initialDraft: FoodDraft, servings: Double)? {
        switch result {
        case let .barcode(draft, servings, _):
            (draft, draft, servings)
        case let .label(draft, _, _, servings, _):
            (draft, labelInitialDraft ?? draft, servings)
        case let .remoteFood(_, _, _, draft, servings, _):
            (draft, draft, servings)
        default:
            nil
        }
    }

    func openDetails() {
        if detailsEditor != nil {
            detailsExpanded = true
            return
        }
        var editor: FoodLogEditorState
        switch result {
        case let .barcode(draft, amount, _):
            editor = FoodLogEditorState(initialDraft: draft, initialQuantityAmount: amount)
        case let .label(draft, notes, missing, amount, _):
            editor = FoodLogEditorState(
                initialDraft: draft, originalDraft: labelInitialDraft,
                initialQuantityAmount: amount, reviewNotes: notes,
                requiredReviewNutrients: missing, previewImageData: captureImageData
            )
        case let .remoteFood(_, _, selected, draft, amount, _):
            editor = FoodLogEditorState(
                initialDraft: draft,
                initialQuantityAmount: amount,
                reviewNotes: selected.reviewNotes,
                requiredReviewNutrients: selected.requiredReviewNutrients
            )
        default:
            return
        }
        editor.numericText.retainsPresentedNutrientText = true
        detailsEditor = editor
        detailsExpanded = true
        send(.detailsOpened)
    }

    func showManualRecovery() {
        guard let recoveryDestination = flow.recoveryDestination else {
            route = .manual
            return
        }
        send(.recoveryDraftOpened)
        send(.contentChanged(.barcode(recoveryDestination.draft, servings: flow.servings, logged: false)))
        detailsEditor = FoodLogEditorState(
            initialDraft: recoveryDestination.draft, reviewNotes: recoveryDestination.reviewNotes
        )
        detailsEditor?.numericText.retainsPresentedNutrientText = true
        detailsExpanded = true
    }

    func resumeScanning() {
        detailsEditor = nil
        detailsExpanded = false
        labelInitialDraft = nil
        captureImageData = nil
        send(.scanAgain(hasLiveScanner: canLiveScan))
    }

    func showError(_ message: String) {
        guard Task.isCancelled == false else { return }
        send(.scannerFailed(message))
        send(.cameraAccessChecked(denied: AVCaptureDevice.authorizationStatus(for: .video) == .denied))
    }

    func showImportError(_ message: String, request: FoodCameraFlow.RequestID) {
        guard Task.isCancelled == false else { return }
        send(.importFailed(message), request: request)
    }

    func startProcessing(_ operation: @escaping @MainActor (FoodCameraFlow.RequestID) async -> Void) {
        let request = flow.request
        processingTask?.cancel()
        processingTask = Task { await operation(request) }
    }

    func startScanner() {
        guard let scannerController else { return }
        do {
            try scannerController.startScanning()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { send(.scannerStarted) }
        } catch {
            showError(error.localizedDescription)
        }
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
#endif
