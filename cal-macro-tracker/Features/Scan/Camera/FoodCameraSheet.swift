#if os(iOS)
import AVFoundation
import PhotosUI
import SwiftData
import SwiftUI
import UIKit
import VisionKit

struct FoodCameraSheet: View {
    static let zoomTransitionID = "food-camera"

    private static let sideButtonDiameter: CGFloat = 44
    private static let shutterDiameter: CGFloat = 66
    private static let shutterDiscDiameter: CGFloat = 52
    private static let shutterHitDiameter: CGFloat = 68

    @Environment(\.dismiss) var dismiss
    @Environment(\.isPresented) var isPresented
    @Environment(\.modelContext) var modelContext
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(SharingSyncService.self) var sharingSyncService
    @Environment(AppEntitlements.self) private var entitlements
    @Query private var goals: [DailyGoals]
    @AppStorage(AppStorageKeys.mealPhotoTrialScansUsed) private var trialScansUsed = 0
    @AppStorage(AppStorageKeys.mealPhotoEstimatesAllowed) private var allowsMealPhotoEstimates = false

    let loggingDay: CalendarDay?
    let onFoodLogged: () -> Void

    @State private var cameraRevealVisible = false
    @State private var cameraCardVisible = false
    @State private var resultContentHeight: CGFloat = 0
    @State private var resultActionHeight: CGFloat = 0
    @State private var detailsButtonSize: CGSize = .zero
    @State private var isCameraDismissalActive = false
    @State var scannerController: FoodCameraScannerController?
    @State var selectedPhoto: PhotosPickerItem?
    @State var importingPhoto = false
    @State var showingLibraryPicker = false
    @State var labelInitialDraft: FoodDraft?
    @State var flow = FoodCameraFlow()
    @State var processingTask: Task<Void, Never>?
    @State var barcodeCaptureTask: Task<Void, Never>?
    @State var useStillCamera = false
    @State private var stillCameraImage: UIImage?
    @State var captureImageData: Data?
    @State var detailsEditor: FoodLogEditorState?
    @State var detailsExpanded = false
    @State var packagedExit: PackagedMorph.Exit?
    @State private var isKeyboardVisible = false
    @State private var pendingExit: CameraDetailsExit?
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State var route: FoodCameraRoute?
    @State var mealSession: MealPhotoSession?
    @State private var mealPicker: MealPhotoPickerTarget?
    @State private var isMealPhotoPaywallPresented = false
    @State var feedbackToken = 0
    @State var detectionFeedbackToken = 0
    @State var logError: String?
    /// The typed servings text is not a usable amount. The flow keeps the last good amount meanwhile, so Log must not read it.
    @State var hasInvalidTypedServings = false

    let barcodeScanner = BarcodeImageScanner()
    let labelRecognizer = NutritionLabelTextRecognizer()
    @State var torch = FoodCameraTorch()
    @State private var isCameraOptionsExpanded = false
    @Namespace private var optionsNamespace
    private var canEstimateMeal: Bool {
        MealPhotoTrial.canScan(hasPro: entitlements.canUse(.mealPhotoScan), used: trialScansUsed)
    }

    var result: FoodCameraResultPanel.Content { flow.content }

    /// Packaged results and their selected detail keep their whole content in view, so they get more of the screen than a barcode or label card.
    private func compactHeightFraction(for kind: FoodCameraResultPanel.Content.Kind) -> CGFloat {
        switch kind {
        case .packagedSearch, .remoteFood: 0.7
        // Stacked footer buttons take most of a 0.45 card at accessibility sizes and cut the header's own lines.
        default: dynamicTypeSize.isAccessibilitySize ? 0.6 : 0.45
        }
    }

    var resultSelectionAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.4, bounce: 0.15)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let sideBySide = detailsExpanded && verticalSizeClass == .compact && !isKeyboardVisible
                let layout = sideBySide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                let expandedHeight =
                    isKeyboardVisible || sideBySide
                    ? geometry.size.height : min(geometry.size.height * 0.75, max(0, geometry.size.height - 170))
                layout {
                    stagedResultPanel(
                        maxHeight: geometry.size.height * compactHeightFraction(for: result.kind),
                        expandedHeight: expandedHeight
                    )
                    .frame(width: sideBySide ? geometry.size.width * 0.65 : nil)
                    .zIndex(1)
                    cameraViewport(bottomSafeAreaInset: geometry.safeAreaInsets.bottom)
                }
                .animation(resultContentAnimation, value: result.kind)
                .animation(resultContentAnimation, value: resultContentHeight)
                .animation(detailsExpansionAnimation, value: detailsExpanded)
                .animation(layoutAnimation, value: isKeyboardVisible)
                .background { Color.black.ignoresSafeArea() }
                .containerBackground(.clear, for: .navigation)
                .toolbar(.hidden, for: .navigationBar)
                .environment(\.colorScheme, .dark)
            }
            .navigationDestination(item: $route) { destination in
                switch destination {
                case .manual:
                    AddFoodScreen(initialMode: .manual, loggingDay: loggingDay)
                case .search:
                    AddFoodScreen(loggingDay: loggingDay)
                }
            }
            .sheet(item: $mealPicker) { target in
                NavigationStack {
                    mealPickerContent(for: target)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") { mealPicker = nil }
                            }
                        }
                }
            }
            .sheet(isPresented: $useStillCamera, onDismiss: finishStillCamera) {
                CameraImagePicker(onImagePicked: { image in
                    stillCameraImage = image
                    useStillCamera = false
                }) {
                    useStillCamera = false
                }
                .ignoresSafeArea()
            }
            .onChange(of: selectedPhoto) { _, item in
                guard let item else { return }
                guard flow.phase == .library, importingPhoto == false else { return }
                importingPhoto = true
                selectedPhoto = nil
                send(.importStarted)
                startProcessing { request in
                    defer { importingPhoto = false }
                    await ScanStillImageImport.loadSelectedPhoto(
                        item,
                        clearSelection: {},
                        processImage: { send(.imagePicked(FoodCameraFlow.Photo($0)), request: request) },
                        onError: { showImportError($0, request: request) }
                    )
                }
            }
            .onChange(of: showingLibraryPicker) { _, isPresented in
                guard isPresented == false, selectedPhoto == nil, importingPhoto == false else { return }
                send(.libraryCancelled)
            }
            .onChange(of: result.kind) { _, _ in hasInvalidTypedServings = false }
            .onChange(of: route) { _, destination in
                if destination != nil { isCameraOptionsExpanded = false }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    send(.cameraAccessChecked(denied: AVCaptureDevice.authorizationStatus(for: .video) == .denied))
                    send(.sceneActive)
                } else {
                    send(.sceneInactive)
                }
            }
            .onAppear {
                send(.cameraAccessChecked(denied: AVCaptureDevice.authorizationStatus(for: .video) == .denied))
            }
            .onAppear {
                if flow.phase != .dismissed { send(.sceneActive) }
            }
            .onDisappear { send(.navigationAway) }
            .sensoryFeedback(.success, trigger: feedbackToken)
            .sensoryFeedback(.impact(weight: .medium), trigger: detectionFeedbackToken)
            .photosPicker(isPresented: $showingLibraryPicker, selection: $selectedPhoto, matching: .images)
            .sheet(isPresented: $isMealPhotoPaywallPresented) {
                ProPaywallSheet(context: .mealPhoto)
            }
            .sheet(item: mealPhotoConsentPrompt) { prompt in
                MealPhotoConsentSheet(
                    onContinue: { allowMealPhotoEstimates(request: prompt.id) },
                    onNotNow: { declineMealPhotoEstimate(request: prompt.id) }
                )
            }
        }
        .background { Color.black.ignoresSafeArea() }
        .bottomPinnedKeyboardVisibility($isKeyboardVisible)
        .modifier(
            CameraDirtyDismissal(isDirty: detailsEditor?.isDirty == true) {
                detailsEditor = nil
                detailsExpanded = false
                softenCameraForDismissal()
            }
        )
        .confirmationDialog(
            "Discard changes?",
            isPresented: Binding(
                get: { pendingExit != nil }, set: { if !$0 { pendingExit = nil } }
            ), titleVisibility: .visible, presenting: pendingExit
        ) { exit in
            Button("Discard Changes", role: .destructive) {
                pendingExit = nil
                if exit == .close { closeCamera() } else { resumeScanning() }
            }
            Button("Keep Editing") { pendingExit = nil }
        } message: { _ in
            Text("Your food edits haven’t been logged.")
        }
        .background {
            CameraPresentationTransitionObserver(
                onPresentationFinished: revealCameraCard,
                onDismissalBegan: {
                    if detailsEditor?.isDirty != true { softenCameraForDismissal() }
                },
                onDismissalCancelled: restoreCameraAfterCancelledDismissal
            )
            .frame(width: 0, height: 0)
        }
        .onChange(of: isPresented) { _, presented in
            if presented == false {
                send(.dismissed)
            }
        }
        .alert(
            "Couldn’t log",
            isPresented: Binding(
                get: { logError != nil },
                set: { if $0 == false { logError = nil } }
            )
        ) {
            Button("OK") { logError = nil }
        } message: {
            Text(logError ?? "")
        }
    }

    @ViewBuilder
    private func resultPanel(maxHeight: CGFloat, expandedHeight: CGFloat) -> some View {
        if let mealSession, result.kind == .meal {
            MealPhotoCameraCard(
                session: mealSession,
                isExpanded: $detailsExpanded,
                loggingDay: loggingDay,
                maxCompactHeight: maxHeight,
                expandedHeight: expandedHeight,
                onPickFood: { mealPicker = $0 },
                onFoodLogged: onFoodLogged,
                onLogFailed: { logError = $0 }
            )
            .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(.blurReplace))
            .cameraResultCard(opaque: true)
        } else if isProcessingPhoto || flow.phase == .askingMealPhotoConsent {
            // The loading overlay on the photo is the only status while a photo is read or estimated.
            EmptyView()
        } else {
            foodResultPanel(maxHeight: maxHeight, expandedHeight: expandedHeight)
        }
    }

    @ViewBuilder
    private func foodResultPanel(maxHeight: CGFloat, expandedHeight: CGFloat) -> some View {
        let panel = FoodCameraResultPanel(
            content: displayedResult,
            goals: MacroGoalsSnapshot(goals: DailyGoals.activeRecord(from: goals)),
            onChangeServings: { amount in
                hasInvalidTypedServings = detailsEditor == nil && !(amount.isFinite && amount > 0)
                if detailsEditor != nil {
                    detailsEditor?.servingsAmount = amount
                    return
                }
                send(.servingsChanged(amount))
                switch result {
                case let .barcode(draft, _, logged):
                    send(.contentChanged(.barcode(draft, servings: flow.servings, logged: logged)))
                case let .label(draft, notes, missing, _, logged):
                    send(.contentChanged(.label(draft, notes: notes, missingNutrients: missing, servings: flow.servings, logged: logged)))
                case let .remoteFood(title, results, selected, draft, _, logged):
                    send(.contentChanged(.remoteFood(title, results, selected, draft, servings: flow.servings, logged: logged)))
                default:
                    break
                }
            },
            onChangeName: { name in
                if detailsEditor != nil {
                    detailsEditor?.draft.name = name
                    return
                }
                guard case let .label(draft, notes, missing, servings, logged) = result else { return }
                var editedDraft = draft
                editedDraft.name = name
                send(.contentChanged(.label(editedDraft, notes: notes, missingNutrients: missing, servings: servings, logged: logged)))
            },
            onLog: logBarcode,
            onDetails: openDetails,
            onManual: showManualRecovery,
            onSearch: { route = .search },
            onSelectRemote: selectPackagedSearchResult,
            onResults: showPackagedSearchResults,
            onScanAgain: { requestExit(.scanAgain) },
            showSettings: flow.cameraAccessDenied,
            onSettings: openSettings,
            showsMealPhotoPaywallOffer: flow.offersMealPhotoPaywall,
            onMealPhotoPaywall: { isMealPhotoPaywallPresented = true },
            showsActionButtons: !hasDetailsActions,
            footerFollows: hasDetailsActions && !detailsExpanded,
            gramsAmount: detailsEditor?.quantityMode == .grams ? detailsEditor?.gramsAmount : nil,
            headerTrailingInset: detailsExpanded && !separateDetailsHeader ? detailsButtonSize.width + 12 : 0,
            packagedExit: packagedExit
        )
        VStack(spacing: 0) {
            ScrollView {
                panel
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        resultContentHeight = $0
                    }
            }
            .frame(
                height: detailsExpanded && isKeyboardVisible
                    ? 0
                    : min(
                        resultContentHeight,
                        detailsExpanded
                            ? (dynamicTypeSize.isAccessibilitySize || verticalSizeClass == .compact
                                ? expandedHeight * 0.4 : resultContentHeight)
                            : max(0, maxHeight - (hasDetailsActions ? resultActionHeight : 0))
                    )
            )
            .scrollDisabled(!hasActionableResult)
            .scrollBounceBehavior(.basedOnSize)
            .clipped()
            .accessibilityHidden(detailsExpanded && isKeyboardVisible)
            .padding(.top, detailsExpanded && separateDetailsHeader ? detailsButtonSize.height + 12 : 0)
            if let editor = detailsEditor {
                FoodCameraDetailsEditor(
                    editor: Binding(get: { detailsEditor ?? editor }, set: { detailsEditor = $0 }),
                    onQuantityChange: { send(.servingsChanged($0)) },
                    isExpanded: detailsExpanded
                )
                // Keep the same Form, but reveal only its body below the single persistent summary.
                .frame(height: detailsExpanded ? nil : 0)
                .clipped()
                .allowsHitTesting(detailsExpanded)
                .accessibilityHidden(!detailsExpanded)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if hasDetailsActions {
                logFooter
                    .opacity(packagedExit == nil ? 1 : 0)
                    .transition(.opacity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        if !detailsExpanded { resultActionHeight = $0 }
                    }
            }
        }
        .frame(
            height: detailsExpanded ? expandedHeight : min(resultContentHeight + (hasDetailsActions ? resultActionHeight : 0), maxHeight)
        )
        .overlay(alignment: .topTrailing) {
            if hasDetailsActions && detailsExpanded {
                detailsToggle
                    .opacity(packagedExit == nil ? 1 : 0)
                    .transition(.opacity)
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
            }
        }
        .cameraResultCard()
    }

    private var separateDetailsHeader: Bool { dynamicTypeSize.isAccessibilitySize || isKeyboardVisible }

    @ViewBuilder
    private var logFooter: some View {
        if detailsExpanded {
            logButton
        } else if !showsCompactLog {
            detailsToggle
        } else {
            let layout =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                detailsToggle
                    .frame(maxWidth: .infinity)
                logButton
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var logButton: some View {
        Button(action: logBarcode) { Text("Log").frame(maxWidth: .infinity).foregroundStyle(.white) }
            .buttonStyle(.glassProminent)
            .disabled(!canLogResult)
            .accessibilityIdentifier("camera-log")
    }

    private var detailsToggle: some View {
        Button {
            if detailsExpanded {
                KeyboardSupport.dismissFirstResponder()
                detailsExpanded = false
            } else {
                openDetails()
            }
        } label: {
            Text(detailsExpanded ? "Less" : compactDetailsTitle)
                .fixedSize(horizontal: true, vertical: false)
                .frame(maxWidth: detailsExpanded ? nil : .infinity)
        }
        .buttonStyle(.glass)
        .accessibilityLabel(detailsExpanded ? "Show less" : compactDetailsTitle)
        .accessibilityIdentifier("camera-details-toggle")
        .onGeometryChange(for: CGSize.self) {
            $0.size
        } action: {
            detailsButtonSize = $0
        }
    }

    private var displayedResult: FoodCameraResultPanel.Content {
        if let editor = detailsEditor {
            let amount = editor.previewLoggingAction.quantityMultiplier ?? editor.servingsAmount
            if case let .remoteFood(title, results, selected, _, _, logged) = result {
                return .remoteFood(title, results, selected, editor.previewDraft, servings: amount, logged: logged)
            }
            if case .label = result {
                return .label(editor.previewDraft, notes: [], missingNutrients: [], servings: amount, logged: false)
            }
            return .barcode(editor.previewDraft, servings: amount, logged: false)
        }
        if canLiveScan == false, case .hint = result {
            return .hint("Camera unavailable. Choose a photo of a barcode or label, or a meal.")
        }
        return result
    }

    private var hasDetailsActions: Bool {
        result.kind == .barcode || result.kind == .label || result.kind == .remoteFood
    }

    private var compactDetailsTitle: String {
        if case let .remoteFood(_, _, selected, _, _, _) = result, selected.nutritionPreview == nil { return "Add nutrition" }
        return result.kind == .label ? "Edit details" : "Details"
    }

    private var showsCompactLog: Bool {
        if detailsEditor != nil { return true }
        if case let .label(_, _, missing, _, _) = result { return missing.isEmpty }
        if case let .remoteFood(_, _, selected, draft, servings, _) = result {
            return selected.requiredReviewNutrients.isEmpty
                && draft.loggingAction(
                    initialDraft: draft,
                    quantityMode: .servings,
                    quantityAmount: servings
                ).canLog
        }
        return true
    }

    private var canLogResult: Bool {
        if hasInvalidTypedServings { return false }
        if let editor = detailsEditor { return editor.canSave }
        if case let .label(draft, _, _, amount, _) = result {
            return draft.loggingAction(initialDraft: labelInitialDraft ?? draft, quantityMode: .servings, quantityAmount: amount).canLog
        }
        if case let .remoteFood(_, _, selected, draft, amount, _) = result {
            return selected.requiredReviewNutrients.isEmpty
                && draft.loggingAction(
                    initialDraft: draft,
                    quantityMode: .servings,
                    quantityAmount: amount
                ).canLog
        }
        return true
    }

    private func stagedResultPanel(maxHeight: CGFloat, expandedHeight: CGFloat) -> some View {
        let panelColorScheme: ColorScheme
        switch result {
        case .meal:
            #if DEBUG
            panelColorScheme = UITestFixture.current?.cameraColorScheme == "dark" ? .dark : .light
            #else
            panelColorScheme = systemColorScheme
            #endif
        default:
            panelColorScheme = .dark
        }
        return resultPanel(maxHeight: maxHeight, expandedHeight: expandedHeight)
            .environment(\.colorScheme, panelColorScheme)
            .opacity(cameraCardVisible ? 1 : 0)
            .offset(y: cameraCardVisible || reduceMotion ? 0 : 56)
            .blur(radius: reduceMotion || cameraCardVisible ? 0 : 8)
            .allowsHitTesting(cameraCardVisible)
            .accessibilityHidden(!cameraCardVisible)
    }

    // Let initial measurements settle during the zoom before animating result-driven layout changes.
    private var layoutAnimation: Animation? { cameraCardVisible && !reduceMotion ? .smooth(duration: 0.3) : nil }

    private var resultContentAnimation: Animation? {
        guard cameraCardVisible else { return nil }
        if [.packagedSearch, .remoteFood, .meal].contains(result.kind) { return resultSelectionAnimation }
        return layoutAnimation
    }

    private var detailsExpansionAnimation: Animation? {
        result.kind == .meal && cameraCardVisible ? resultSelectionAnimation : layoutAnimation
    }

    private var fadeAnimation: Animation { cameraFade(reduceMotion: reduceMotion) }

    /// Only real results freeze the viewport; errors keep the shutter and photo menu usable.
    private var isResultFrozen: Bool {
        switch result.kind {
        case .barcode, .barcodeLogged, .label, .labelLogged, .remoteFood, .remoteFoodLogged, .meal, .packagedSearch: true
        case .message, .hint, .error: isProcessingPhoto || flow.phase == .askingMealPhotoConsent
        }
    }

    private var resultOverlay: some View {
        let title: LocalizedStringKey =
            switch result.kind {
            case _ where isProcessingPhoto: "Cancel"
            case .label, .meal: "Retake"
            case .error where mealSession != nil || result == .error(MealPhotoConsentSheet.declinedMessage): "Retake"
            default: "Scan again"
            }
        return Button {
            requestExit(.scanAgain)
        } label: {
            Label(title, systemImage: isProcessingPhoto ? "xmark" : "arrow.counterclockwise")
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        // Keep both strip actions separate at AX sizes; their accessible names stay unchanged.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
    }

    private func cameraViewport(bottomSafeAreaInset: CGFloat) -> some View {
        ZStack {
            Color(uiColor: .darkGray)

            preview
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .opacity(cameraRevealVisible ? 1 : 0)

            // Keep the captured still through a cold restart, until startScanning succeeds.
            Color.clear.overlay {
                if let still = flow.still {
                    Image(uiImage: still)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .clipped()
            .allowsHitTesting(false)
            .animation(fadeAnimation, value: flow.still != nil)

            Color.black.opacity(isResultFrozen ? 0.2 : 0)
                .allowsHitTesting(false)
                .animation(fadeAnimation, value: isResultFrozen)

            Color.clear.overlay {
                if isProcessingPhoto {
                    MealPhotoLoadingOverlay(isEstimating: flow.phase == .estimatingMeal).transition(.opacity)
                }
            }
            .animation(fadeAnimation, value: isProcessingPhoto)

            Color.clear.overlay(alignment: .top) {
                if hasActionableResult {
                    resultOverlay.padding(.top, 16)
                }
            }
            .animation(fadeAnimation, value: hasActionableResult)

            VStack {
                Spacer()
                cameraControls(bottomSafeAreaInset: bottomSafeAreaInset)
            }
            .opacity(cameraRevealVisible ? 1 : 0)
            .blur(radius: reduceMotion || cameraRevealVisible ? 0 : 8)
        }
        .frame(maxWidth: .infinity, minHeight: hidesCameraStrip ? 0 : 120, maxHeight: hidesCameraStrip ? 0 : .infinity)
        .layoutPriority(0)
        .clipShape(
            .rect(
                uniformBottomCorners: .concentric(minimum: 28),
                topLeadingCorner: .fixed(28),
                topTrailingCorner: .fixed(28)
            )
        )
        .padding(hidesCameraStrip ? 0 : 16)
        .opacity(hidesCameraStrip ? 0 : 1)
        .allowsHitTesting(!hidesCameraStrip)
        .accessibilityHidden(hidesCameraStrip)
        .accessibilityIdentifier("camera-viewport")
        .ignoresSafeArea(detailsExpanded ? .container : .all, edges: .bottom)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) {
                cameraRevealVisible = true
            }
        }
    }

    private var hidesCameraStrip: Bool { detailsExpanded && isKeyboardVisible }

    private enum CameraDetailsExit { case scanAgain, close }

    private func requestExit(_ exit: CameraDetailsExit) {
        if detailsEditor?.isDirty == true { pendingExit = exit } else if exit == .close { closeCamera() } else { resumeScanning() }
    }

    /// Runs once the system camera has finished closing, so the permission sheet never opens over it.
    private func finishStillCamera() {
        let image = stillCameraImage
        stillCameraImage = nil
        guard flow.phase != .dismissed else { return }
        if let image { send(.imagePicked(FoodCameraFlow.Photo(image))) } else { resumeScanning() }
    }

    private func closeCamera() {
        detailsEditor = nil
        detailsExpanded = false
        softenCameraForDismissal()
        dismiss()
    }

    private func revealCameraCard() {
        isCameraDismissalActive = false
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
            cameraCardVisible = true
        }
    }

    private func softenCameraForDismissal() {
        guard isCameraDismissalActive == false else { return }
        isCameraDismissalActive = true
        send(.sceneInactive)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            cameraCardVisible = false
            cameraRevealVisible = false
        }
    }

    private func restoreCameraAfterCancelledDismissal() {
        isCameraDismissalActive = false
        send(.sceneActive)
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
            cameraCardVisible = true
            cameraRevealVisible = true
        }
    }

    private func cameraControls(bottomSafeAreaInset: CGFloat) -> some View {
        HStack {
            Button {
                guard isCameraDismissalActive == false else { return }
                requestExit(.close)
            } label: {
                Label("Close camera", systemImage: "chevron.backward")
                    .labelStyle(.iconOnly)
                    .frame(width: Self.sideButtonDiameter, height: Self.sideButtonDiameter)
                    .glassEffect(.regular.interactive(), in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            Spacer()
            Button {
                isCameraOptionsExpanded = false
                captureLabel()
            } label: {
                Circle()
                    .fill(.white)
                    .frame(width: Self.shutterDiscDiameter, height: Self.shutterDiscDiameter)
                    .frame(width: Self.shutterDiameter, height: Self.shutterDiameter)
                    .glassEffect(.clear.interactive(), in: Circle())
                    .frame(width: Self.shutterHitDiameter, height: Self.shutterHitDiameter)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Photograph nutrition label")
            .disabled(flow.isBusy)
            .modifier(FrozenHidden(isHidden: isResultFrozen, reduceMotion: reduceMotion))
            Spacer()
            Color.clear
                .frame(width: 44, height: 44)
                .overlay(alignment: .bottom) {
                    GlassEffectContainer(spacing: 12) {
                        VStack(spacing: 8) {
                            if isCameraOptionsExpanded {
                                cameraOptionButton(
                                    id: "photo",
                                    systemImage: "photo",
                                    label: "Choose a Photo",
                                    disabled: flow.isBusy
                                ) {
                                    guard flow.isBusy == false else { return }
                                    isCameraOptionsExpanded = false
                                    send(.libraryOpened)
                                    #if DEBUG
                                    if let path = UITestFixture.current?.cameraImagePath,
                                        let image = UIImage(contentsOfFile: path)
                                    {
                                        send(.imagePicked(FoodCameraFlow.Photo(image)))
                                    } else {
                                        showingLibraryPicker = true
                                    }
                                    #else
                                    showingLibraryPicker = true
                                    #endif
                                }
                                cameraOptionButton(
                                    id: "torch",
                                    systemImage: flow.torchIsOn ? "bolt.fill" : "bolt.slash.fill",
                                    label: torch.isAvailable
                                        ? (flow.torchIsOn ? "Turn Flash Off" : "Turn Flash On")
                                        : "Flash Unavailable",
                                    disabled: torch.isAvailable == false || active == false
                                ) {
                                    send(.torchToggled)
                                }
                            }
                            Button {
                                isCameraOptionsExpanded.toggle()
                            } label: {
                                Image(systemName: isCameraOptionsExpanded ? "xmark" : "ellipsis")
                                    .font(.system(size: 18, weight: .semibold))
                                    .frame(width: Self.sideButtonDiameter, height: Self.sideButtonDiameter)
                                    .glassEffect(.regular.interactive(), in: Circle())
                                    .glassEffectID("toggle", in: optionsNamespace)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.white)
                            .accessibilityLabel(isCameraOptionsExpanded ? "Collapse camera options" : "More camera options")
                        }
                    }
                    .animation(reduceMotion ? nil : .smooth(duration: 0.28), value: isCameraOptionsExpanded)
                }
                .modifier(FrozenHidden(isHidden: isResultFrozen, reduceMotion: reduceMotion))
        }
        .onChange(of: isResultFrozen) { _, frozen in
            if frozen { isCameraOptionsExpanded = false }
        }
        .font(.system(size: 17, weight: .semibold))
        .foregroundStyle(canLiveScan ? .white : .primary)
        .disabled(isCameraDismissalActive)
        .padding(.horizontal, 24)
        .padding(.bottom, 12 + bottomSafeAreaInset)
    }

    private func cameraOptionButton(
        id: String,
        systemImage: String,
        label: String,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: Self.sideButtonDiameter, height: Self.sideButtonDiameter)
                .glassEffect(.regular.interactive(), in: Circle())
                .glassEffectID(id, in: optionsNamespace)
                .glassEffectTransition(.matchedGeometry)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .disabled(disabled)
        .accessibilityLabel(label)
    }

    /// Applies an event, then runs the effects it returns. Async work passes the request id it was started with so a stale result is dropped.
    func send(_ event: FoodCameraFlow.Event, request: FoodCameraFlow.RequestID? = nil) {
        for effect in flow.reduce(event, request: request) { run(effect) }
    }

    private func run(_ effect: FoodCameraFlow.Effect) {
        switch effect {
        case .startScanning:
            startScanner()
        case .stopScanning:
            barcodeCaptureTask?.cancel()
            barcodeCaptureTask = nil
            scannerController?.stopScanning()
        case .releaseScanner:
            run(.stopScanning)
            scannerController = nil
        case .torchOn:
            torch.set(on: true)
        case .torchOff:
            torch.set(on: false)
        case .cancelWork:
            barcodeCaptureTask?.cancel()
            barcodeCaptureTask = nil
            processingTask?.cancel()
            processingTask = nil
        case .discardMealSession:
            mealSession?.finish()
            mealSession = nil
        case let .lookup(barcode):
            startProcessing { await resolveBarcode(barcode, request: $0) }
        case let .scanImage(photo):
            startProcessing { await processImage(photo, request: $0) }
        case .capturePhoto:
            startProcessing { await capturePhoto(request: $0) }
        case let .readLabel(photo):
            startProcessing { await readLabel(photo, request: $0) }
        case let .estimateMeal(photo):
            guard canEstimateMeal else {
                send(
                    .mealEstimateUnavailable(
                        "Meal photo estimates need Pro or an available free scan. You can still enter foods manually.",
                        offersPaywall: true
                    ))
                return
            }
            // The only place a meal photo is sent from, so nothing leaves the device without permission.
            guard allowsMealPhotoEstimates else {
                send(.mealPhotoConsentNeeded(photo))
                return
            }
            startProcessing { await estimateMeal(photo, request: $0) }
        case .log(let servings):
            logBarcode(servings: servings)
        }
    }

    private struct MealPhotoConsentPrompt: Identifiable {
        let id: FoodCameraFlow.RequestID
    }

    private var mealPhotoConsentPrompt: Binding<MealPhotoConsentPrompt?> {
        Binding(
            get: { flow.mealPhotoConsentRequest.map(MealPhotoConsentPrompt.init) },
            set: { prompt in
                // SwiftUI writes nil when the sheet is swiped away. After an answer the flow has moved on and ignores it.
                if prompt == nil, let request = flow.mealPhotoConsentRequest { declineMealPhotoEstimate(request: request) }
            }
        )
    }

    private func allowMealPhotoEstimates(request: FoodCameraFlow.RequestID) {
        guard flow.mealPhotoConsentRequest == request else { return }
        allowsMealPhotoEstimates = true
        send(.mealPhotoConsentGiven, request: request)
    }

    private func declineMealPhotoEstimate(request: FoodCameraFlow.RequestID) {
        send(.mealEstimateUnavailable(MealPhotoConsentSheet.declinedMessage), request: request)
    }

    private var preview: some View {
        Group {
            if canLiveScan && flow.scanner != .released {
                FoodCameraPreview(
                    onReady: { controller in
                        guard flow.scanner != .released else {
                            controller.stopScanning()
                            return
                        }
                        scannerController = controller
                        if flow.scanner == .wanted { startScanner() }
                    },
                    onBarcode: { foundBarcode($0) }
                )
            } else {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    var canLiveScan: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var active: Bool {
        canLiveScan && scenePhase == .active && flow.isInactive == false
            && flow.phase == .scanning
    }

    /// A photo is being read or estimated; the frozen photo and its overlay are the only status, as for a meal.
    var isProcessingPhoto: Bool {
        flow.phase == .readingLabel || flow.phase == .estimatingMeal
    }

    /// Searches the product's own words first, then the text Vision reads off the photo, so a readable label never dead-ends.
    @MainActor
    private func showPackagedSearch(message: MealPhotoMessage, image: UIImage, request: FoodCameraFlow.RequestID) async {
        let productQueries = message.product.map(PackagedPhotoSearchQuery.candidates(for:)) ?? []
        var match = await firstPackagedMatches(for: productQueries)
        var exactQuery = productQueries.first
        if match == nil, !Task.isCancelled {
            let scanImage = SendableScanImage(value: image)
            let recognizedText = await Task.detached(priority: .userInitiated) {
                PackagedPhotoSearchQuery.recognizedText(in: scanImage.value)
            }.value
            let textQueries = PackagedPhotoSearchQuery.candidates(fromVisibleText: recognizedText).filter { !productQueries.contains($0) }
            exactQuery = exactQuery ?? textQueries.first
            match = await firstPackagedMatches(for: textQueries)
        }
        guard !Task.isCancelled, let match else {
            send(.mealEstimateUnavailable(message.text), request: request)
            return
        }
        let product = message.product
        let displayName = [product?.brand, product?.variant, product?.name]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let title =
            match.query == exactQuery
            ? (displayName.isEmpty ? "Looks like a packaged product" : "Looks like \(displayName)")
            : "Closest matches for \(displayName.isEmpty ? match.query : displayName)"
        send(.remoteResultsShown, request: request)
        send(.contentChanged(.packagedSearch(title, Array(match.results.prefix(3)))), request: request)
    }

    /// The first query that finds anything wins. A failed request ends the search: shorter queries would fail the same way.
    private func firstPackagedMatches(for queries: [String]) async -> (query: String, results: [RemoteSearchResult])? {
        for query in queries {
            guard !Task.isCancelled, let page = try? await FoodSearchClient().searchFoods(query: query) else { return nil }
            let results = PackagedSearchRanking.ranked(page.results)
            if !results.isEmpty { return (query, results) }
        }
        return nil
    }

    private var hasActionableResult: Bool {
        switch result {
        case .message, .hint:
            isProcessingPhoto
        case .packagedSearch, .remoteFood, .barcode, .label, .meal, .error:
            true
        }
    }

    @MainActor
    private func estimateMeal(_ photo: FoodCameraFlow.Photo, request: FoodCameraFlow.RequestID) async {
        guard !Task.isCancelled else { return }
        let session = MealPhotoSession()
        mealSession = session
        await session.scan(photo.full, matcher: MealPhotoMatcher(modelContext: modelContext)) {
            trialScansUsed = MealPhotoTrial.used(afterSuccessfulScan: trialScansUsed, hasPro: entitlements.hasPro)
        }
        guard !Task.isCancelled else { return }
        switch session.phase {
        case .estimating:
            break
        case .review:
            send(.mealEstimateFinished, request: request)
        case let .message(message) where message.isPackaged:
            await showPackagedSearch(message: message, image: photo.full, request: request)
        case let .message(message):
            send(.mealEstimateUnavailable(message.text), request: request)
        }
    }

    @ViewBuilder
    private func mealPickerContent(for target: MealPhotoPickerTarget) -> some View {
        let search = MealComponentFoodPickerScreen(excludedFoodIDs: []) { component in
            chooseMealFood(FoodDraft(foodItem: component.food, saveAsCustomFood: false), for: target)
        }
        let alternates = alternateDrafts(for: target)
        if alternates.isEmpty {
            search
        } else {
            MealPhotoAlternatesList(alternates: alternates) {
                chooseMealFood($0, for: target)
            } search: {
                search
            }
        }
    }

    private func alternateDrafts(for target: MealPhotoPickerTarget) -> [FoodDraft] {
        guard case let .replace(id) = target, let suggestion = mealSession?.items.first(where: { $0.id == id })?.suggestion else {
            return []
        }
        return MealPhotoMatcher(modelContext: modelContext).alternateDrafts(for: suggestion)
    }

    private func chooseMealFood(_ food: FoodDraft, for target: MealPhotoPickerTarget) {
        switch target {
        case let .replace(id):
            mealSession?.replaceFood(of: id, with: food)
        case .add:
            mealSession?.items.append(.added(food: food))
        }
    }

}

private func cameraFade(reduceMotion: Bool) -> Animation {
    reduceMotion ? .easeOut(duration: 0.15) : .smooth(duration: 0.3)
}

extension View {
    /// The glass card every camera result lives in. Results that follow the system appearance use an opaque grouped background instead, so text and inset rows stay legible over any photo.
    fileprivate func cameraResultCard(opaque: Bool = false) -> some View {
        background(opaque ? PlatformColors.cameraCardBackground : .clear, in: .rect(cornerRadius: 24))
            .clipShape(.rect(cornerRadius: 24))
            .accessibilityIdentifier("camera-result-card")
            .glassEffect(opaque ? .identity : .regular, in: .rect(cornerRadius: 24))
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .layoutPriority(2)
    }
}

/// Fades a control out with a small downward move; it stays out of hit testing and VoiceOver while hidden.
private struct FrozenHidden: ViewModifier {
    let isHidden: Bool
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityHidden(isHidden)
            .opacity(isHidden ? 0 : 1)
            .offset(y: isHidden && reduceMotion == false ? 8 : 0)
            .allowsHitTesting(!isHidden)
            .animation(cameraFade(reduceMotion: reduceMotion), value: isHidden)
    }
}

private struct CameraPresentationTransitionObserver: UIViewControllerRepresentable {
    let onPresentationFinished: () -> Void
    let onDismissalBegan: () -> Void
    let onDismissalCancelled: () -> Void

    func makeUIViewController(context: Context) -> TransitionObserverController {
        let controller = TransitionObserverController()
        update(controller)
        return controller
    }

    func updateUIViewController(_ controller: TransitionObserverController, context: Context) {
        update(controller)
    }

    private func update(_ controller: TransitionObserverController) {
        controller.onPresentationFinished = onPresentationFinished
        controller.onDismissalBegan = onDismissalBegan
        controller.onDismissalCancelled = onDismissalCancelled
    }

    final class TransitionObserverController: UIViewController {
        var onPresentationFinished: (() -> Void)?
        var onDismissalBegan: (() -> Void)?
        var onDismissalCancelled: (() -> Void)?

        private weak var presentationRoot: UIViewController?
        private var registeredPresentation = false
        private var trackingDismissal = false

        override func loadView() {
            let view = UIView(frame: .zero)
            view.isHidden = true
            view.isUserInteractionEnabled = false
            self.view = view
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)

            guard registeredPresentation == false,
                let modal = enclosingModal,
                modal.host.isBeingPresented,
                modal.presenter.presentedViewController === modal.host,
                let coordinator = modal.host.transitionCoordinator,
                coordinator.viewController(forKey: .from) === modal.presenter,
                coordinator.viewController(forKey: .to) === modal.host
            else { return }

            presentationRoot = modal.host
            registeredPresentation = true
            coordinator.animate(alongsideTransition: nil) { [weak self, weak host = modal.host, weak presenter = modal.presenter] context in
                guard let self, let host, let presenter,
                    self.presentationRoot === host,
                    context.viewController(forKey: .from) === presenter,
                    context.viewController(forKey: .to) === host
                else { return }

                guard context.isCancelled == false,
                    host.presentingViewController === presenter,
                    presenter.presentedViewController === host
                else {
                    self.registeredPresentation = false
                    self.presentationRoot = nil
                    return
                }

                self.onPresentationFinished?()
            }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            // Fallback when the presentation identity check missed; reveal is idempotent.
            if registeredPresentation == false { onPresentationFinished?() }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)

            guard trackingDismissal == false,
                let modal = enclosingModal,
                modal.host.isBeingDismissed,
                modal.host.presentingViewController === modal.presenter,
                modal.presenter.presentedViewController === modal.host,
                let coordinator = modal.host.transitionCoordinator,
                coordinator.viewController(forKey: .from) === modal.host,
                coordinator.viewController(forKey: .to) === modal.presenter
            else { return }

            trackingDismissal = true
            onDismissalBegan?()
            coordinator.animate(alongsideTransition: nil) { [weak self, weak host = modal.host, weak presenter = modal.presenter] context in
                guard let self, let host, let presenter,
                    context.viewController(forKey: .from) === host,
                    context.viewController(forKey: .to) === presenter
                else { return }

                self.trackingDismissal = false
                if context.isCancelled,
                    host.presentingViewController === presenter,
                    presenter.presentedViewController === host
                {
                    self.onDismissalCancelled?()
                } else {
                    self.registeredPresentation = false
                    self.presentationRoot = nil
                }
            }
        }

        private var enclosingModal: (host: UIViewController, presenter: UIViewController)? {
            var candidate = parent
            while let host = candidate {
                if let presenter = host.presentingViewController,
                    presenter.presentedViewController === host
                {
                    return (host, presenter)
                }
                candidate = host.parent
            }
            return nil
        }
    }
}

enum FoodCameraRoute: Identifiable, Hashable {
    case manual
    case search
    var id: String {
        switch self {
        case .manual: "manual"
        case .search: "search"
        }
    }
}
#else
import SwiftUI

struct FoodCameraSheet: View {
    static let zoomTransitionID = "food-camera"

    let loggingDay: CalendarDay?
    let onFoodLogged: () -> Void

    var body: some View {
        ContentUnavailableView("Camera unavailable", systemImage: "camera")
    }
}
#endif
