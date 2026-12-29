import UIKit
import XCTest
@testable import cal_macro_tracker

final class FoodCameraFlowTests: XCTestCase {
    private let photo = FoodCameraFlow.Photo(
        UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { _ in })

    // MARK: Recovery and lookup

    // Recovery failure modes were written before this event's implementation.
    func testRecoveryDraftOpeningAllowsOneLogThenScanAgain() {
        var flow = makeFlow(in: .recovering)
        XCTAssertEqual(flow.reduce(.logTapped), [])
        XCTAssertEqual(flow.reduce(.recoveryDraftOpened), [.releaseScanner])
        XCTAssertEqual(flow.phase, .showingBarcode)
        _ = flow.reduce(.servingsChanged(2))
        XCTAssertEqual(flow.reduce(.recoveryDraftOpened), [])
        XCTAssertEqual(flow.servings, 2)
        XCTAssertEqual(flow.reduce(.logTapped), [.log(servings: 2)])
        XCTAssertEqual(flow.reduce(.logTapped), [])
        _ = flow.reduce(.logFinished)
        XCTAssertEqual(flow.reduce(.scanAgain(hasLiveScanner: true)), scanAgainEffects(start: true))
        XCTAssertEqual(flow.servings, 1)
        XCTAssertFalse(flow.isSaving)
    }

    func testRecoveryDraftOpeningIsRejectedInEveryOtherPhase() {
        for phase in FoodCameraFlow.Phase.allTestPhases where phase != .recovering {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.recoveryDraftOpened), [], "\(phase)")
            XCTAssertEqual(flow.phase, phase)
        }
    }

    func testBarcodeRecognitionStartsLookupInExactOrder() {
        var flow = FoodCameraFlow()
        XCTAssertEqual(
            flow.reduce(.barcodeRecognized("first", still: nil)),
            [.stopScanning, .torchOff, .lookup(barcode: "first")]
        )
        XCTAssertEqual(flow.phase, .lookingUp)
        XCTAssertEqual(flow.content, .message("Looking up…"))
        XCTAssertEqual(flow.reduce(.barcodeRecognized("second", still: nil)), [])
        XCTAssertEqual(flow.phase, .lookingUp)
    }

    func testFailedLookupKeepsItsRecoveryDestinationUntilTheNextRequest() {
        var flow = makeFlow(in: .lookingUp)
        let destination = BarcodeManualFallbackFactory.destination(for: "123")
        XCTAssertEqual(flow.reduce(.lookupFailed("offline", destination: destination)), [])
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertEqual(flow.content, .error("offline"))
        XCTAssertEqual(flow.recoveryDestination, destination)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: false))
        XCTAssertNil(flow.recoveryDestination)
    }

    func testBarcodeFromImageAndOCRCanCompleteWhileInactive() {
        var flow = FoodCameraFlow()
        XCTAssertEqual(flow.reduce(.libraryOpened), [.stopScanning, .torchOff])
        XCTAssertEqual(flow.reduce(.imagePicked(photo)), [.discardMealSession, .scanImage(photo)])
        XCTAssertEqual(flow.phase, .readingLabel)
        XCTAssertEqual(flow.reduce(.sceneInactive), [.stopScanning, .torchOff])
        XCTAssertEqual(flow.reduce(.barcodeFromImage("123")), [.stopScanning, .torchOff, .lookup(barcode: "123")])
        XCTAssertEqual(flow.phase, .lookingUp)

        var ocrFlow = makeFlow(in: .readingLabel)
        _ = ocrFlow.reduce(.sceneInactive)
        XCTAssertEqual(ocrFlow.reduce(.ocrFinished), [])
        XCTAssertEqual(ocrFlow.phase, .showingLabel)
        XCTAssertEqual(ocrFlow.reduce(.sceneActive), [])
        XCTAssertEqual(ocrFlow.phase, .showingLabel)
    }

    // MARK: Meal estimate

    func testFailedOrUnusableOCRRequestsOneMealEstimate() {
        var flow = makeFlow(in: .readingLabel)
        XCTAssertEqual(flow.reduce(.ocrFailed(photo)), [.estimateMeal(photo)])
        XCTAssertEqual(flow.phase, .estimatingMeal)
        XCTAssertEqual(flow.content, .message("Estimating your meal…"))
        XCTAssertEqual(flow.reduce(.ocrFailed(photo)), [])
    }

    func testPartialLabelOCRKeepsEditableLabelReview() {
        var flow = makeFlow(in: .showingLabel)
        XCTAssertEqual(flow.reduce(.ocrFailed(photo)), [])
        XCTAssertEqual(flow.phase, .showingLabel)
    }

    func testMealEstimateSuccessAndFailureAreAcceptedOnlyWhileEstimating() {
        var success = makeFlow(in: .estimatingMeal)
        XCTAssertEqual(success.reduce(.mealEstimateFinished), [])
        XCTAssertEqual(success.phase, .showingMealPhoto)
        XCTAssertEqual(success.content, .meal)
        XCTAssertEqual(success.reduce(.mealEstimateUnavailable("offline")), [])
        XCTAssertEqual(success.phase, .showingMealPhoto)

        var failure = makeFlow(in: .estimatingMeal)
        XCTAssertEqual(failure.reduce(.mealEstimateUnavailable("offline")), [])
        XCTAssertEqual(failure.phase, .recovering)
        XCTAssertEqual(failure.content, .error("offline"))
        XCTAssertEqual(failure.reduce(.mealEstimateFinished), [])
        XCTAssertEqual(failure.phase, .recovering)
    }

    func testPaywallOfferLastsOnlyAsLongAsItsErrorCard() {
        var flow = makeFlow(in: .estimatingMeal)
        _ = flow.reduce(.mealEstimateUnavailable("Pro needed", offersPaywall: true))
        XCTAssertTrue(flow.offersMealPhotoPaywall)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: false))
        XCTAssertFalse(flow.offersMealPhotoPaywall)
        _ = flow.reduce(.captureFailed("capture"))
        XCTAssertEqual(flow.content, .error("capture"))
        XCTAssertFalse(flow.offersMealPhotoPaywall, "A later error must not offer the meal paywall")
    }

    func testMealEstimateBackgroundCompletionRetakeAndDuplicateImageEvents() {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.libraryOpened)
        XCTAssertEqual(flow.reduce(.imagePicked(photo)), [.discardMealSession, .scanImage(photo)])
        XCTAssertEqual(flow.reduce(.imagePicked(photo)), [])
        XCTAssertEqual(flow.reduce(.ocrFailed(photo)), [.estimateMeal(photo)])
        XCTAssertEqual(flow.reduce(.sceneInactive), [.stopScanning, .torchOff])
        XCTAssertEqual(flow.reduce(.mealEstimateFinished), [])
        XCTAssertEqual(flow.phase, .showingMealPhoto)
        XCTAssertEqual(flow.reduce(.sceneActive), [])
        XCTAssertEqual(flow.reduce(.scanAgain(hasLiveScanner: true)), scanAgainEffects(start: true))
        XCTAssertEqual(flow.phase, .scanning)
    }

    // MARK: Stale results

    func testResultsStartedBeforeScanAgainAreDroppedEvenInTheSamePhase() {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.barcodeRecognized("old", still: nil))
        let old = flow.request
        _ = flow.reduce(.scanAgain(hasLiveScanner: true))
        _ = flow.reduce(.barcodeRecognized("new", still: nil))
        XCTAssertNotEqual(flow.request, old)
        XCTAssertEqual(flow.reduce(.lookupFinished, request: old), [])
        XCTAssertEqual(flow.reduce(.lookupFailed("late", destination: nil), request: old), [])
        XCTAssertEqual(flow.phase, .lookingUp)
        XCTAssertEqual(flow.content, .message("Looking up…"))
        XCTAssertEqual(flow.reduce(.lookupFinished, request: flow.request), [])
        XCTAssertEqual(flow.phase, .showingBarcode)
    }

    func testStagedContentAfterScanAgainIsRejected() {
        var flow = makeFlow(in: .showingMealPhoto)
        let draft = BarcodeManualFallbackFactory.destination(for: "123").draft
        _ = flow.reduce(.scanAgain(hasLiveScanner: true))
        XCTAssertEqual(flow.reduce(.remoteResultSelected), [])
        XCTAssertEqual(flow.reduce(.contentChanged(.barcode(draft, servings: 1, logged: false))), [])
        XCTAssertEqual(flow.phase, .scanning)
        XCTAssertEqual(flow.content, .hint(FoodCameraFlow.hintMessage))
    }

    func testEachRequestStartingEventGetsANewId() {
        var flow = FoodCameraFlow()
        var seen = [flow.request]
        _ = flow.reduce(.shutterTapped(hasLiveScanner: false))
        seen.append(flow.request)
        _ = flow.reduce(.photoCaptured(photo))
        seen.append(flow.request)
        _ = flow.reduce(.imageBarcodeMissing(photo))
        seen.append(flow.request)
        _ = flow.reduce(.ocrFailed(photo))
        seen.append(flow.request)
        XCTAssertEqual(Set(seen).count, seen.count)
    }

    func testLateResultsAfterNavigationAwayAndDismissalAreDropped() {
        var cancelled = makeFlow(in: .estimatingMeal)
        let id = cancelled.request
        XCTAssertEqual(cancelled.reduce(.navigationAway), [.stopScanning, .cancelWork, .torchOff])
        XCTAssertEqual(cancelled.reduce(.mealEstimateFinished, request: id), [])
        XCTAssertEqual(cancelled.phase, .estimatingMeal)
        XCTAssertEqual(cancelled.reduce(.sceneActive), [])
        XCTAssertEqual(cancelled.phase, .recovering)
        XCTAssertEqual(cancelled.content, .error("Meal scan stopped. Enter foods manually or try another photo."))
        XCTAssertEqual(cancelled.reduce(.dismissed), [.stopScanning, .cancelWork, .torchOff, .discardMealSession])
        XCTAssertEqual(cancelled.reduce(.mealEstimateUnavailable("late"), request: id), [])
    }

    func testNavigatingAwayDuringAnyRequestRecoversWhenTheViewReturns() {
        for phase: FoodCameraFlow.Phase in [.lookingUp, .capturing, .readingLabel, .estimatingMeal] {
            var flow = makeFlow(in: phase)
            _ = flow.reduce(.navigationAway)
            _ = flow.reduce(.sceneActive)
            XCTAssertEqual(flow.phase, .recovering, "\(phase)")
            XCTAssertFalse(flow.isBusy, "\(phase)")
            if case .error = flow.content {} else { XCTFail("\(phase) needs an error card, not a stuck status") }
        }
        var result = makeFlow(in: .showingBarcode)
        _ = result.reduce(.navigationAway)
        _ = result.reduce(.sceneActive)
        XCTAssertEqual(result.phase, .showingBarcode, "A finished result survives a push and pop")
    }

    // MARK: Shutter, capture and scanner

    func testShutterCaptureOrderAndRecoveryShutter() {
        var flow = liveScanningFlow()
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: true)), [.discardMealSession, .capturePhoto])
        XCTAssertEqual(flow.phase, .capturing)
        XCTAssertEqual(flow.content, .message("Reading label…"))
        XCTAssertEqual(flow.reduce(.photoCaptured(photo)), [.stopScanning, .torchOff, .readLabel(photo)])
        XCTAssertEqual(flow.phase, .readingLabel)
        XCTAssertEqual(flow.still, photo.still)
    }

    func testShutterAfterAFailureCapturesOnlyOnceTheStoppedScannerStarted() {
        var flow = makeFlow(in: .recovering)
        XCTAssertEqual(flow.scanner, .stopped)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: true)), [.discardMealSession, .startScanning])
        XCTAssertEqual(flow.scanner, .wanted)
        XCTAssertEqual(flow.reduce(.scannerStarted), [.capturePhoto])
        XCTAssertEqual(flow.scanner, .running)
        XCTAssertNil(flow.still, "The live view replaces the failed photo")
        XCTAssertEqual(flow.reduce(.scannerStarted), [], "The capture is requested once")
    }

    // F29: the shutter after Details and Scan again can come before the new preview reports ready.
    func testShutterBeforeTheRemountedPreviewIsReadyWaitsForItAndThenCaptures() {
        var flow = makeFlow(in: .showingBarcode)
        _ = flow.reduce(.detailsOpened)
        _ = flow.reduce(.scanAgain(hasLiveScanner: true))
        XCTAssertEqual(flow.scanner, .wanted)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: true)), [.discardMealSession, .startScanning])
        XCTAssertEqual(flow.phase, .capturing)
        XCTAssertEqual(flow.scanner, .wanted, "No capture can fail with ScannerNotReady, so nothing stops the scanner")
        XCTAssertEqual(flow.reduce(.scannerStarted), [.capturePhoto])
        XCTAssertEqual(flow.scanner, .running)
    }

    func testFailedScannerStartEndsTheShutterRequestWithoutCapturing() {
        var flow = makeFlow(in: .recovering)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: true))
        XCTAssertEqual(flow.reduce(.scannerFailed("no camera")), [.cancelWork, .stopScanning, .torchOff])
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertEqual(flow.reduce(.scannerStarted), [], "A late start must not capture for the ended request")
    }

    func testAbandonedShutterRequestNeverCapturesWhenTheScannerLaterStarts() {
        var flow = makeFlow(in: .recovering)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: true))
        _ = flow.reduce(.scanAgain(hasLiveScanner: true))
        XCTAssertEqual(flow.reduce(.scannerStarted), [])
        XCTAssertEqual(flow.phase, .scanning)
    }

    func testSceneReturnRestartsAScannerThatAShutterWasWaitingFor() {
        var flow = makeFlow(in: .recovering)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: true))
        _ = flow.reduce(.sceneInactive)
        XCTAssertEqual(flow.reduce(.sceneActive), [.startScanning])
        XCTAssertEqual(flow.reduce(.scannerStarted), [.capturePhoto])
    }

    func testShutterWithoutALiveScannerCapturesThroughTheSystemCameraFallback() {
        var flow = makeFlow(in: .recovering)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: false)), [.discardMealSession, .capturePhoto])
        XCTAssertEqual(flow.scanner, .stopped)
    }

    func testShutterIsOnlyAcceptedWhereItIsOffered() {
        for phase in FoodCameraFlow.Phase.allTestPhases where phase != .scanning && phase != .recovering {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: false)), [], "\(phase)")
            XCTAssertEqual(flow.phase, phase)
        }
    }

    func testShutterIsRejectedWhileInactive() {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.sceneInactive)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: false)), [])
    }

    func testSecondShutterIsIgnoredDuringCapture() {
        var flow = makeFlow(in: .capturing)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: false)), [])
        XCTAssertEqual(flow.phase, .capturing)
    }

    func testFailedCaptureKeepsARunningScannerLiveUnderTheError() {
        var flow = liveScanningFlow()
        _ = flow.reduce(.torchToggled)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: true))
        // F27: a barcode seen during the capture was dropped, so the coordinator has to be re-armed.
        XCTAssertEqual(flow.reduce(.captureFailed("no photo")), [.startScanning])
        XCTAssertEqual(flow.phase, .scanning, "Barcodes and the torch stay usable while the scanner runs")
        XCTAssertEqual(flow.reduce(.scannerStarted), [])
        XCTAssertEqual(flow.scanner, .running)
        XCTAssertTrue(flow.torchIsOn)
        XCTAssertEqual(flow.content, .error("no photo"))
        XCTAssertEqual(flow.reduce(.captureFailed("again")), [])
        XCTAssertEqual(flow.reduce(.barcodeRecognized("1", still: nil)), [.stopScanning, .torchOff, .lookup(barcode: "1")])
    }

    func testFailedCaptureWithoutALiveScannerRecoversWithTheScannerStopped() {
        var flow = makeFlow(in: .recovering)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: false))
        XCTAssertEqual(flow.reduce(.captureFailed("no photo")), [.stopScanning, .torchOff])
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertEqual(flow.scanner, .stopped)
    }

    func testScannerFailureCancelsTheCaptureThatNeededIt() {
        var flow = makeFlow(in: .recovering)
        _ = flow.reduce(.shutterTapped(hasLiveScanner: true))
        let id = flow.request
        XCTAssertEqual(flow.reduce(.scannerFailed("no camera")), [.cancelWork, .stopScanning, .torchOff])
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertEqual(flow.reduce(.captureFailed("late"), request: id), [])
        XCTAssertEqual(flow.content, .error("no camera"))
    }

    func testLiveBarcodeIsIgnoredDuringOCRAndCapture() {
        for phase: FoodCameraFlow.Phase in [.readingLabel, .capturing] {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.barcodeRecognized("late", still: nil)), [])
            XCTAssertEqual(flow.phase, phase)
        }
    }

    func testScannerStartIsOnlyAcceptedWhenItWasWanted() {
        var flow = FoodCameraFlow()
        XCTAssertEqual(flow.reduce(.scannerStarted), [])
        XCTAssertEqual(flow.scanner, .stopped)
        _ = flow.reduce(.sceneActive)
        _ = flow.reduce(.sceneInactive)
        XCTAssertEqual(flow.reduce(.scannerStarted), [])
        XCTAssertEqual(flow.scanner, .stopped)
    }

    func testOpeningDetailsReleasesTheScannerUntilScanAgain() {
        var flow = makeFlow(in: .showingBarcode)
        XCTAssertEqual(flow.reduce(.detailsOpened), [.releaseScanner])
        XCTAssertEqual(flow.scanner, .released)
        XCTAssertEqual(flow.reduce(.scannerStarted), [])
        XCTAssertEqual(flow.scanner, .released)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: false)), [])
        XCTAssertEqual(flow.reduce(.scanAgain(hasLiveScanner: true)), scanAgainEffects(start: true))
        XCTAssertEqual(flow.scanner, .wanted, "Scan again must remount the preview and start it")
    }

    func testDetailsOnlyOpenOnFoodResults() {
        for phase in FoodCameraFlow.Phase.allTestPhases where phase != .showingBarcode && phase != .showingLabel {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.detailsOpened), [], "\(phase)")
            XCTAssertNotEqual(flow.scanner, .released, "\(phase)")
        }
    }

    // MARK: Library

    func testLibraryReplacementResetsServingsButCancellationPreservesThem() {
        var replacement = makeFlow(in: .showingBarcode)
        _ = replacement.reduce(.servingsChanged(2))
        XCTAssertEqual(replacement.reduce(.libraryOpened), [.stopScanning, .torchOff])
        XCTAssertEqual(replacement.servings, 2)
        XCTAssertEqual(replacement.reduce(.imagePicked(photo)), [.discardMealSession, .scanImage(photo)])
        XCTAssertEqual(replacement.phase, .readingLabel)
        XCTAssertEqual(replacement.servings, 1)
        XCTAssertEqual(replacement.still, photo.still)

        var cancelled = makeFlow(in: .showingBarcode)
        _ = cancelled.reduce(.servingsChanged(2))
        _ = cancelled.reduce(.libraryOpened)
        XCTAssertEqual(cancelled.reduce(.libraryCancelled), [])
        XCTAssertEqual(cancelled.phase, .showingBarcode)
        XCTAssertEqual(cancelled.servings, 2)
    }

    func testLibraryCancellationWhileInactiveDoesNotRestartScanner() {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.sceneInactive)
        XCTAssertEqual(flow.reduce(.libraryOpened), [.stopScanning, .torchOff])
        XCTAssertEqual(flow.reduce(.libraryCancelled), [])
        XCTAssertEqual(flow.phase, .scanning)
        XCTAssertEqual(flow.reduce(.sceneActive), [.startScanning])
    }

    func testActiveLibraryCancellationRestartsScanning() {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.libraryOpened)
        XCTAssertEqual(flow.phase, .library)
        XCTAssertEqual(flow.reduce(.libraryCancelled), [.startScanning])
        XCTAssertEqual(flow.phase, .scanning)
        XCTAssertEqual(flow.scanner, .wanted)
    }

    func testImageImportFailureEntersRecoveryWithItsMessage() {
        var flow = makeFlow(in: .library)
        XCTAssertEqual(flow.reduce(.importFailed("bad photo")), [.torchOff])
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertEqual(flow.content, .error("bad photo"))
        XCTAssertEqual(flow.reduce(.importFailed("again")), [])
    }

    // MARK: Lifecycle

    func testFreezeFrameBarcodeStartedBeforeScanAgainIsDropped() {
        var flow = liveScanningFlow()
        let staleRequest = flow.request
        _ = flow.reduce(.scanAgain(hasLiveScanner: true))
        XCTAssertEqual(flow.reduce(.barcodeRecognized("old", still: nil), request: staleRequest), [])
        XCTAssertEqual(flow.phase, .scanning)
    }

    // F28: a photo that cannot be imported must not leave the earlier barcode's manual draft behind.
    func testImportFailureDropsTheRecoveryDestinationOfAnEarlierLookup() {
        let destination = BarcodeManualFallbackFactory.destination(for: "123")
        var flow = makeFlow(in: .lookingUp)
        _ = flow.reduce(.lookupFailed("offline", destination: destination))
        _ = flow.reduce(.libraryOpened)
        XCTAssertEqual(flow.recoveryDestination, destination, "Cancelling the picker keeps it")
        XCTAssertEqual(flow.reduce(.importStarted), [])
        XCTAssertNil(flow.recoveryDestination)
        _ = flow.reduce(.importFailed("bad photo"))
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertNil(flow.recoveryDestination)

        var cancelled = makeFlow(in: .lookingUp)
        _ = cancelled.reduce(.lookupFailed("offline", destination: destination))
        _ = cancelled.reduce(.libraryOpened)
        _ = cancelled.reduce(.libraryCancelled)
        XCTAssertEqual(cancelled.recoveryDestination, destination)
    }

    func testImportFailureDropsTheDestinationEvenWithoutAnImportStartEvent() {
        var flow = makeFlow(in: .lookingUp)
        _ = flow.reduce(.lookupFailed("offline", destination: BarcodeManualFallbackFactory.destination(for: "123")))
        _ = flow.reduce(.libraryOpened)
        _ = flow.reduce(.importFailed("bad photo"))
        XCTAssertNil(flow.recoveryDestination)
    }

    // F30: after a rejected Log the card shows the error, so every visible control must work.
    func testRejectedLogMovesToRecoveryWhereTheShutterWorks() {
        var flow = makeFlow(in: .showingBarcode)
        XCTAssertEqual(flow.reduce(.logRejected("Name is required.")), [])
        XCTAssertEqual(flow.phase, .recovering)
        XCTAssertEqual(flow.content, .error("Name is required."))
        XCTAssertNil(flow.recoveryDestination)
        XCTAssertEqual(flow.reduce(.shutterTapped(hasLiveScanner: true)), [.discardMealSession, .startScanning])
        XCTAssertEqual(flow.phase, .capturing)
    }

    func testRejectedLogIsAcceptedOnlyOnABarcodeResultAndErrorsCannotReplaceIt() {
        for phase in FoodCameraFlow.Phase.allTestPhases where phase != .showingBarcode {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.logRejected("x")), [], "\(phase)")
            XCTAssertEqual(flow.phase, phase)
        }
        var flow = makeFlow(in: .showingBarcode)
        _ = flow.reduce(.contentChanged(.error("x")))
        XCTAssertEqual(flow.phase, .showingBarcode)
        XCTAssertNotEqual(flow.content, .error("x"))
    }

    func testSceneInactiveStopsCaptureAndTorchFromEveryPhase() {
        for phase in FoodCameraFlow.Phase.allTestPhases {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.sceneInactive), phase == .dismissed ? [] : [.stopScanning, .torchOff], "\(phase)")
            XCTAssertEqual(flow.phase, phase, "\(phase)")
        }
    }

    func testDismissalFromEveryPhaseStopsCancelsAndDiscardsEverything() {
        for phase in FoodCameraFlow.Phase.allTestPhases {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(
                flow.reduce(.dismissed),
                phase == .dismissed ? [] : [.stopScanning, .cancelWork, .torchOff, .discardMealSession], "\(phase)")
            XCTAssertEqual(flow.phase, .dismissed, "\(phase)")
            XCTAssertNil(flow.still)
        }
    }

    func testNavigationAwayAndBackPreservesResultPhase() {
        var flow = makeFlow(in: .showingBarcode)
        XCTAssertEqual(flow.reduce(.navigationAway), [.stopScanning, .cancelWork, .torchOff])
        XCTAssertEqual(flow.reduce(.sceneActive), [])
        XCTAssertEqual(flow.phase, .showingBarcode)
    }

    func testInactiveLookupCompletionKeepsResultWithoutRestarting() {
        var flow = makeFlow(in: .lookingUp)
        XCTAssertEqual(flow.reduce(.sceneInactive), [.stopScanning, .torchOff])
        XCTAssertEqual(flow.reduce(.lookupFinished), [])
        XCTAssertEqual(flow.phase, .showingBarcode)
        XCTAssertEqual(flow.reduce(.sceneActive), [])
    }

    func testScanAgainStartsOnlyWhenActive() {
        var active = makeFlow(in: .showingBarcode)
        XCTAssertEqual(active.reduce(.scanAgain(hasLiveScanner: true)), scanAgainEffects(start: true))
        var inactive = makeFlow(in: .showingBarcode)
        _ = inactive.reduce(.sceneInactive)
        XCTAssertEqual(inactive.reduce(.scanAgain(hasLiveScanner: true)), scanAgainEffects(start: false))
        XCTAssertEqual(inactive.phase, .scanning)
        XCTAssertEqual(inactive.scanner, .stopped)
    }

    func testScanAgainResetsEverythingTheLastResultOwned() {
        var flow = makeFlow(in: .recovering)
        _ = flow.reduce(.recoveryDraftOpened)
        _ = flow.reduce(.servingsChanged(3))
        _ = flow.reduce(.scanAgain(hasLiveScanner: true))
        XCTAssertEqual(flow.content, .hint(FoodCameraFlow.hintMessage))
        XCTAssertEqual(flow.servings, 1)
        XCTAssertNil(flow.recoveryDestination)
        XCTAssertFalse(flow.offersMealPhotoPaywall)
    }

    func testScanAgainKeepsTheStillOnlyWhileALiveScannerWillReplaceIt() {
        var live = makeFlow(in: .readingLabel)
        _ = live.reduce(.imagePicked(photo))
        _ = live.reduce(.scanAgain(hasLiveScanner: true))
        XCTAssertNotNil(live.still)
        _ = live.reduce(.scannerStarted)
        XCTAssertNil(live.still)

        var simulator = makeFlow(in: .readingLabel)
        _ = simulator.reduce(.scanAgain(hasLiveScanner: false))
        XCTAssertNil(simulator.still)
    }

    func testCameraAccessCardComesAndGoesWithThePermission() {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.cameraAccessChecked(denied: true))
        XCTAssertTrue(flow.cameraAccessDenied)
        XCTAssertEqual(flow.content, .error(FoodCameraFlow.cameraAccessDeniedMessage))
        _ = flow.reduce(.cameraAccessChecked(denied: false))
        XCTAssertFalse(flow.cameraAccessDenied)
        XCTAssertEqual(flow.content, .hint(FoodCameraFlow.hintMessage))

        var result = makeFlow(in: .showingBarcode)
        _ = result.reduce(.cameraAccessChecked(denied: true))
        XCTAssertNotEqual(result.content, .error(FoodCameraFlow.cameraAccessDeniedMessage), "A result is never replaced")
    }

    // MARK: Saving and quantity

    func testSavingAndQuantityTransitionsHaveExactEffects() {
        var flow = makeFlow(in: .showingBarcode)
        XCTAssertEqual(flow.reduce(.servingsChanged(2)), [])
        XCTAssertEqual(flow.reduce(.logTapped), [.log(servings: 2)])
        XCTAssertTrue(flow.isSaving)
        XCTAssertTrue(flow.isBusy)
        XCTAssertEqual(flow.reduce(.logTapped), [])
        XCTAssertEqual(flow.reduce(.logFinished), [])
        XCTAssertFalse(flow.isSaving)
        XCTAssertEqual(flow.reduce(.logFinished), [])
    }

    func testQuantityAndLogAreAcceptedOnlyOnResults() {
        for phase in FoodCameraFlow.Phase.allTestPhases where phase != .showingBarcode && phase != .showingLabel {
            var flow = makeFlow(in: phase)
            XCTAssertEqual(flow.reduce(.servingsChanged(2)), [], "\(phase)")
            XCTAssertEqual(flow.reduce(.logTapped), [], "\(phase)")
            XCTAssertEqual(flow.servings, 1, "\(phase)")
            XCTAssertFalse(flow.isSaving, "\(phase)")
        }
    }

    func testInvalidQuantityIsRejected() {
        var flow = makeFlow(in: .showingBarcode)
        for amount in [0, -1, Double.nan, .infinity] {
            XCTAssertEqual(flow.reduce(.servingsChanged(amount)), [])
            XCTAssertEqual(flow.servings, 1)
        }
    }

    // MARK: Panel content

    func testPanelContentIsAcceptedOnlyWhereThePhaseCanShowIt() {
        let draft = BarcodeManualFallbackFactory.destination(for: "123").draft
        let barcode = FoodCameraResultPanel.Content.barcode(draft, servings: 1, logged: false)
        for phase in FoodCameraFlow.Phase.allTestPhases {
            var flow = makeFlow(in: phase)
            let before = flow.content
            _ = flow.reduce(.contentChanged(barcode))
            XCTAssertEqual(flow.content == barcode, phase == .showingBarcode, "\(phase)")
            if phase != .showingBarcode { XCTAssertEqual(flow.content, before, "\(phase)") }
        }
    }

    func testRemoteResultsMorphBetweenListAndDetail() {
        var flow = makeFlow(in: .estimatingMeal)
        XCTAssertEqual(flow.reduce(.remoteResultsShown), [])
        XCTAssertEqual(flow.phase, .showingMealPhoto)
        XCTAssertEqual(flow.reduce(.remoteResultSelected), [.discardMealSession])
        XCTAssertEqual(flow.phase, .showingBarcode)
        XCTAssertEqual(flow.reduce(.remoteResultsShown), [])
        XCTAssertEqual(flow.phase, .showingMealPhoto)
    }

    func testDismissedFlowRejectsEventsAndContent() {
        var flow = makeFlow(in: .dismissed)
        let events: [FoodCameraFlow.Event] = [
            .barcodeRecognized("123", still: nil), .barcodeFromImage("123"), .shutterTapped(hasLiveScanner: true),
            .libraryOpened, .libraryCancelled, .imagePicked(photo), .importStarted, .logRejected("x"), .lookupFinished,
            .lookupFailed("x", destination: nil), .scannerFailed("x"), .importFailed("x"), .captureFailed("x"),
            .ocrFinished, .ocrFailed(photo), .mealEstimateUnavailable("late"), .mealEstimateFinished,
            .photoCaptured(photo), .imageBarcodeMissing(photo), .detailsOpened, .scannerStarted,
            .logTapped, .logFinished, .scanAgain(hasLiveScanner: true), .servingsChanged(2),
            .sceneInactive, .sceneActive, .navigationAway, .cameraAccessChecked(denied: true),
            .contentChanged(.message("late"))
        ]
        for event in events {
            XCTAssertEqual(flow.reduce(event), [])
            XCTAssertEqual(flow.phase, .dismissed)
        }
    }

    func testRepeatedDismissalHasNoEffects() {
        var flow = FoodCameraFlow()
        XCTAssertEqual(flow.reduce(.dismissed), [.stopScanning, .cancelWork, .torchOff, .discardMealSession])
        XCTAssertEqual(flow.reduce(.dismissed), [])
    }

    func testTorchToggleIsOwnedByScanningPhase() {
        var scanning = FoodCameraFlow()
        XCTAssertEqual(scanning.reduce(.torchToggled), [.torchOn])
        XCTAssertTrue(scanning.torchIsOn)
        XCTAssertEqual(scanning.reduce(.torchToggled), [.torchOff])
        for phase in FoodCameraFlow.Phase.allTestPhases where phase != .scanning {
            var other = makeFlow(in: phase)
            XCTAssertEqual(other.reduce(.torchToggled), [])
            XCTAssertFalse(other.torchIsOn)
        }
    }

    func testTorchTurnsOffWheneverTheScannerStops() {
        for stop: FoodCameraFlow.Event in [.sceneInactive, .navigationAway, .libraryOpened, .barcodeRecognized("1", still: nil)] {
            var flow = FoodCameraFlow()
            _ = flow.reduce(.torchToggled)
            XCTAssertTrue(flow.torchIsOn)
            XCTAssertTrue(flow.reduce(stop).contains(.torchOff))
            XCTAssertFalse(flow.torchIsOn)
        }
    }

    // MARK: Helpers

    private func scanAgainEffects(start: Bool) -> [FoodCameraFlow.Effect] {
        [.cancelWork, .torchOff, .discardMealSession, start ? .startScanning : .stopScanning]
    }

    private func liveScanningFlow() -> FoodCameraFlow {
        var flow = FoodCameraFlow()
        _ = flow.reduce(.sceneActive)
        _ = flow.reduce(.scannerStarted)
        return flow
    }

    private func makeFlow(in phase: FoodCameraFlow.Phase) -> FoodCameraFlow {
        var flow = FoodCameraFlow()
        switch phase {
        case .scanning:
            break
        case .lookingUp:
            _ = flow.reduce(.barcodeRecognized("123", still: nil))
        case .capturing:
            _ = flow.reduce(.shutterTapped(hasLiveScanner: false))
        case .readingLabel:
            _ = flow.reduce(.libraryOpened)
            _ = flow.reduce(.imagePicked(photo))
        case .library:
            _ = flow.reduce(.libraryOpened)
        case .showingBarcode:
            _ = flow.reduce(.barcodeRecognized("123", still: nil))
            _ = flow.reduce(.lookupFinished)
        case .showingLabel:
            flow = self.makeFlow(in: .readingLabel)
            _ = flow.reduce(.ocrFinished)
        case .estimatingMeal:
            flow = self.makeFlow(in: .readingLabel)
            _ = flow.reduce(.ocrFailed(photo))
        case .askingMealPhotoConsent:
            flow = self.makeFlow(in: .estimatingMeal)
            _ = flow.reduce(.mealPhotoConsentNeeded(photo))
        case .showingMealPhoto:
            flow = self.makeFlow(in: .estimatingMeal)
            _ = flow.reduce(.mealEstimateFinished)
        case .recovering:
            flow = self.makeFlow(in: .lookingUp)
            _ = flow.reduce(.lookupFailed("lookup failed", destination: nil))
        case .dismissed:
            _ = flow.reduce(.dismissed)
        }
        return flow
    }
}

private extension FoodCameraFlow.Phase {
    static var allTestPhases: [Self] {
        [
            .scanning, .lookingUp, .capturing, .readingLabel, .library, .showingBarcode, .showingLabel,
            .askingMealPhotoConsent, .estimatingMeal, .showingMealPhoto, .recovering, .dismissed
        ]
    }
}
