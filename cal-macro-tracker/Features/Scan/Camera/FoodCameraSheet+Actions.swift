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

    func foundBarcode(_ barcode: String, fromImage: Bool = false) {
        guard fromImage == false else {
            send(.barcodeFromImage(barcode))
            return
        }
        guard barcodeCaptureTask == nil else { return }
        // The frame must be captured before `.barcodeRecognized` stops scanning; on failure the card shows the dim only.
        frozenImage = nil
        barcodeCaptureTask = Task {
            var photo: UIImage?
            if let scanner = scannerController?.scanner, scanner.isScanning {
                photo = try? await scanner.capturePhoto()
            }
            guard Task.isCancelled == false else { return }
            barcodeCaptureTask = nil
            guard flow.phase == .scanning else { return }
            frozenImage = photo.map(Self.screenSizedStill)
            send(.barcodeRecognized(barcode))
        }
    }

    /// Keeps one screen-sized copy instead of the full-resolution capture.
    static func screenSizedStill(_ image: UIImage) -> UIImage {
        let longEdge: CGFloat = 1200
        let scale = min(1, longEdge / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func resolveBarcode(_ barcode: String) async {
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
            send(.lookupFinished)
            send(.contentChanged(.barcode(draft, servings: flow.servings, logged: false)))
        } catch {
            guard ScanCancellation.isCancellation(error) == false, Task.isCancelled == false else { return }
            let recovery = BarcodeScanErrorRecovery(
                error: error,
                destination: BarcodeManualFallbackFactory.destination(for: barcode)
            )
            send(.lookupFailed(barcode))
            send(.recoveryDestinationChanged(recovery.destination))
            send(.contentChanged(.error(recovery.message)))
        }
    }

    func captureLabel() {
        send(.shutterTapped)
    }

    /// The live scanner stops whenever a photo result or failure is on screen, so a shutter tap there must wake it again;
    /// only a device without a live scanner falls back to the system camera.
    private func capturedImage() async throws -> UIImage? {
        #if DEBUG
        if let path = UITestFixture.current?.cameraCapturePath, let image = UIImage(contentsOfFile: path) { return image }
        #endif
        guard canLiveScan else { return nil }
        guard let scannerController else { throw ScannerNotReady() }
        if scannerController.scanner.isScanning == false {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { frozenImage = nil }
            try scannerController.startScanning()
        }
        return try await scannerController.scanner.capturePhoto()
    }

    func capturePhoto() async {
        do {
            guard let image = try await capturedImage() else {
                let canCaptureStill =
                    UIImagePickerController.isSourceTypeAvailable(.camera)
                    && AVCaptureDevice.authorizationStatus(for: .video) != .denied
                useStillCamera = canCaptureStill
                if canCaptureStill == false {
                    send(.captureFailed)
                    send(.contentChanged(.error("Camera capture is unavailable. Choose a photo from your library.")))
                }
                return
            }
            try Task.checkCancellation()
            pendingImage = image
            frozenImage = Self.screenSizedStill(image)
            send(.photoCaptured)
        } catch {
            guard Task.isCancelled == false else { return }
            send(.captureFailed)
            send(.contentChanged(.error("Couldn’t capture that photo. Try again or choose a photo from your library.")))
        }
    }

    func processPendingImage() async {
        guard let image = pendingImage else { return }
        frozenImage = Self.screenSizedStill(image)
        do {
            let barcode = try await barcodeScanner.scanBarcode(from: image)
            try Task.checkCancellation()
            foundBarcode(barcode, fromImage: true)
        } catch {
            guard ScanCancellation.isCancellation(error) == false, Task.isCancelled == false else { return }
            send(.imageBarcodeMissing)
        }
    }

    func readPendingLabel() async {
        guard let image = pendingImage else { return }
        await readLabel(image)
        pendingImage = nil
    }

    func readLabel(_ image: UIImage) async {
        do {
            async let recognizedText = labelRecognizer.recognizeText(in: image)
            async let jpegData = ImageJPEGEncoder.jpegData(from: image, compressionQuality: 0.9)
            let parsed = NutritionLabelParser.parse(recognizedText: try await recognizedText)
            let encodedImage = await jpegData
            try Task.checkCancellation()
            guard parsed.missingRequiredNutrients.count < 4 else {
                send(.ocrUnusable)
                return
            }
            captureImageData = encodedImage
            labelInitialDraft = parsed.draft
            send(.ocrFinished)
            send(
                .contentChanged(
                    .label(
                        parsed.draft,
                        notes: parsed.notes,
                        missingNutrients: parsed.missingRequiredNutrients,
                        servings: 1,
                        logged: false
                    )))
        } catch {
            guard ScanCancellation.isCancellation(error) == false, Task.isCancelled == false else { return }
            send(.ocrFailed)
        }
    }

    func logBarcode() {
        if let editor = detailsEditor {
            guard editor.canSave, let multiplier = editor.loggingAction?.quantityMultiplier else { return }
            send(.servingsChanged(multiplier))
            send(.logTapped)
            return
        }
        guard let loggable = loggableResult else { return }
        let action = loggable.draft.loggingAction(
            initialDraft: loggable.initialDraft,
            quantityMode: .servings,
            quantityAmount: loggable.servings
        )
        guard action.canLog else {
            if case .label = result { return }
            send(.contentChanged(.error(action.validationError?.localizedDescription ?? "Review the food details before logging.")))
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
        suspendScannerForDetails()
    }

    private func suspendScannerForDetails() {
        scannerController?.stopScanning()
        pendingScannerStart = false
        scannerSuspendedForDetails = true
        scannerController = nil
    }

    func showManualRecovery() {
        guard let recoveryDestination else {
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
        suspendScannerForDetails()
    }

    func resumeScanning() {
        mealSession?.finish()
        mealSession = nil
        detailsEditor = nil
        detailsExpanded = false
        scannerSuspendedForDetails = false
        labelInitialDraft = nil
        captureImageData = nil
        send(.scanAgain)
        guard flow.phase == .scanning else { return }
        // The simulator has no live preview. Hardware keeps the still until startScanner succeeds.
        if !canLiveScan { frozenImage = nil }
        send(.recoveryDestinationChanged(nil))
        send(.contentChanged(.hint("Scan a barcode or label, or snap your meal.")))
    }

    func showError(_ message: String) {
        guard Task.isCancelled == false else { return }
        send(flow.phase == .readingLabel ? .importFailed : .scannerFailed)
        permissionDenied = AVCaptureDevice.authorizationStatus(for: .video) == .denied
        send(.contentChanged(.error(message)))
    }

    func showImportError(_ message: String) {
        guard Task.isCancelled == false else { return }
        send(.importFailed)
        send(.contentChanged(.error(message)))
    }

    func startProcessing(_ operation: @escaping @MainActor () async -> Void) {
        processingTask?.cancel()
        processingTask = Task { await operation() }
    }

    func startScanner() {
        guard let scannerController else {
            pendingScannerStart = true
            return
        }
        pendingScannerStart = false
        do {
            try scannerController.startScanning()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { frozenImage = nil }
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
