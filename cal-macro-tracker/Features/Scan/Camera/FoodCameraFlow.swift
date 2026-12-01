import Foundation

struct FoodCameraFlow: Sendable {
    enum Phase: Equatable, Sendable {
        case scanning
        case lookingUp
        case capturing
        case readingLabel
        case library
        case showingBarcode
        case showingLabel
        case estimatingMeal
        case showingMealPhoto
        case recovering
        case dismissed
    }

    enum Event {
        case barcodeRecognized(String)
        case barcodeFromImage(String)
        case shutterTapped
        case torchToggled
        case libraryOpened
        case libraryCancelled
        case imagePicked
        case lookupFinished
        case lookupFailed(String)
        case recoveryDraftOpened
        case scannerFailed
        case importFailed
        case captureFailed
        case ocrFinished
        case ocrFailed
        case ocrUnusable
        case mealEstimateUnavailable(String)
        case mealEstimateFinished
        case remoteResultSelected
        case remoteResultsShown
        case photoCaptured
        case imageBarcodeMissing
        case logTapped
        case logFinished
        case scanAgain
        case servingsChanged(Double)
        case sceneInactive
        case sceneActive
        case navigationAway
        case dismissed
        case contentChanged(FoodCameraResultPanel.Content)
        case recoveryDestinationChanged(BarcodeScanLogFoodDestination?)
    }

    enum Effect: Equatable {
        case startScanning
        case stopScanning
        case torchOff
        case torchOn
        case cancelWork
        case lookup(barcode: String)
        case scanImage
        case capturePhoto
        case readLabel
        case estimateMeal
        case log(servings: Double)
        case content(FoodCameraResultPanel.Content)
        case recoveryDestination(BarcodeScanLogFoodDestination?)
    }

    private(set) var phase: Phase = .scanning
    private(set) var isInactive = false
    private(set) var isSaving = false
    private(set) var servings = 1.0
    private var torchIsOn = false
    private var libraryPausedScanning = false
    private var phaseBeforeLibrary: Phase = .scanning
    private var didNavigateAway = false

    mutating func reduce(_ event: Event) -> [Effect] {
        guard phase != .dismissed else { return [] }
        let effects = transition(event)
        if effects.contains(.torchOff) { torchIsOn = false }
        return effects
    }

    private mutating func transition(_ event: Event) -> [Effect] {
        switch event {
        case .recoveryDraftOpened where phase == .recovering:
            phase = .showingBarcode
            return []
        case .recoveryDraftOpened:
            return []
        case .torchToggled where phase == .scanning && isInactive == false:
            torchIsOn.toggle()
            return [torchIsOn ? .torchOn : .torchOff]
        case .torchToggled:
            return []
        case .contentChanged(let content) where phase != .dismissed:
            return [.content(content)]
        case .recoveryDestinationChanged(let destination) where phase != .dismissed:
            return [.recoveryDestination(destination)]
        case .contentChanged, .recoveryDestinationChanged:
            return []
        case let .barcodeRecognized(barcode) where phase == .scanning && isInactive == false:
            phase = .lookingUp
            return [.stopScanning, .torchOff, .lookup(barcode: barcode)]
        case let .barcodeFromImage(barcode) where phase == .readingLabel:
            phase = .lookingUp
            return [.stopScanning, .torchOff, .lookup(barcode: barcode)]
        case .barcodeFromImage:
            return []
        case .barcodeRecognized:
            return []
        case .shutterTapped where isIdleCapturePhase && isInactive == false:
            phase = .capturing
            return [.capturePhoto]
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
        case .imagePicked where phase == .library || phase == .capturing || phase == .scanning:
            phase = .readingLabel
            servings = 1
            return [.scanImage]
        case .imagePicked:
            return []
        case .lookupFinished where phase == .lookingUp:
            phase = .showingBarcode
            return []
        case .lookupFinished:
            return []
        case .lookupFailed where phase == .lookingUp:
            phase = .recovering
            return []
        case .lookupFailed:
            return []
        case .captureFailed where phase == .capturing:
            phase = .recovering
            return []
        case .captureFailed:
            return []
        case .photoCaptured where phase == .capturing:
            phase = .readingLabel
            return [.stopScanning, .torchOff, .readLabel]
        case .photoCaptured:
            return []
        case .imageBarcodeMissing where phase == .readingLabel:
            return [.readLabel]
        case .imageBarcodeMissing:
            return []
        case .ocrFinished where phase == .readingLabel || phase == .capturing:
            phase = .showingLabel
            return []
        case .ocrFinished:
            return []
        case .ocrFailed where phase == .readingLabel || phase == .capturing:
            return requestMealEstimate()
        case .ocrFailed:
            return []
        case .ocrUnusable where phase == .readingLabel:
            return requestMealEstimate()
        case .ocrUnusable:
            return []
        case .mealEstimateUnavailable(let message) where phase == .estimatingMeal && !didNavigateAway:
            phase = .recovering
            return [.recoveryDestination(nil), .content(.error(message))]
        case .mealEstimateUnavailable:
            return []
        case .mealEstimateFinished where phase == .estimatingMeal && !didNavigateAway:
            phase = .showingMealPhoto
            return []
        case .mealEstimateFinished:
            return []
        case .remoteResultsShown where phase == .estimatingMeal:
            phase = .showingMealPhoto
            return []
        case .remoteResultSelected where phase == .showingMealPhoto || phase == .estimatingMeal || phase == .scanning:
            phase = .showingBarcode
            return []
        case .remoteResultsShown where phase == .showingBarcode:
            phase = .showingMealPhoto
            return []
        case .remoteResultSelected, .remoteResultsShown:
            return []
        case .scannerFailed where phase != .dismissed:
            phase = .recovering
            return [.stopScanning, .torchOff]
        case .scannerFailed:
            return []
        case .importFailed where phase == .readingLabel || phase == .library:
            phase = .recovering
            return [.torchOff]
        case .importFailed:
            return []
        case .logTapped where (phase == .showingBarcode || phase == .showingLabel) && isSaving == false:
            isSaving = true
            return [.log(servings: servings)]
        case .logTapped:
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
        case .scanAgain where phase != .dismissed:
            phase = .scanning
            isSaving = false
            servings = 1
            return [.cancelWork, .torchOff, isInactive ? .stopScanning : .startScanning]
        case .scanAgain:
            return []
        case .sceneInactive:
            isInactive = true
            return [.stopScanning, .torchOff]
        case .sceneActive:
            isInactive = false
            if didNavigateAway && phase == .estimatingMeal {
                didNavigateAway = false
                phase = .recovering
                return [.content(.error("Meal scan stopped. Enter foods manually or try another photo."))]
            }
            didNavigateAway = false
            return phase == .scanning ? [.startScanning] : []
        case .navigationAway:
            isInactive = true
            didNavigateAway = true
            return [.stopScanning, .cancelWork, .torchOff]
        case .dismissed:
            phase = .dismissed
            isSaving = false
            return [.stopScanning, .cancelWork, .torchOff]
        }
    }

    private var isIdleCapturePhase: Bool {
        phase == .scanning || phase == .recovering || phase == .showingBarcode || phase == .showingLabel
    }

    private mutating func requestMealEstimate() -> [Effect] {
        phase = .estimatingMeal
        return [.recoveryDestination(nil), .estimateMeal]
    }

}
