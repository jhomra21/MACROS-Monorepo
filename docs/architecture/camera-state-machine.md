# Camera state machine

Scope: the food camera sheet (`Features/Scan/Camera/*`) and the meal photo session (`Features/MealPhoto/MealPhotoSession.swift`).
All line numbers refer to `bedab6ad` (release/1.3, build 52), before the refactor in this branch.
`Sheet` = `FoodCameraSheet.swift`, `Actions` = `FoodCameraSheet+Actions.swift`, `Flow` = `FoodCameraFlow.swift`, `Preview` = `FoodCameraPreview.swift`, `Meal` = `MealPhotoSession.swift`.

Before this work only part of the camera was an explicit state machine. `FoodCameraFlow` had a `Phase`, but the rest of the mode lived in about 30 `@State` values on the sheet that were set from async tasks, `onChange` handlers and button closures. The 845263a6 bug (shutter after a failed meal photo) came from one of these: the flow said "capture allowed", the scanner object was stopped, and nothing tied the two together.

## 1. State inventory

"Impossible" lists combinations the types allow but the product must never show.

### Owned by `FoodCameraFlow` (already explicit)

| State | Meaning | Set by | Read by |
| --- | --- | --- | --- |
| `phase` | The coarse mode: scanning, lookingUp, capturing, readingLabel, library, showingBarcode/Label/MealPhoto, estimatingMeal, recovering, dismissed | `reduce` only | `active`, `busy`, `isProcessingPhoto` (Sheet 900-913), every guard in Actions |
| `isInactive` | Scene inactive or view navigated away | `sceneInactive/Active`, `navigationAway` | `active`, torch, scan again |
| `isSaving` | A log write is in progress | `logTapped/logFinished` | `busy` |
| `servings` | Servings of the current barcode/label result | `servingsChanged`, reset by `imagePicked`, `scanAgain` | result panel |
| `torchIsOn` (private) | Flow's idea of the torch | `torchToggled`, cleared on any `.torchOff` | nothing outside the flow |
| `libraryPausedScanning`, `phaseBeforeLibrary`, `didNavigateAway` (private) | Where to return to after the picker; whether the sheet was pushed over | library and navigation events | `libraryCancelled`, `sceneActive`, meal events |

### Owned by the sheet (implicit)

| State | Meaning | Set by | Read by | Impossible combinations it allows |
| --- | --- | --- | --- | --- |
| `scannerController` (Sheet 40) | UIKit handle to the live `DataScannerViewController` | `FoodCameraPreview.onReady` (Sheet 884); cleared by `suspendScannerForDetails` (Actions 309) | `startScanner`, `capturedImage`, `foundBarcode` | `phase == .scanning` with `nil` controller and `pendingScannerStart == false` (scanner never starts) |
| `pendingScannerStart` (41) | "Start as soon as the preview is ready" | `startScanner` (Actions 363), cleared by `.stopScanning` | `onReady` | `true` while `scannerSuspendedForDetails`; `true` while phase is a result |
| `scannerSuspendedForDetails` (59) | The preview view is removed while details are edited | `suspendScannerForDetails` (Actions 308), `resumeScanning` (332) | `preview` (Sheet 877) | Suspended with `detailsEditor == nil` (after logging, Actions 242) or with the editor collapsed (`Less`). It is only cleared by Scan again. Suspended with phase `.scanning` |
| `useStillCamera`, `stillCameraImage` | System camera sheet is up (no live scanner, or capture fallback), and the photo it returned | `capturePhoto` sets the flag; the picker callbacks store the photo and clear the flag; `finishStillCamera` (the sheet's `onDismiss`) clears the photo | sheet presentation, `finishStillCamera` | `useStillCamera` `true` while phase is not `.capturing` |
| `captureImageData` (53) | JPEG of the photographed label for the details editor | `readLabel` (Actions 187), cleared in `resumeScanning` | `openDetails` | Set while content is not `.label` |
| `pendingImage` (54) | Full-size photo waiting for barcode scan, OCR or meal estimate | picker callbacks, `capturePhoto`, cleared in `readPendingLabel` and `.estimateMeal` | `.scanImage`, `.readLabel`, `.estimateMeal` effects, which silently `continue` when it is `nil` (Sheet 843, 851, 855) | Phase `.readingLabel` with `nil` image: the effect is dropped and the spinner never ends |
| `frozenImage` (55) | The still shown over the viewport | `foundBarcode` (Actions 63, 72), `capturePhoto` (148), `processPendingImage` (159); cleared at `startScanner` success (369), `capturedImage` (127), `resumeScanning` when no live scanner (338), `libraryCancelled` (Sheet 184), dismissal (254) | viewport (Sheet 593), `isProcessingPhoto` | Set while the scanner is scanning (allowed only until `startScanning` succeeds); set with phase `.scanning` and the scanner stopped; `nil` with phase `.readingLabel` (one frame, between `imagePicked` and the task's first line) |
| `processingTask` (50) | The one in-flight lookup, capture, OCR, or meal request | `startProcessing` (Actions 356) | `.cancelWork` | Running while the panel shows a final result; two logical requests sharing one task slot; completion events carry no identity |
| `barcodeCaptureTask` (51) | Live-barcode freeze-frame capture | `foundBarcode` (Actions 64) | `.stopScanning` | Alive after the flow left `.scanning` (it re-checks the phase at Actions 71) |
| `importingPhoto`, `selectedPhoto`, `showingLibraryPicker` (42-44) | PhotosPicker bindings and import-in-progress | `onChange` handlers (Sheet 162-185) | the same handlers | `libraryCancelled` can fire after a pick (ordering of the two `onChange`s) |
| `panelContent` (45) | What the result card shows | `.content` effects, and one direct write (Sheet 957) | everything | Content `.barcode` with phase `.scanning`; `.message("Reading label…")` with no request running; `.meal` with no session |
| `storedRecoveryDestination` (63) | Manual-entry draft for the last failed barcode | `recoveryDestinationChanged` | `showManualRecovery` | Non-nil while a label result is shown (the DEBUG library path never clears it, Sheet 743-745) |
| `mealSession` (65) | Reference object for one meal estimate (own `Phase`, Meal 64-68) | `estimateMeal` (Sheet 982), nil in `resumeScanning` | `resultPanel`, `resultOverlay` title | Alive after a packaged result was selected or a barcode was found; alive with `Meal.phase == .estimating` after the request was cancelled; replaced without `finish()` |
| `mealPicker` (66) | Food picker sheet target | meal card | sheet | Open while phase is not `.showingMealPhoto` |
| `offersMealPhotoPaywall` (68) | "Meal Photo with Pro" button in the error card | `.estimateMeal` effect (Sheet 856-858) | error panel | `true` while a later, unrelated error is shown. Only reset when the next estimate starts |
| `isMealPhotoPaywallPresented` (67) | Paywall sheet | button | sheet | none |
| `detailsEditor`, `detailsExpanded` (56-57) | Details form and its disclosure | `openDetails`, `showManualRecovery`, log, `resumeScanning` | panel, dirty dismissal | Editor non-nil with content `.message`/`.error`/`.meal`; expanded with no editor (the meal card also uses `detailsExpanded`) |
| `packagedExit` (58) | Fade-out step of the packaged list/detail morph | `morphPackaged` | panel | Stuck non-nil if the animation completion never runs |
| `route` (64) | Pushed AddFood destination | buttons | `navigationDestination` | Pushed while a request is in flight (the flow cancels it but keeps its phase, see F9) |
| `permissionDenied` (71) | Camera access was denied | `onAppear`, scene active, `showError` | error panel | `true` after the user granted access in Settings (never reset, see F13) |
| `logError` (72) | Alert text for a failed log | `logBarcode(servings:)` | alert | none |
| `torch`, `torchIsOn` (76-77) | Torch device and its UI mirror | `.torchOn/.torchOff` effects | options menu | `torchIsOn` differs from the flow's private flag when the device has no torch; torch on in a phase that cannot turn it off (F12) |
| `feedbackToken`, `detectionFeedbackToken` | Haptic triggers | log, lookup | `sensoryFeedback` | none |
| `pendingExit` (61) | Discard-changes dialog target | `requestExit` | dialog | none |
| `isCameraDismissalActive`, `cameraCardVisible`, `cameraRevealVisible`, heights, sizes, `isKeyboardVisible`, `isCameraOptionsExpanded` | Layout and animation | view code | view code | Layout only. Stay `@State` |

### Meal session (`MealPhotoSession.Phase`: estimating, message, review)

It is correct on its own. The problem is its lifetime: the sheet decides when it exists. `Sheet.resultPanel` shows the meal card only when both `mealSession != nil` and `content.kind == .meal` (Sheet 274), so two values must agree.

## 2. States and transitions

```mermaid
stateDiagram-v2
    [*] --> Scanning: sheet appears, scanner starts
    Scanning --> LookingUp: live barcode (freeze frame, stop scanner)
    Scanning --> Capturing: shutter
    Scanning --> Library: Choose a Photo (stop scanner)
    Scanning --> Recovering: scanner start failed
    Library --> Scanning: picker cancelled (restart if it was running)
    Library --> ReadingLabel: photo picked
    Capturing --> ReadingLabel: photo captured (stop scanner)
    Capturing --> Recovering: capture failed
    Capturing --> ReadingLabel: system camera photo (no live scanner)
    Capturing --> Scanning: system camera cancelled
    ReadingLabel --> LookingUp: barcode found in photo
    ReadingLabel --> ShowingLabel: OCR usable
    ReadingLabel --> EstimatingMeal: OCR unusable or failed
    ReadingLabel --> Recovering: import failed
    LookingUp --> ShowingBarcode: product found
    LookingUp --> Recovering: lookup failed (offer manual entry)
    EstimatingMeal --> ShowingMealPhoto: review / packaged search shown
    EstimatingMeal --> Recovering: not food / unclear / packaged without match / error / offline / paywall
    ShowingMealPhoto --> ShowingBarcode: packaged result selected
    ShowingBarcode --> ShowingMealPhoto: Results (back to packaged list)
    ShowingBarcode --> Details: Details
    ShowingLabel --> Details: Edit details
    Details --> ShowingBarcode: Less
    Details --> ShowingLabel: Less
    ShowingBarcode --> ShowingBarcode: Log (logged state)
    ShowingLabel --> ShowingLabel: Log
    Recovering --> Capturing: shutter
    Recovering --> Library: Choose a Photo
    Recovering --> ShowingBarcode: Enter manually with a barcode draft
    Recovering --> Scanning: Retake / Scan again
    ShowingBarcode --> Scanning: Scan again
    ShowingLabel --> Scanning: Retake
    ShowingMealPhoto --> Scanning: Retake
    EstimatingMeal --> Scanning: Cancel
    EstimatingMeal --> AskingConsent: meal photos not yet allowed (nothing sent)
    AskingConsent --> EstimatingMeal: Continue (same photo)
    AskingConsent --> Recovering: Not Now or swipe (nothing sent)
    ReadingLabel --> Scanning: Cancel
    Scanning --> Scanning: app backgrounded, then active (restart)
    Scanning --> Pushed: Search / Enter manually
    Pushed --> Scanning: back (scanner restarts)
    Pushed --> Recovering: back while a meal estimate was cancelled
    Scanning --> Dismissed: sheet closed
    Dismissed --> [*]
```

Cross-cutting rules (all phases):

- **Background / foreground**: `sceneInactive` stops the scanner and torch but lets a request finish (Flow 229). `sceneActive` restarts only in `.scanning` (Flow 240).
- **Sheet dismissed mid-request**: `.dismissed` stops the scanner, cancels `processingTask`, turns the torch off (Flow 245). It also calls `mealSession.finish()` (Sheet 255). A reopened sheet is a new `FoodCameraSheet` with fresh state.
- **No live scanner** (simulator, or access denied): `canLiveScan == false`. The preview is empty; the shutter opens the system camera (`useStillCamera`) or fails (`capturePhoto`). The picker's callbacks only store the photo and close; `finishStillCamera` runs from the sheet's `onDismiss`, after the camera has finished closing, and sends `imagePicked`, or resumes scanning when there is no photo (Cancel or swipe). It does nothing once the whole camera is closed. This keeps the permission sheet from opening over the system camera. Untested: the simulator has no camera.
- **Meal photo permission (1.6)**: the sheet asks in the `.estimateMeal` effect, after the Pro or free-scan check and before anything is sent. `askingMealPhotoConsent` holds the photo, shows no loading overlay and counts as in flight. The answer carries `mealPhotoConsentRequest`; Continue starts a new request, so a late answer or the dismissal that follows it changes nothing. Background and foreground leave the question open.
- **Keyboard / details**: layout only (`isKeyboardVisible`, `detailsExpanded`). Opening details on a barcode/label/packaged result also releases the scanner (Actions 305).
- **Rapid taps**: shutter (Flow 113 plus `.disabled(busy)`), Log (Flow 206), Scan again/Retake (idempotent, `resumeScanning` runs twice harmlessly), packaged morph (Actions 41).

## 3. Failure modes

Status key: **safe** = already prevented (evidence given), **bug** = reproducible from the code at `bedab6ad`, **unreachable** = needs hardware or a system picker that UI tests cannot drive (covered by reducer tests instead).

| # | Failure | Status at `bedab6ad` | Evidence |
| --- | --- | --- | --- |
| F1 | Shutter after a failed or finished photo while the live scanner is stopped (opens system camera, "Reading label… / Slow down." sticks) | **safe** since 845263a6, but as a patch inside `capturedImage`; nothing in the flow knows the scanner is stopped | Actions 120-131 restarts it. Flow 113 allows the shutter in `.recovering` regardless of scanner state |
| F2 | Shutter while the scanner object is released for details (`scannerController == nil`): `ScannerNotReady` is thrown and the user sees "Couldn't capture that photo" | **unreachable** today (the shutter is hidden while a result is frozen, Sheet 554), but representable: `.showingBarcode` + suspended + error content | Actions 125, Sheet 308-309. `logBarcode` can set `.error` content while in `.showingBarcode` (Actions 220) |
| F3 | Capture fails after the scanner was restarted for the shutter: phase `.recovering`, scanner still running, torch possibly on. A barcode in view is reported and swallowed (`foundBarcode` runs, `barcodeRecognized` is ignored outside `.scanning`), and `hasReportedBarcode` stays `true` | **bug** (hardware only) | `captureFailed` has no `stopScanning` effect (Flow 148-152). `startScanning` skips `reset()` when already scanning (Preview 16-19), so Retake never re-arms the barcode callback |
| F4 | Torch stays on after a failed capture; the torch button is disabled outside `.scanning` (Sheet 758), so only Retake turns it off | **bug** (hardware only), same cause as F3 | Flow 92-94, 148-152 |
| F5 | Double capture: second shutter tap while capturing | **safe** | Flow 113 (only idle phases) and `.disabled(busy)` Sheet 721. Test: `testSecondShutterIsIgnoredDuringCapture` |
| F6 | Stale async result lands after the user moved on (Cancel, Retake, scan again, new photo) | **safe by convention**: each task checks `Task.isCancelled` before sending (Actions 69, 99-103, 146, 165, 182, 200; Sheet 934, 943, 987), and `.cancelWork` cancels the single task slot. Nothing in the reducer identifies which request an event belongs to, and `.contentChanged` is accepted in every phase (Flow 97) | A missed `isCancelled` check would silently show the old result |
| F7 | New request started while an old one runs: `startProcessing` cancels it but cannot wait for it (an AVFoundation capture cannot be cancelled) | **safe by convention**: `capturePhoto` re-checks cancellation after the await (Actions 146) | Actions 356-359 |
| F8 | `pendingImage == nil` when an effect needs it: the effect is dropped, phase stays `.readingLabel`/`.estimatingMeal`, spinner forever | **safe today** (the image is set just before the event), but the guard hides a real inconsistency | Sheet 843, 851, 855 |
| F9 | Pushing AddFood (Search / Enter manually) while a request is in flight, then going back. Only the meal estimate is recovered; lookup, capture and OCR phases keep their phase with a cancelled task | **unreachable**: those phases show no Search/Manual buttons (panel is a message or empty, Sheet 287-289; `errorPanel` is only for `.error`). The reducer would leave a stuck spinner | Flow 234-238 handles only `.estimatingMeal`; Flow 241-244 |
| F10 | Dismiss the sheet during a meal estimate, reopen | **safe**: the old tasks are cancelled and the new sheet has fresh state. Covered end to end below | Flow 245-248, Sheet 252-257 |
| F11 | `frozenImage` out of sync with the phase: a failed photo stays frozen under the error card with the scanner stopped (this is the setup for F1); one frame of `.readingLabel` with no still shows "Looking for a barcode…" in the card | **bug (cosmetic)** for the one-frame flicker; the failed still under an error is intentional | Actions 159 sets the still inside the task, one run-loop after `imagePicked` (Flow 132) |
| F12 | Torch left on after leaving | **safe** for scene inactive, navigation, dismissal, scan again, barcode, library; **bug** after capture failure (F4) | Flow 122, 198, 226, 231, 244, 248 |
| F13 | Camera access granted in Settings: the "Camera access is off" card and `permissionDenied` stay | **bug** (hardware only) | Sheet 189-195 only ever sets `permissionDenied = true`; nothing clears the content or the flag |
| F14 | `offersMealPhotoPaywall` stays `true` after the paywall message, so a later unrelated error (for example a failed barcode lookup) shows "Meal Photo with Pro" | **bug** | Sheet 856-858 resets it only inside the next `.estimateMeal` |
| F15 | `mealSession` alive after a packaged result was selected or after another input: cosmetic (error title says Retake instead of Scan again), and an old session is replaced without `finish()` | **bug (cosmetic)** | Sheet 982, 565, `remoteResultSelected` Flow 188 does not touch it |
| F16 | Library cancel races with a pick: `showingLibraryPicker` flips to false before `selectedPhoto` is observed, `libraryCancelled` returns to the previous phase, the photo is dropped | **unreachable** (the system Photos picker cannot be driven by a UI test; DEBUG fixture bypasses it) | Sheet 162-185 |
| F17 | Recovery destination of an old barcode failure survives a library photo on the DEBUG path | **bug (DEBUG only)**: the real path clears it (Sheet 167), the fixture path does not (Sheet 743-745). A divergence the model removes | |
| F18 | Retake or Scan again twice quickly | **safe**: `resumeScanning` and `.scanAgain` are idempotent | Actions 327-341, Flow 222-226 |
| F19 | Double Log | **safe** | Flow 206 (`isSaving`), Actions 227 |
| F20 | Packaged result tapped twice during the morph | **safe** | Actions 41 |
| F21 | Details opened then closed (Less), then the user taps Scan again: scanner preview must be re-created and started | **safe**: `scannerSuspendedForDetails = false` before `.scanAgain`, then `pendingScannerStart` starts it in `onReady` | Actions 327-336, Sheet 880-886 |
| F22 | Meal result, open details (Edit foods), close, shutter | **unreachable**: shutter hidden while a meal result is frozen (Sheet 554). The meal card uses `detailsExpanded` but does not release the scanner. Covered as a UI test to prove the UI does not offer it | |
| F23 | Barcode found while the scanner is running in a non-scanning phase (barcode detected during `.capturing` after the restart in `capturedImage`) | **safe**: `.barcodeRecognized` needs `.scanning` (Flow 103); `foundBarcode` re-checks (Actions 71). `frozenImage` is cleared first (Actions 63), which is harmless | |
| F24 | Task not cancelled on dismissal or navigation | **safe** for `processingTask` and `barcodeCaptureTask` (Flow 241-248, Sheet 823) | The detached OCR in `showPackagedSearch` is not cancellable but its result is dropped (Sheet 943) |
| F25 | App backgrounded mid-request | **safe**: the estimate may complete in the background (`mealEstimateFinished` is accepted while inactive); other requests continue. Scanner restarts only when `.scanning` | Flow 229-240; tests `testMealEstimateBackgroundCompletionRetakeAndDuplicateImageEvents` |
| F26 | Panel content not matching the phase (`.message("Reading label…")` with no request, `.meal` with no session, `.barcode` while `.scanning`) | **bug class**: `contentChanged` is accepted in any phase | Flow 97-98 |
| F27 | Barcode scanning dies after a failed capture. Steps (device): scanner running, tap the shutter, point at a barcode while `.capturing`, make the capture fail. The reducer drops the barcode, the coordinator keeps `hasReportedBarcode == true`, `captureFailed` returns to `.scanning` without a re-arm, and Scan again calls `startScanning()`, which skips `reset()` because VisionKit is already running. No barcode is reported until the sheet closes. Also: a live-barcode freeze-frame capture that is still pending when the user taps Scan again sends `.barcodeRecognized` without a request id and starts a lookup | **fixed** (hardware only; reducer tests) | Flow `captureFailed`; Preview `startScanning`; Actions `foundBarcode` |
| F28 | "Enter manually" opens a draft with an old barcode. Steps: a barcode lookup fails (offline), so the card offers "Enter manually". Open the library picker (Recovering → Library), pick a photo that cannot be imported. `importFailed` enters `.recovering` and keeps the old `recoveryDestination`, so "Enter manually" opens the old barcode's draft | **fixed** (the system Photos picker cannot be driven by a UI test; reducer tests) | Flow `importFailed`; `libraryOpened` does not clear it |
| F29 | Quick shutter after Details. Steps (device): open Details on a barcode result (scanner released), tap Scan again, and tap the shutter before the new preview's `onReady`. `shutterTapped` returned `[.startScanning, .capturePhoto]`: `startScanning` has no controller yet, `capturePhoto` throws `ScannerNotReady`, `captureFailed` stops the scanner, and the late `onReady` no longer starts it (`scanner == .stopped`). Also, when `startScanning()` throws synchronously the request is bumped, but the effect loop still launches the capture | **fixed** (hardware only; reducer tests) | Flow `shutterTapped`; Actions `capturedImage`, `startScanner` |
| F30 | Shutter ignored after a Log validation error. Steps: a barcode lookup returns a product with nutrition but no name, tap Log. The error replaces the result and the shutter appears (the card is no longer frozen), but the phase stays `.showingBarcode`, so `shutterTapped` is ignored. Release 1.3 accepted it | **fixed** (the fixture cannot script a barcode lookup, so a UI test cannot reach it; reducer tests) | Actions `logBarcode`; Flow `shutterTapped` accepts only `.scanning` and `.recovering` |

## 4. Design decision

`FoodCameraFlow` becomes the one place that decides:

- the phase, plus a **request id**: every event that starts work bumps it, every event that abandons work bumps it, and results from async work carry the id they were started with. A mismatch drops the event, so F6, F7 and F26 are enforced by the reducer, not by remembering `isCancelled`;
- the **scanner state** (stopped, wanted, running, released for details) which replaces `pendingScannerStart` and `scannerSuspendedForDetails` and lets the reducer refuse a capture it cannot serve (F1, F2) and stop a scanner it must not leave running (F3, F4);
- the **frozen still** and the **photo in flight**, set atomically with the phase change that needs them (F8, F11);
- the **panel content**, the recovery destination and the paywall offer, cleared by the transitions that end them (F14, F17, F26);
- the camera-access flag (F13).

The view sends events and runs the returned effects. Layout state, the details editor form, the PhotosPicker bindings, the `useStillCamera` presentation binding and the meal session object stay in the view (they are SwiftUI presentation or a reference-type document, not camera mode). The meal session is discarded by an effect whenever the flow starts different work (F15).

## Outcome

State now lives in `FoodCameraFlow` (phase, scanner, request id, still, panel content, recovery destination, paywall offer, camera-access flag). The sheet sends events and runs effects.

| Status | Failures |
| --- | --- |
| Was a bug, fixed | F1 (the reported one), F2, F3, F4, F9 (generalized to every in-flight phase), F11, F12 (after capture failure), F13, F14, F15, F17, F26, and from review F27 to F30 |
| Already safe, now also enforced by the reducer | F5 to F8, F10, F18 to F25 |
| Cannot be reached in a UI test | F3, F4, F13, F27, F29 (camera hardware), F16, F28 (system Photos picker), F30 (barcode lookup). Reducer tests in `FoodCameraFlowTests` cover them |

End to end checks live in `CameraStateMachineUITests`: shutter after a failed meal photo, Retake then shutter, packaged list back to the camera then shutter, details opened and closed then Retake and shutter, double tap on the shutter, closing during analysis then reopening.

Review fixes (F27 to F30): `captureFailed` with a running scanner and every `startScanning` re-arm the barcode coordinator, and the freeze-frame capture carries its request id; `importStarted` and `importFailed` clear the recovery destination; `shutterTapped(hasLiveScanner:)` waits for `scannerStarted` of the same request before capturing (a failed start ends the request through `scannerFailed`); a rejected Log (`logRejected`) moves to `.recovering`, as release 1.3 behaved, so the visible shutter works.
