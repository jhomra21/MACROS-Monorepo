#if os(iOS)
import Foundation
import UIKit

/// The single owner of what the camera sheet is doing. The view sends events and runs the returned effects;
/// the mode, the scanner, the frozen still, the panel and the in-flight request all live here, so the
/// combinations that must never be shown cannot be built. See docs/architecture/camera-state-machine.md.
struct FoodCameraFlow {
    /// Identifies one unit of async work. Results are stamped with it and dropped when it is no longer current.
    typealias RequestID = Int

    static let hintMessage = "Scan a barcode or label, or snap your meal."
    static let cameraAccessDeniedMessage =
        "Camera access is off. Allow camera access in Settings, or choose a photo from your library."
    static let interruptedMessage = "That scan stopped. Try again or choose a photo from your library."

    /// A photo entering the pipeline, with the screen-sized copy that freezes the viewport.
    struct Photo: Equatable {
        let full: UIImage
        let still: UIImage

        init(_ image: UIImage) {
            let longEdge: CGFloat = 1200
            let scale = min(1, longEdge / max(image.size.width, image.size.height))
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let format = UIGraphicsImageRendererFormat.default()
            format.scale = 1
            full = image
            still = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
        }
    }

    enum Phase: Equatable, Sendable {
        case scanning
        case lookingUp
        case capturing
        case readingLabel
        case library
        case showingBarcode
        case showingLabel
        /// A meal photo is held on the device until the person allows sending it, or declines.
        case askingMealPhotoConsent
        case estimatingMeal
        case showingMealPhoto
        case recovering
        case dismissed
    }

    /// What the live scanner is doing as far as the flow has been told.
    enum ScannerState: Equatable, Sendable {
        case stopped
        /// Should run; the view starts it as soon as the preview has a controller.
        case wanted
        case running
        /// The preview is removed while details are edited. Only Scan again brings it back.
        case released
    }

    enum Event {
        case barcodeRecognized(String, still: UIImage?)
        case barcodeFromImage(String)
        /// `hasLiveScanner` is false on a device without one; the capture then falls back to the system camera.
        case shutterTapped(hasLiveScanner: Bool)
        case torchToggled
        case libraryOpened
        case libraryCancelled
        case imagePicked(Photo)
        case lookupFinished
        case lookupFailed(String, destination: BarcodeScanLogFoodDestination?)
        case recoveryDraftOpened
        case detailsOpened
        case scannerStarted
        case scannerFailed(String)
        case importStarted
        case importFailed(String)
        case captureFailed(String)
        case ocrFinished
        /// The label read failed or found too little to review; the photo goes to the meal estimate instead.
        case ocrFailed(Photo)
        case mealEstimateUnavailable(String, offersPaywall: Bool = false)
        case mealEstimateFinished
        case mealPhotoConsentNeeded(Photo)
        case mealPhotoConsentGiven
        case remoteResultSelected
        case remoteResultsShown
        case photoCaptured(Photo)
        case imageBarcodeMissing(Photo)
        case logTapped
        /// The food in the card cannot be logged as it is; the card gives way to the error.
        case logRejected(String)
        case logFinished
        case scanAgain(hasLiveScanner: Bool)
        case servingsChanged(Double)
        case cameraAccessChecked(denied: Bool)
        case sceneInactive
        case sceneActive
        case navigationAway
        case dismissed
        case contentChanged(FoodCameraResultPanel.Content)
    }

    enum Effect: Equatable {
        case startScanning
        case stopScanning
        case releaseScanner
        case torchOff
        case torchOn
        case cancelWork
        case discardMealSession
        case lookup(barcode: String)
        case scanImage(Photo)
        case capturePhoto
        case readLabel(Photo)
        case estimateMeal(Photo)
        case log(servings: Double)
    }

    private(set) var phase: Phase = .scanning
    private(set) var scanner: ScannerState = .stopped
    /// Bumps whenever work starts or is abandoned.
    private(set) var request: RequestID = 0
    private(set) var content: FoodCameraResultPanel.Content = .hint(Self.hintMessage)
    /// The photo or live frame frozen over the viewport.
    private(set) var still: UIImage?
    private(set) var recoveryDestination: BarcodeScanLogFoodDestination?
    private(set) var offersMealPhotoPaywall = false
    private(set) var cameraAccessDenied = false
    /// The photo waiting for the permission answer.
    private var consentPhoto: Photo?
    private(set) var isInactive = false
    private(set) var isSaving = false
    private(set) var servings = 1.0
    private(set) var torchIsOn = false
    private var libraryPausedScanning = false
    private var phaseBeforeLibrary: Phase = .scanning
    private var didNavigateAway = false
    /// The shutter request that waits for the live scanner to report started before it captures.
    private var pendingCaptureRequest: RequestID?

    var isInFlight: Bool {
        phase == .lookingUp || phase == .capturing || phase == .readingLabel || phase == .askingMealPhotoConsent
            || phase == .estimatingMeal
    }

    /// The request an open permission question belongs to. Its answer must be sent with this id.
    var mealPhotoConsentRequest: RequestID? { phase == .askingMealPhotoConsent ? request : nil }

    var isBusy: Bool { isInFlight || phase == .library || isSaving }

    /// Applies one event. `request` is the id an async result was started with; a stale one changes nothing.
    mutating func reduce(_ event: Event, request: RequestID? = nil) -> [Effect] {
        guard phase != .dismissed else { return [] }
        if let request, request != self.request { return [] }
        let effects = transition(event)
        for effect in effects {
            switch effect {
            case .startScanning: if scanner != .released { scanner = .wanted }
            case .stopScanning: if scanner != .released { scanner = .stopped }
            case .releaseScanner: scanner = .released
            case .torchOff: torchIsOn = false
            default: break
            }
        }
        return effects
    }

    private mutating func transition(_ event: Event) -> [Effect] {
        switch event {
        case .recoveryDraftOpened where phase == .recovering:
            phase = .showingBarcode
            return [.releaseScanner]
        case .recoveryDraftOpened:
            return []
        case .detailsOpened where phase == .showingBarcode || phase == .showingLabel:
            return [.releaseScanner]
        case .detailsOpened:
            return []
        case .torchToggled where phase == .scanning && isInactive == false:
            torchIsOn.toggle()
            return [torchIsOn ? .torchOn : .torchOff]
        case .torchToggled:
            return []
        case .contentChanged(let newContent) where accepts(newContent):
            setContent(newContent)
            return []
        case .contentChanged:
            return []
        case .cameraAccessChecked(let denied):
            cameraAccessDenied = denied
            if denied, phase == .scanning {
                setContent(.error(Self.cameraAccessDeniedMessage))
            } else if denied == false, content == .error(Self.cameraAccessDeniedMessage) {
                setContent(.hint(Self.hintMessage))
            }
            return []
        case let .barcodeRecognized(barcode, still) where phase == .scanning && isInactive == false:
            phase = .lookingUp
            self.still = still
            startRequest("Looking up…")
            return [.stopScanning, .torchOff, .lookup(barcode: barcode)]
        case .barcodeRecognized:
            return []
        case let .barcodeFromImage(barcode) where phase == .readingLabel:
            phase = .lookingUp
            startRequest("Looking up…")
            return [.stopScanning, .torchOff, .lookup(barcode: barcode)]
        case .barcodeFromImage:
            return []
        case .shutterTapped(let hasLiveScanner) where (phase == .scanning || phase == .recovering) && isInactive == false:
            phase = .capturing
            recoveryDestination = nil
            startRequest("Reading label…")
            guard hasLiveScanner, scanner != .running else { return [.discardMealSession, .capturePhoto] }
            // A failed photo or a preview that is still mounting leaves no running scanner; capture waits for `scannerStarted`.
            pendingCaptureRequest = request
            return [.discardMealSession, .startScanning]
        case .shutterTapped:
            return []
        case .libraryOpened where phase == .scanning || phase == .showingBarcode || phase == .showingLabel || phase == .recovering:
            libraryPausedScanning = phase == .scanning && isInactive == false
            phaseBeforeLibrary = phase
            phase = .library
            return [.stopScanning, .torchOff]
        case .libraryOpened:
            return []
        case .libraryCancelled where phase == .library:
            phase = libraryPausedScanning && isInactive == false ? .scanning : phaseBeforeLibrary
            let shouldResume = libraryPausedScanning && phase == .scanning && isInactive == false
            libraryPausedScanning = false
            return shouldResume ? [.startScanning] : []
        case .libraryCancelled:
            return []
        case .imagePicked(let photo) where phase == .library || phase == .capturing:
            phase = .readingLabel
            servings = 1
            still = photo.still
            recoveryDestination = nil
            startRequest("Looking for a barcode…")
            return [.discardMealSession, .scanImage(photo)]
        case .imagePicked:
            return []
        case .lookupFinished where phase == .lookingUp:
            phase = .showingBarcode
            return []
        case .lookupFinished:
            return []
        case let .lookupFailed(message, destination) where phase == .lookingUp:
            phase = .recovering
            recoveryDestination = destination
            setContent(.error(message))
            return []
        case .lookupFailed:
            return []
        case .captureFailed(let message) where phase == .capturing:
            setContent(.error(message))
            // A scanner that is still running keeps scanning under the error, so barcodes and the torch stay usable.
            guard scanner != .running else {
                phase = .scanning
                // A barcode seen during the capture was dropped; the coordinator must report barcodes again.
                return [.startScanning]
            }
            phase = .recovering
            return [.stopScanning, .torchOff]
        case .captureFailed:
            return []
        case .photoCaptured(let photo) where phase == .capturing:
            phase = .readingLabel
            still = photo.still
            startRequest("Reading label…")
            return [.stopScanning, .torchOff, .readLabel(photo)]
        case .photoCaptured:
            return []
        case .imageBarcodeMissing(let photo) where phase == .readingLabel:
            startRequest("Reading label…")
            return [.readLabel(photo)]
        case .imageBarcodeMissing:
            return []
        case .ocrFinished where phase == .readingLabel:
            phase = .showingLabel
            return []
        case .ocrFinished:
            return []
        case .ocrFailed(let photo) where phase == .readingLabel:
            phase = .estimatingMeal
            recoveryDestination = nil
            startRequest("Estimating your meal…")
            return [.estimateMeal(photo)]
        case .ocrFailed:
            return []
        case let .mealEstimateUnavailable(message, offersPaywall) where phase == .estimatingMeal || phase == .askingMealPhotoConsent:
            phase = .recovering
            recoveryDestination = nil
            setContent(.error(message))
            offersMealPhotoPaywall = offersPaywall
            return []
        case .mealEstimateUnavailable:
            return []
        case .mealEstimateFinished where phase == .estimatingMeal:
            phase = .showingMealPhoto
            setContent(.meal)
            return []
        case .mealEstimateFinished:
            return []
        case .mealPhotoConsentNeeded(let photo) where phase == .estimatingMeal:
            phase = .askingMealPhotoConsent
            consentPhoto = photo
            return []
        case .mealPhotoConsentNeeded:
            return []
        case .mealPhotoConsentGiven where phase == .askingMealPhotoConsent:
            guard let photo = consentPhoto else { return [] }
            phase = .estimatingMeal
            startRequest("Estimating your meal…")
            return [.estimateMeal(photo)]
        case .mealPhotoConsentGiven:
            return []
        case .remoteResultsShown where phase == .estimatingMeal || phase == .showingBarcode:
            phase = .showingMealPhoto
            return []
        case .remoteResultSelected where phase == .showingMealPhoto:
            phase = .showingBarcode
            return [.discardMealSession]
        case .remoteResultSelected, .remoteResultsShown:
            return []
        case .scannerStarted where scanner == .wanted:
            scanner = .running
            still = nil
            guard pendingCaptureRequest == request, phase == .capturing else { return [] }
            pendingCaptureRequest = nil
            return [.capturePhoto]
        case .scannerStarted:
            return []
        case .scannerFailed(let message) where phase == .scanning || phase == .capturing:
            phase = .recovering
            request += 1
            setContent(.error(message))
            return [.cancelWork, .stopScanning, .torchOff]
        case .scannerFailed:
            return []
        case .importStarted where phase == .library:
            recoveryDestination = nil
            return []
        case .importStarted:
            return []
        case .importFailed(let message) where phase == .readingLabel || phase == .library:
            phase = .recovering
            recoveryDestination = nil
            setContent(.error(message))
            return [.torchOff]
        case .importFailed:
            return []
        case .logTapped where (phase == .showingBarcode || phase == .showingLabel) && isSaving == false:
            isSaving = true
            return [.log(servings: servings)]
        case .logTapped:
            return []
        case .logRejected(let message) where phase == .showingBarcode:
            phase = .recovering
            recoveryDestination = nil
            setContent(.error(message))
            return []
        case .logRejected:
            return []
        case .logFinished where isSaving:
            isSaving = false
            return []
        case .logFinished:
            return []
        case .servingsChanged(let amount)
        where (phase == .showingBarcode || phase == .showingLabel) && amount.isFinite && amount > 0:
            servings = amount
            return []
        case .servingsChanged:
            return []
        case .scanAgain(let hasLiveScanner):
            phase = .scanning
            isSaving = false
            servings = 1
            request += 1
            recoveryDestination = nil
            scanner = .stopped
            // A live scanner keeps the old still until it is running again; without one the still would never clear.
            if hasLiveScanner == false { still = nil }
            setContent(.hint(Self.hintMessage))
            return [.cancelWork, .torchOff, .discardMealSession, isInactive ? .stopScanning : .startScanning]
        case .sceneInactive:
            isInactive = true
            return [.stopScanning, .torchOff]
        case .sceneActive:
            isInactive = false
            if didNavigateAway && isInFlight {
                didNavigateAway = false
                let message =
                    phase == .estimatingMeal || phase == .askingMealPhotoConsent
                    ? "Meal scan stopped. Enter foods manually or try another photo." : Self.interruptedMessage
                setContent(.error(message))
                phase = .recovering
                return []
            }
            didNavigateAway = false
            return phase == .scanning || pendingCaptureRequest == request ? [.startScanning] : []
        case .navigationAway:
            isInactive = true
            didNavigateAway = true
            request += 1
            return [.stopScanning, .cancelWork, .torchOff]
        case .dismissed:
            phase = .dismissed
            consentPhoto = nil
            isSaving = false
            still = nil
            request += 1
            return [.stopScanning, .cancelWork, .torchOff, .discardMealSession]
        }
    }

    /// The panel can only show what the current phase can legitimately show; status messages are set by the flow itself.
    private func accepts(_ content: FoodCameraResultPanel.Content) -> Bool {
        let kind = content.kind
        switch phase {
        case .scanning:
            return kind == .hint || kind == .error
        case .showingBarcode:
            return [.barcode, .barcodeLogged, .remoteFood, .remoteFoodLogged].contains(kind)
        case .showingLabel:
            return [.label, .labelLogged, .error].contains(kind)
        case .showingMealPhoto:
            return kind == .packagedSearch
        case .lookingUp, .capturing, .readingLabel, .library, .askingMealPhotoConsent, .estimatingMeal, .recovering, .dismissed:
            return false
        }
    }

    private mutating func setContent(_ newContent: FoodCameraResultPanel.Content) {
        content = newContent
        offersMealPhotoPaywall = false
        consentPhoto = nil
    }

    private mutating func startRequest(_ message: String) {
        request += 1
        setContent(.message(message))
    }
}
#endif
