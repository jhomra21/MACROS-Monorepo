# MACROS cleanup audit, 2026-12-07

**Scope:** Read-only cleanup audit on `origin/main` at `8c77689a`; this commit changes only this report. No production code, tests, manifests, generated Convex instruction blocks, assets, release branches, archive, App Store Connect, or TestFlight state was changed. Audit branch: `chore/cleanup-audit`.

## Applied

On `chore/cleanup-batches`, Batch A removed all listed unused declarations and its three test helpers; Periphery confirmed the preview ignore was superfluous. Batch C merged the Post/Square preview checks. The camera UI test now performs one focus/type/scroll path in expanded details, and the food-image test waits for the logged brand row; both retained their behavior checks. Batch E removed `slides-to-reel.ts`. Batch F updated the plan summary to the current source version/build. No requested deletion was skipped. Codable/wire fields, App Intents metadata, SwiftUI state, and the remote-client sharing protocol method remain intact.

Validation to date: Batch A and the post-rewrite full unit runs each passed 391/391; ShareScreenUITests passed 16/16; the rewritten camera test passed three consecutive times (39.2s, 36.7s, 33.9s), and the food-image test passed three times (35.6s, 33.9s, 32.4s). Both rewritten UI classes passed 7/7 together. `make lint-js` reported `Found 0 warnings and 0 errors`. Periphery findings fell from 73 to 51, with `unused` from 29 to 8, 43 `assignOnlyProperty` reports remain, and the superfluous-ignore count is now zero. Final full-suite results are recorded in the completion summary.

## Summary

- Native Swift: 256 app Swift files, 36,447 LOC. XCTest: 41 files, 8,827 LOC. Discovered 391 unit-test methods and 37 UI-test methods.
- Owner-supplied App Store context: MACROS 1.2 is 14.1 MB, already much smaller than the listed competitors. Exported MACROS 1.3 build 55 archive: 5.7 MB compressed / 14.7 MB uncompressed for iPhone variants. The Xcode report is not a byte-for-byte App Store receipt comparison.
- Unit run: 391/391 passed, no skips, 74.1s result-bundle wall time (16.1s test execution). UI run: 35/37 passed, 2 failures, no skips; 845.9s XCTest execution / 1,016.6s xcodebuild elapsed.
- Periphery with `.periphery.yml` and an explicit iOS Simulator destination: 73 findings (29 `unused`, 43 `assignOnlyProperty`, 1 superfluous ignore). Many are Codable/AppIntents/SwiftUI/test-only cases, not deletion proof.
- Knip ran against all JS/TS packages. Dynamic-entry, package-script, CI-invoked and manually documented files were reported as unused; these are leads, not deletion decisions. One unreferenced Remotion helper is a bounded tooling candidate.
- One asset catalog exists (`cal-macro-tracker/Assets.xcassets`, AppIcon and AccentColor). No unused image set, duplicate raster asset, font, model, test/debug resource or framework waste was verified. No JS/TS files changed.

## Evidence and method

Ignored raw outputs are in `build/evidence/2026-12-07-cleanup-audit/`: archive export log and App Thinning Size Report, app bundle listings, Periphery JSON/log, Knip output by package, source/test inventories, and XCTest logs/result bundles. The inspected archive was `~/Library/Developer/Xcode/Archives/2026-12-06/MACROS-1.3-build55.xcarchive`. `xcodebuild -exportArchive` used `method=development` and `thinning=<thin-for-all-variants>`; export succeeded without upload. Xcode 27.0 (27A266a) warned that `development` is deprecated but completed.

Tests ran serially on the existing iPhone 17e simulator `F976E800-DA1F-4F20-B755-DFD964E33975`, using the audit-owned `/tmp/macros-sim-locks/<UDID>` lock. The already-claimed iPhone 17 lock was left untouched. The audit shut down the 17e and released only its own lock after the runs.

## App size

| Bundle item | Uncompressed | IPA-compressed | Evidence / interpretation |
|---|---:|---:|---|
| App executable | 12,070,336 B | 5,110,867 B | Largest item; expected native code. |
| `common_foods.json` | 1,748,081 B | 192,790 B | Offline food seed; product data, not stale baggage. |
| `PlugIns/CalMacroWidget.appex/CalMacroWidget` | 730,048 B | 257,356 B | Required widget extension. |
| `Assets.car` | 120,376 B | 99,095 B | Catalog is small; includes iOS/macOS icon variants. |
| App + widget + metadata | — | **5.7 MB** | Xcode iPhone-variant report; **14.7 MB uncompressed**. |

Largest `.app` entries by uncompressed size: executable 12,070,336 B; `common_foods.json` 1,748,081 B; widget executable 730,048 B; `Assets.car` 120,376 B; app provisioning profile 13,262 B; widget provisioning profile 12,851 B; iPad icon 9,473 B; iPhone icon 7,613 B; `Info.plist` 7,529 B; app `CodeResources` 5,505 B; widget App Intents metadata 3,265 B; widget `CodeResources` 2,782 B; privacy manifest 2,757 B; food manifest 2,531 B; widget `Info.plist` 935 B.

No large fonts, ML models, tests, preview fixtures, debug fixture dataset, or duplicate large image assets appear in the export. `common_foods.json` is the only sizable data resource and supports offline-first logging. Provisioning profiles and the widget extension are standard packaging, not obvious waste.

## Swift dead-code triage

| Item / path | Evidence | Category | Risk | Proposed action | Estimated LOC removed |
|---|---|---|---|---|---:|
| `Date.calendarDay`, `Data/Models/CalendarDay.swift:169` | Periphery `unused`; exact search found only its declaration. | Unused extension | Low | Delete, Batch A | 3 |
| `MealSearchQuery.isEmpty`, `Data/Models/Meal.swift:61` | Periphery `unused`; no query-property call site. | Unused convenience | Low | Delete, Batch A | 1 |
| `LogEntryRepository.saveEdits(entry:draft:quantityMode:quantityAmount:operation:)`, `Data/Services/LogEntryRepositoryFoodLogging.swift:5` | Periphery `unused`; it only delegates to the `action:` overload, which the editor uses. | Dead convenience overload | Low | Delete, Batch A | ~8 |
| `WeightRepository.entries(in:)`, `latest()`, `Data/Services/WeightRepository.swift:8,49` | Periphery `unused`; weight screens/analytics use other query paths. | Unused repository methods | Low | Delete after final call-site check, Batch A | ~15 |
| `InsightsAnalytics.loggingConsistency(in:)`, `average(_:)`, `Features/Insights/InsightsAnalytics.swift:294,329` | Periphery `unused`; no app/test caller. Current summary path uses `averageLoggedValue` and nutrient-specific calculations. | Superseded analytics helpers | Low | Delete, Batch A | ~10 |
| `InsightsGoalAdherence.rate`, `Features/Insights/InsightsAnalytics.swift:228` | Periphery `unused`; exact property has no app/test reader. | Unused derived property | Low | Delete, Batch A | ~3 |
| `SharingRecognitionPayload.stableHash`, `Features/Sharing/SharingRecognition.swift:75` | Periphery `unused`; exact symbol search found no caller in app or tests. `SharingFoodPayloadTests` checks a different type’s `stableHash`. | Unused computed property | Low | Delete after final call-site check, Batch A | ~4 |
| `insightsPercentText`, `Features/Insights/InsightsChartComponents.swift:212` | Periphery `unused`; no source/test use. | Unused formatter | Low | Delete, Batch A | ~5 |
| `perServingNutritionPreview(from:)`, `makeManualReviewDraft(from:source:)`, `Features/Scan/Barcode/BarcodeLookupMapper.swift:41,46` | Periphery `unused`; no app/test references; current barcode review derives drafts through `makeDraft`. | Unused mapper APIs | Medium | Recheck callers; remove only if still unreferenced, Batch A | ~15 |
| `SharingScreen.revokeInvite(_:)`, `Features/Sharing/SharingScreen.swift:345` | Periphery `unused`; destructive dialog calls `revokeInviteAndClear` directly. | Dead duplicate wrapper | Low | Delete, Batch A | ~10 |
| `SharingSyncService.setOutgoingSharing(to:enabled:ownerDay:)`, `Features/Sharing/SharingSyncService.swift:505` | Periphery `unused`; no service call site. A same-named remote-client protocol method is used and must stay. | Potential stale service API, not remote operation | Medium | Confirm service call graph; remove only this method, Batch A | ~10 |
| `MealPhotoScanScreen.dynamicTypeSize`, `Features/MealPhoto/MealPhotoScanScreen.swift:19` | Periphery `unused`; grep finds declaration only. | Unused environment read | Low | Delete, Batch A | 1 |
| `InsightsAnalyticsTests.point`, `LogEntryQueryTests.finalDayComponents`, `SharingRecognitionTests.best` | Periphery marks three test-only declarations/parameter unused; no caller. | Dead test support | Low | Remove, Batch A | ~10 |
| `SharedWidgetQuery.includeFoods`, `path`, `format` and other DTO fields | Synthesized `Encodable` serializes exact Convex wire keys; request JSON-encodes these at `SharedPersonWidgetClient.swift:134-136`. | Codable/wire-format false positives | High | Keep; deleting changes network contract | 0 |
| `SharedPersonIntent.description`, `SharedPersonWidgetIntent.swift:39` | App Intents framework metadata lookup is invisible to Periphery. | Framework false positive | High | Keep | 0 |
| SwiftUI binding/environment state (`InsightsScreen.isPresentingWeightTrendsPro`, AddFood `errorMessage`, Settings `paywallContext`, Onboarding `profile`) | Values flow through projected bindings, environment or framework lifecycle. | SwiftUI false positives | High | Keep | 0 |
| Settings `sharingSyncService`, `modelContext`, `isSharingDeviceEnabled`, `Features/Settings/SettingsScreen.swift:9-13` | Unlike `paywallContext` (used through `$paywallContext`), these three properties have no read or projected-value use in this view; extracted sections own their dependencies. | Unused environment/storage properties | Low | Delete the three properties, Batch A; retain `paywallContext` | ~3 |
| Remaining 43 `assignOnlyProperty` hits | Grouped in raw JSON by file: widget client, CommonFoodSeedLoader, MealRepository, FoodSearch request/session, Insights, MealPhoto session, OpenFoodFacts response, support request, sharing auth/remote/sync DTOs, streak fingerprint, widget cache, app entitlements. Mostly Codable fields, payloads, equality inputs or request data. | Synthesized/serialization reads not visible to static analysis | Medium–high | Keep absent field-specific proof | 0 |
| Preview-factory ignore comment | Periphery reports a superfluous ignore command, not dead code. | Tooling annotation | Low | Inspect/remove only stale directive; keep factory | 0–1 |

The 73 Periphery rows are not 73 removals. The 29 `unused` entries are accounted for above, including framework and test-only false positives. No wholly unreferenced Swift source file was established.

### Superseded patterns checked

The unreferenced `LogEntryRepository.saveEdits(entry:draft:...)` convenience wrapper is superseded by the action-based `saveEdits(entry:action:...)` path used by `EditLogEntryScreen`; the current API makes the immutable `FoodDraftLoggingAction` explicit. The unused `InsightsAnalytics.average(_:)` and `loggingConsistency(in:)` are superseded by current logged-day/nutrient-specific summary helpers. Otherwise the active native code follows the Swift guide’s SwiftUI-owned state and async/await patterns; no broad architecture migration is warranted as cleanup.

## XCTest inventory and triage

The table below is generated from the full result bundles; time is the sum of leaf test durations, excluding simulator/build overhead. Unit classes total 391 passed tests; UI classes total 35 passed and 2 failed of 37.

| Test file / class | Count | Runtime | Result |
|---|---:|---:|---|
| `cal-macro-trackerTests/AppDayContextTests.swift` | 8 | 0.01s | Passed |
| `cal-macro-trackerTests/BackupRoundTripTests.swift` | 17 | 1.12s | Passed |
| `cal-macro-trackerTests/BarcodeImageScannerTests.swift` | 3 | 0.17s | Passed |
| `cal-macro-trackerTests/BodyProfileDraftTests.swift` | 10 | 0.01s | Passed |
| `cal-macro-trackerTests/CameraCardLayoutTests.swift` | 1 | 4.71s | Passed |
| `cal-macro-trackerTests/CommonFoodSeedLoaderTests.swift` | 6 | 0.08s | Passed |
| `cal-macro-trackerTests/FoodBrandDisplayTests.swift` | 3 | 0.00s | Passed |
| `cal-macro-trackerTests/FoodCameraFlowTests.swift` | 33 | 0.01s | Passed |
| `cal-macro-trackerTests/FoodImageTests.swift` | 23 | 0.49s | Passed |
| `cal-macro-trackerTests/FoodItemLocalSearchTests.swift` | 12 | 0.05s | Passed |
| `cal-macro-trackerTests/FoodLogEditorStateTests.swift` | 10 | 0.01s | Passed |
| `cal-macro-trackerTests/GoalCalculatorTests.swift` | 10 | 0.00s | Passed |
| `cal-macro-trackerTests/HealthSynchronizationTests.swift` | 9 | 0.02s | Passed |
| `cal-macro-trackerTests/InsightsAnalyticsTests.swift` | 27 | 0.02s | Passed |
| `cal-macro-trackerTests/LocalConfidenceTests.swift` | 7 | 1.06s | Passed |
| `cal-macro-trackerTests/LogEntryQueryTests.swift` | 3 | 0.03s | Passed |
| `cal-macro-trackerTests/LoggingStreakSummaryTests.swift` | 22 | 0.01s | Passed |
| `cal-macro-trackerTests/MealPhotoTests.swift` | 18 | 0.02s | Passed |
| `cal-macro-trackerTests/MealSchemaMigrationTests.swift` | 1 | 1.65s | Passed |
| `cal-macro-trackerTests/ProEntitlementTests.swift` | 18 | 0.03s | Passed |
| `cal-macro-trackerTests/PurchaseStoreStoreKitTests.swift` | 24 | 5.23s | Passed |
| `cal-macro-trackerTests/ReminderConfigurationTests.swift` | 5 | 0.00s | Passed |
| `cal-macro-trackerTests/ReminderSchedulerTests.swift` | 3 | 0.00s | Passed |
| `cal-macro-trackerTests/ReviewPromptEligibilityTests.swift` | 3 | 0.00s | Passed |
| `cal-macro-trackerTests/SharedPersonWidgetTests.swift` | 4 | 0.07s | Passed |
| `cal-macro-trackerTests/SharedStoreMigrationTests.swift` | 5 | 0.09s | Passed |
| `cal-macro-trackerTests/SharingFoodPayloadTests.swift` | 13 | 0.05s | Passed |
| `cal-macro-trackerTests/SharingRecognitionTests.swift` | 18 | 0.02s | Passed |
| `cal-macro-trackerTests/SharingReliabilityTests.swift` | 47 | 1.04s | Passed |
| `cal-macro-trackerTests/SupportRequestClientTests.swift` | 2 | 0.00s | Passed |
| `cal-macro-trackerTests/UnifiedFoodSearchParityTests.swift` | 5 | 0.01s | Passed |
| `cal-macro-trackerTests/WeightAnalyticsTests.swift` | 8 | 0.00s | Passed |
| `cal-macro-trackerTests/WeightUnitTests.swift` | 3 | 0.00s | Passed |
| `cal-macro-trackerTests/WidgetAppearanceStorageTests.swift` | 7 | 0.01s | Passed |
| `cal-macro-trackerTests/WidgetBackgroundPhotoImportTests.swift` | 3 | 0.02s | Passed |
| `cal-macro-trackerUITests/CameraDetailsPerformanceUITests.swift` | 1 | 120.00s | Failed: time allowance exceeded |
| `cal-macro-trackerUITests/FoodImagesUITests.swift` | 3 | 52.85s | Failed: formatted-brand assertion |
| `cal-macro-trackerUITests/MealPhotoUITests.swift` | 9 | 222.41s | Passed |
| `cal-macro-trackerUITests/ProPaywallUITests.swift` | 3 | 61.63s | Passed |
| `cal-macro-trackerUITests/ShareScreenUITests.swift` | 17 | 405.24s | Passed |
| `cal-macro-trackerUITests/SharingRecognitionUITests.swift` | 4 | 103.75s | Passed |

### Rewrite or merge candidates

| Test | Evidence | Recommendation | Risk / estimated removal |
|---|---|---|---|
| `CameraDetailsPerformanceUITests.testFocusTypeAndScrollInExpandedDetails` | Full UI run exceeded two minutes; source performs five UI-measured iterations and repeated scroll/focus/type. | Rewrite as a short focus/type/scroll E2E plus separately bounded performance measurement. Preserve the editor invariant. | Medium; 0 tests deleted, ~0 LOC net. |
| `FoodImagesUITests.testSearchShowsPhotosAndPlaceholdersThenLoggedPhotoSurvivesOffline` | Full UI run failed “Logged food should display its formatted brand” after 19s. | Rewrite with stable local fixture data; assert photo caching/offline persistence separately from brand formatting. Do not delete this offline product path. | Medium; 0 tests deleted, ~0 LOC net. |
| `PurchaseStoreStoreKitTests.testIntroEligibilityAfterPriorSubscription` | Owner identified intro eligibility as flaky. Full suite passed, but that does not prove repeatability. | Isolate in fresh StoreKit test state/process; keep eligibility rule. | Medium; 0 tests deleted, ~0 LOC net. |
| `ShareScreenUITests.testPreviewTracksPost` + `testPreviewTracksSquare` | Same helper and assertions; cases differ only by selected size. | Merge into one parameterized case preserving both size assertions. | Low; 1 UI test / ~8 LOC removed. |
| `ProPaywallUITests.testSettingsPaywallScreenshot` | Settings route is unique, but plan/CTA/legal assertions duplicate `testPaywallFitsWithoutScrolling`; screenshot is conditional on `MACROS_EVIDENCE_DIR`. | Keep route coverage; optionally consolidate repeated assertions. It is not snapshot-only. | Low; 0 tests removed. |

No tests were identified as only “renders without crashing”, class-name checks, call-count-only checks, or snapshot-only checks. Most native unit tests cover state transitions, persisted-data compatibility, deterministic nutrition math, review fallbacks, offline behavior or migrations. No whole test class is a safe deletion candidate. The method-by-method appendix below names the bug/behavior each remaining test guards.

## JS/TS and tooling triage

| Item / path | Evidence | Category | Risk | Proposed action | Estimated LOC removed |
|---|---|---|---|---|---:|
| `tools/media/trailer/scripts/slides-to-reel.ts` | Knip reports unused; 130 LOC; absent from package scripts and repository/doc references. Other render paths have explicit scripts. | Orphan script candidate | Medium | Delete only after owner confirms no external/manual consumer, Batch E | 130 |
| `tools/marketing/studio-extract.js` | Knip reports unused, but TikTok README directs using it via browser `preview_evaluate`. | Manually loaded helper false positive | High | Keep | 0 |
| `docs/app-store/creative-assets/{previews,render}.mjs`, `screenshots-v2/render.mjs` | Knip reports unused; README documents the first two commands. No safe path audit proves v2 renderer is dead. | Manual/documented tooling | Medium | Keep; separately reconcile v2 renderer | 0 |
| `tools/oxlint/anti-slop/**` (35 files) | Knip misses dynamic plugin wiring; the root Oxlint configuration loads these modules and repository instructions require preserving vendored rules/provenance. | Dynamic config/vendor false positive | High | Keep | 0 |
| `tools/runtime-qa/usda-budget-failing-worker.mjs` | Knip reports unused; runtime-e2e imports it by path. | Dynamic test fixture false positive | High | Keep | 0 |
| `web/scripts/frame-screenshots.ts`, `web/src/worker.test.ts` | Knip reports unused; docs reference both, and CI runs `bun test src/worker.test.ts`. | Script/test-runner false positive | High | Keep | 0 |
| `worker/usda-proxy/scripts/{generateGenericFoods,printGenericMatches}.ts` | Knip reports unused; runtime-QA README documents both commands and generated data names the generator. | Manual data-pipeline tooling | High | Keep | 0 |
| `worker/usda-proxy/tests/*.test.ts` (11 files) | Knip reports unused because the package lacks a test script; validation routes proxy runtime coverage through `tools/runtime-qa`, while history records direct use. Several files are substantial. | Possibly unregistered/duplicated tests; coverage ownership unclear | High | Keep out of delete batches; map unique coverage before deciding | 0 |
| `tools/food-db/src/fndds.ts:downloadPageUrl`, web/worker/Remotion exports and dependency notices | `downloadPageUrl` is referenced internally. Most flagged packages provide command binaries, dynamic entrypoints/config modules or framework interfaces. Knip also calls `sharp` unlisted, which is not a dead-dependency result. | Static-analysis limitations / possible metadata issue | Medium | No deletion from Knip output alone | 0 |

Knip ran in `convex-backend`, `docs/app-store`, `tools/food-db`, `tools/marketing`, `tools/media/trailer`, `tools/oxlint`, `tools/runtime-qa`, `web`, `worker/auth`, `worker/support` and `worker/usda-proxy`. No JS/TS package tests or lint were run because no JS/TS files changed.

## Assets, flags, comments and documentation

| Item / path | Evidence | Category | Risk | Proposed action | Estimated LOC removed |
|---|---|---|---|---|---:|
| `cal-macro-tracker/Assets.xcassets` | One AppIcon set (iOS/macOS variants) and AccentColor; compiled catalog is 120 KB. No-literal-reference hits are system asset names. | No verified unused assets | Low | Keep | 0 |
| `AppStorageKeys.isFoodSuggestionsEnabled` and UI-test/debug flags | Food Suggestions is used in AddFood and Settings and restored by backup. `MACROS_UI_FIXTURE` is used by the DEBUG fixture; save-failure hooks, demo seeder, mock clients and developer settings have dev/test call sites. | Active controls | High | Keep | 0 |
| TODO/FIXME/HACK and commented-out Swift code | No actual markers or code-like commented-out blocks found in owned Swift/TS; literal dataset/TLD strings excluded. No aged TODO identified. | No candidate | — | None | 0 |
| `docs/plans/README.md:3` | Header says “Status as of 2026-11-05” and source version 1.0/build 33; inspected archive is 1.3/build 55. | Stale plan summary | Low | Update date/version note, Batch F; preserve historical trackers | ~2 prose LOC |
| `docs/development/setup.md` / simulator runbook | Setup says Xcode 26+ (compatible); runbook documents current Xcode 27 and labels dated measurements historical. | No contradiction verified | Low | Keep | 0 |

No asset catalog entry or font is proposed for deletion. No duplicate asset bytes or test/debug fixture in the app bundle was found.

## Proposed independent cleanup batches

These were proposals at audit time; subsequent application is recorded above. For each code batch, keep the diff isolated and run the stated checks. High-risk items are excluded.

| Batch | Scope | Estimated reduction | Verification |
|---|---|---:|---|
| **A — confirmed unused Swift** | Remove only low-risk unreferenced declarations/test helpers. Leave Codable/App Intents/SwiftUI state, `stableHash` and uncertain service APIs until proven safe. | ~65–75 Swift LOC; 0 test cases | `make quality-build`, full unit XCTest, `make quality-format-check`; inspect app/widget membership. |
| **B — low-value unit tests** | No deletion batch justified. Rewrite StoreKit intro-eligibility separately. | 0 tests / 0 LOC deleted | Targeted StoreKit class then full unit suite in isolated StoreKit state. |
| **C — UI duplicates** | Merge Post/Square preview checks. Rewrite the two failing UI tests separately, not as deletion. | 1 UI test / ~8 LOC | Full UI suite on locked simulator; inspect export/offline evidence. |
| **D — unused assets** | None; no unused/duplicate asset proven. | 0 | No change. |
| **E — tooling** | Remove `slides-to-reel.ts` only after confirming no external/manual consumer. Do not delete Knip false positives or USDA tests. | 130 TS LOC | Trailer frozen install/check and render smoke; `make lint-js`; verify no lockfile change. |
| **F — docs** | Correct the date/version note in `docs/plans/README.md`; preserve archived history/open obligations. | ~2 prose LOC | Markdown link check with `--base origin/main`, `git diff --check`, manual status review. |

Deleting internal unused helpers is low risk but still needs build/tests. Changes to network/persistence/App Intents contracts, feature behavior, or unique invariant coverage are high risk and excluded.

## Validation limits and unresolved

- Archive thinning size succeeded; this is not an App Store Connect receipt measurement.
- Unit run passed. UI run failed on camera performance timeout and food-image formatted-brand assertion. UI result also reports invalid frame dimensions (negative/non-finite); this audit did not diagnose them.
- The UI `.xcresult` summary and per-file tree report 37 tests with 2 failures, and the `Failing tests` section names both. The xcodebuild text footer instead says 36 executed / 1 failure. This internal summary/footer discrepancy is unresolved; the report uses the result bundle because it records both failed test identifiers.
- Intro-offer eligibility is marked flaky per owner instruction; aggregate suite pass does not establish repeatability.
- Knip findings include false positives; no service package tests or `make lint-js` were run because no JS/TS changed.
- First Periphery invocation selected macOS and failed on UIKit; rerun with explicit simulator destination succeeded and produced reviewed JSON.

## Per-test behavioral inventory

### `cal-macro-trackerTests`
**AppDayContextTests.swift**
- `testDayIntervalAndAdvanceAcrossLocalDSTDates` — guards against regressions in day interval and advance across local dst dates behavior.
- `testExplicitCalendarTimeZoneIsPreservedInDayInterval` — guards against regressions in explicit calendar time zone is preserved in day interval behavior.
- `testHistoricalDayTitlesUseCapturedCalendarAndLocale` — guards against regressions in historical day titles use captured calendar and locale behavior.
- `testExplicitDSTIntervalsAre23And25Hours` — guards against regressions in explicit dst intervals are23 and25 hours behavior.
- `testCurrentCalendarAndTimezoneChangeEquality` — guards against regressions in current calendar and timezone change equality behavior.
- `testRefreshUpdatesTodayFromControlledDate` — guards against regressions in refresh updates today from controlled date behavior.
- `testEffectiveTimezoneRefreshUpdatesTodayWithoutChangingHost` — guards against regressions in effective timezone refresh updates today without changing host behavior.
- `testDaySelectionTracksTodayOnlyUntilHistoricalDayIsSelected` — guards against regressions in day selection tracks today only until historical day is selected behavior.

**BackupRoundTripTests.swift**
- `testRoundTripDecodedContentMatchesAfterImportAndReexport` — guards against regressions in round trip decoded content matches after import and reexport behavior.
- `testRejectsUnknownVersion` — guards against regressions in rejects unknown version behavior.
- `testOldBackupWithoutWeightUnitRestoresLegacyImperialPreference` — guards against regressions in old backup without weight unit restores legacy imperial preference behavior.
- `testNewBackupRestoresWeightUnitSeparatelyFromHeight` — guards against regressions in new backup restores weight unit separately from height behavior.
- `testRejectsCorruptJSON` — guards against regressions in rejects corrupt json behavior.
- `testRejectsNegativeNutrition` — guards against regressions in rejects negative nutrition behavior.
- `testMergeSkipsExistingIDsAndKeepsExistingValues` — guards against regressions in merge skips existing i ds and keeps existing values behavior.
- `testReplaceDeletesNonCommonDataAndKeepsCommonFoods` — guards against regressions in replace deletes non common data and keeps common foods behavior.
- `testMissingFoodReferenceImportsLogAsSnapshotOnly` — guards against regressions in missing food reference imports log as snapshot only behavior.
- `testCSVEscapesCommasQuotesAndNewlinesInFoodNames` — guards against regressions in csv escapes commas quotes and newlines in food names behavior.
- `testExportOrderingIsDeterministicApartFromExportedAt` — guards against regressions in export ordering is deterministic apart from exported at behavior.
- `testLateValidationFailureLeavesReplaceStoreUntouched` — guards against regressions in late validation failure leaves replace store untouched behavior.
- `testInvalidProfileLeavesReplaceStoreUntouched` — guards against regressions in invalid profile leaves replace store untouched behavior.
- `testInvalidReminderHourLeavesReplaceStoreUntouched` — guards against regressions in invalid reminder hour leaves replace store untouched behavior.
- `testInvalidRingHexLeavesReplaceStoreUntouched` — guards against regressions in invalid ring hex leaves replace store untouched behavior.
- `testRejectsInvalidProfileBoundsReminderSlotsAndDates` — guards against regressions in rejects invalid profile bounds reminder slots and dates behavior.
- `testBundledReferencesRemapAcrossContainers` — guards against regressions in bundled references remap across containers behavior.

**BarcodeImageScannerTests.swift**
- `testRecognizesRealEAN13Fixture` — guards against regressions in recognizes real ean13 fixture behavior.
- `testZeroEAN13FixtureDoesNotResolveToRealProductCode` — guards against regressions in zero ean13 fixture does not resolve to real product code behavior.
- `testImageWithoutBarcodeThrowsNoBarcodeFound` — guards against regressions in image without barcode throws no barcode found behavior.

**BodyProfileDraftTests.swift**
- `testLosePacesMapToNegativeOffsetsInsideCalculatorRange` — guards against regressions in lose paces map to negative offsets inside calculator range behavior.
- `testGainPacesStayWithinOffsetCeilingAndRoundTrip` — guards against regressions in gain paces stay within offset ceiling and round trip behavior.
- `testWeeklyPaceLabelsShowTrueValuesInKilogramsAndPounds` — guards against regressions in weekly pace labels show true values in kilograms and pounds behavior.
- `testSavedLoseProfileRestoresDirectionPaceAndOffset` — guards against regressions in saved lose profile restores direction pace and offset behavior.
- `testEveryLosePaceAndSupportedGainPaceIsAcceptedByCalculator` — guards against regressions in every lose pace and supported gain pace is accepted by calculator behavior.
- `testNumericFieldsParseThroughNumericTextIncludingFractionalInches` — guards against regressions in numeric fields parse through numeric text including fractional inches behavior.
- `testUnitToggleKeepsCanonicalMetricValuesAndRoundsOnlyForDisplay` — guards against regressions in unit toggle keeps canonical metric values and rounds only for display behavior.
- `testImperialInputStoresFullPrecisionMetricValues` — guards against regressions in imperial input stores full precision metric values behavior.
- `testWeightUnitIsIndependentOfHeightAndKeepsCanonicalWeight` — guards against regressions in weight unit is independent of height and keeps canonical weight behavior.
- `testManualSaveUpdatesSingleActiveBodyProfileAndKeepsPreset` — guards against regressions in manual save updates single active body profile and keeps preset behavior.

**CameraCardLayoutTests.swift**
- `testServingChangesKeepBarcodeAndLabelCardHeight` — guards against regressions in serving changes keep barcode and label card height behavior.

**CommonFoodSeedLoaderTests.swift**
- `testReconcileRenamesFoodInPlaceBySourceIdentifier` — guards against regressions in reconcile renames food in place by source identifier behavior.
- `testReconcileDeletesUnreferencedStaleFoodsAndKeepsReferencedOnes` — guards against regressions in reconcile deletes unreferenced stale foods and keeps referenced ones behavior.
- `testReconcileBackfillsSourceIdentifierWhenMatchingExistingFoodByName` — guards against regressions in reconcile backfills source identifier when matching existing food by name behavior.
- `testReconcileBackfillsRenamedFoodByItsFNDDSDescriptionAlias` — guards against regressions in reconcile backfills renamed food by its fndds description alias behavior.
- `testReconcileClaimsStoredFoodOnlyOnceAcrossDescriptionAndNameMatches` — guards against regressions in reconcile claims stored food only once across description and name matches behavior.
- `testReconcileBackfillsSameNameFoodDeterministically` — guards against regressions in reconcile backfills same name food deterministically behavior.

**FoodBrandDisplayTests.swift**
- `testRemovesLeadingLanguageTagsAndFormatsMultipleBrands` — guards against regressions in removes leading language tags and formats multiple brands behavior.
- `testPreservesExistingCasingAndCanonicalizesKnownChains` — guards against regressions in preserves existing casing and canonicalizes known chains behavior.
- `testDropsEmptyValuesAndDoesNotRewriteStoredInput` — guards against regressions in drops empty values and does not rewrite stored input behavior.

**FoodCameraFlowTests.swift**
- `testRecoveryDraftOpeningAllowsOneLogThenScanAgain` — guards against regressions in recovery draft opening allows one log then scan again behavior.
- `testRecoveryDraftOpeningIsRejectedInEveryOtherPhase` — guards against regressions in recovery draft opening is rejected in every other phase behavior.
- `testInactiveRecoveryDraftDoesNotRestartCamera` — guards against regressions in inactive recovery draft does not restart camera behavior.
- `testBarcodeRecognitionStartsLookupInExactOrder` — guards against regressions in barcode recognition starts lookup in exact order behavior.
- `testBarcodeFromImageAndOCRCanCompleteWhileInactive` — guards against regressions in barcode from image and ocr can complete while inactive behavior.
- `testUnusableOrFailedOCRRequestsOneMealEstimate` — guards against regressions in unusable or failed ocr requests one meal estimate behavior.
- `testPartialLabelOCRKeepsEditableLabelReview` — guards against regressions in partial label ocr keeps editable label review behavior.
- `testMealEstimateSuccessAndFailureAreAcceptedOnlyWhileEstimating` — guards against regressions in meal estimate success and failure are accepted only while estimating behavior.
- `testMealEstimateBackgroundCompletionRetakeAndDuplicateImageEvents` — guards against regressions in meal estimate background completion retake and duplicate image events behavior.
- `testMealEstimateCancellationAndDismissalIgnoreLateResults` — guards against regressions in meal estimate cancellation and dismissal ignore late results behavior.
- `testShutterCaptureOrderAndRecoveryShutter` — guards against regressions in shutter capture order and recovery shutter behavior.
- `testLibraryReplacementResetsServingsButCancellationPreservesThem` — guards against regressions in library replacement resets servings but cancellation preserves them behavior.
- `testLibraryCancellationWhileInactiveDoesNotRestartScanner` — guards against regressions in library cancellation while inactive does not restart scanner behavior.
- `testSceneInactiveStopsCaptureAndTorchFromEveryPhase` — guards against regressions in scene inactive stops capture and torch from every phase behavior.
- `testDismissalFromEveryPhaseStopsCancelsAndTurnsTorchOff` — guards against regressions in dismissal from every phase stops cancels and turns torch off behavior.
- `testNavigationAwayAndBackPreservesResultPhase` — guards against regressions in navigation away and back preserves result phase behavior.
- `testScannerAndImageImportFailuresEnterRecovery` — guards against regressions in scanner and image import failures enter recovery behavior.
- `testSavingAndQuantityTransitionsHaveExactEffects` — guards against regressions in saving and quantity transitions have exact effects behavior.
- `testLabelServingsChangeIsAcceptedOnlyWhileShowingLabel` — guards against regressions in label servings change is accepted only while showing label behavior.
- `testLabelLogTapIsRejectedOutsideResultPhases` — guards against regressions in label log tap is rejected outside result phases behavior.
- `testLabelLoggingAndSavingTransitionsHaveExactEffects` — guards against regressions in label logging and saving transitions have exact effects behavior.
- `testScanAgainAfterLabelLogResetsServings` — guards against regressions in scan again after label log resets servings behavior.
- `testActiveLibraryCancellationRestartsScanning` — guards against regressions in active library cancellation restarts scanning behavior.
- `testLibraryOpenedBeforeBackgroundDoesNotResumeUntilActive` — guards against regressions in library opened before background does not resume until active behavior.
- `testLiveBarcodeIsIgnoredDuringOCRAndCapture` — guards against regressions in live barcode is ignored during ocr and capture behavior.
- `testSecondShutterIsIgnoredDuringCapture` — guards against regressions in second shutter is ignored during capture behavior.
- `testInactiveLookupCompletionKeepsResultWithoutRestarting` — guards against regressions in inactive lookup completion keeps result without restarting behavior.
- `testScanAgainStartsOnlyWhenActive` — guards against regressions in scan again starts only when active behavior.
- `testOCRFailureClearsBarcodeRecoveryForLabelManualEntry` — guards against regressions in ocr failure clears barcode recovery for label manual entry behavior.
- `testDismissedFlowRejectsEventsAndContent` — guards against regressions in dismissed flow rejects events and content behavior.
- `testInvalidQuantityIsRejected` — guards against regressions in invalid quantity is rejected behavior.
- `testRepeatedDismissalHasNoEffects` — guards against regressions in repeated dismissal has no effects behavior.
- `testTorchToggleIsOwnedByScanningPhase` — guards against regressions in torch toggle is owned by scanning phase behavior.

**FoodImageTests.swift**
- `testKeyAcceptsWorkerKeysAndRejectsAnythingElse` — guards against regressions in key accepts worker keys and rejects anything else behavior.
- `testFileStemIsStableAndNeverContainsAPathSeparator` — guards against regressions in file stem is stable and never contains a path separator behavior.
- `testPlaceholderUsesTheFirstRecognizedWordAndFallsBackToASymbol` — guards against regressions in placeholder uses the first recognized word and falls back to a symbol behavior.
- `testSearchOnlyPhotoLandsInCacheAndIsReadBackWithoutTheNetwork` — guards against regressions in search only photo lands in cache and is read back without the network behavior.
- `testLoggingMovesACachedPhotoToThePinnedFolderWithoutDownloadingAgain` — guards against regressions in logging moves a cached photo to the pinned folder without downloading again behavior.
- `testLoggedPhotoStillRendersWhenTheNetworkIsOffAndTheStoreIsNew` — guards against regressions in logged photo still renders when the network is off and the store is new behavior.
- `testOfflineClientYieldsNilSoRowsShowPlaceholders` — guards against regressions in offline client yields nil so rows show placeholders behavior.
- `testConcurrentRequestsForOneKeyShareOneDownload` — guards against regressions in concurrent requests for one key share one download behavior.
- `testCorruptAndZeroByteFilesAreDeletedAndTreatedAsMissing` — guards against regressions in corrupt and zero byte files are deleted and treated as missing behavior.
- `testANetworkBodyThatIsNotAnImageIsNeverStored` — guards against regressions in a network body that is not an image is never stored behavior.
- `testPinnedFolderIsExcludedFromBackup` — guards against regressions in pinned folder is excluded from backup behavior.
- `testOrphanRemovalKeepsReferencedPhotosAndDeletesTheRest` — guards against regressions in orphan removal keeps referenced photos and deletes the rest behavior.
- `testOrphanRemovalSparesFoldersCreatedJustNow` — guards against regressions in orphan removal spares folders created just now behavior.
- `testCacheTrimDeletesOldestFilesFirst` — guards against regressions in cache trim deletes oldest files first behavior.
- `testCutoutQualityGateRejectsSpecksAndWholePhotos` — guards against regressions in cutout quality gate rejects specks and whole photos behavior.
- `testCutoutIsMadeOnceAndAFailedGateIsRememberedSoVisionDoesNotRunAgain` — guards against regressions in cutout is made once and a failed gate is remembered so vision does not run again behavior.
- `testAcceptedCutoutIsStoredAndReturnedWithoutRunningVisionAgain` — guards against regressions in accepted cutout is stored and returned without running vision again behavior.
- `testVisionEitherReturnsAUsableCutoutOrNilAndNeverCrashes` — guards against regressions in vision either returns a usable cutout or nil and never crashes behavior.
- `testSearchResultKeyReachesTheDraftTheFoodAndTheLogEntry` — guards against regressions in search result key reaches the draft the food and the log entry behavior.
- `testSearchResultWithoutAKeyDecodesAndHasNoImage` — guards against regressions in search result without a key decodes and has no image behavior.
- `testBarcodeProductCarriesTheKeyIntoTheDraft` — guards against regressions in barcode product carries the key into the draft behavior.
- `testBackupRoundTripsTheKeyAndOldBackupsWithoutOneStillImport` — guards against regressions in backup round trips the key and old backups without one still import behavior.
- `testBackupDropsAKeyThatCouldNameAPath` — guards against regressions in backup drops a key that could name a path behavior.

**FoodItemLocalSearchTests.swift**
- `testGenericQueryRanksShortCanonicalFoodBeforeLongPreparedDishNames` — guards against regressions in generic query ranks short canonical food before long prepared dish names behavior.
- `testExactFoodNameStillRanksBeforeOtherPrefixMatches` — guards against regressions in exact food name still ranks before other prefix matches behavior.
- `testWholeWordMatchesRankBeforeSubstringMatches` — guards against regressions in whole word matches rank before substring matches behavior.
- `testModifierFoodsRankAfterUnmodifiedFoods` — guards against regressions in modifier foods rank after unmodified foods behavior.
- `testEverydayQueriesPreferPlainFoodOverCompoundAndModifierMatches` — guards against regressions in everyday queries prefer plain food over compound and modifier matches behavior.
- `testStaplePrioritiesOverrideArbitraryTieBreakersWithinMatchTier` — guards against regressions in staple priorities override arbitrary tie breakers within match tier behavior.
- `testBundledManifestPrioritiesRankWholeMilkBeforeDryMilk` — guards against regressions in bundled manifest priorities rank whole milk before dry milk behavior.
- `testPunctuationAndDiacriticsShareSearchTokenization` — guards against regressions in punctuation and diacritics share search tokenization behavior.
- `testBarcodeExactMatchRanksAboveOrdinaryNameMatch` — guards against regressions in barcode exact match ranks above ordinary name match behavior.
- `testBrandPrefixAndWordRankAboveLaterNameSegmentMatches` — guards against regressions in brand prefix and word rank above later name segment matches behavior.
- `testFetchAndRankFindsFoldedTermsInBothFoodSearchSurfaces` — guards against regressions in fetch and rank finds folded terms in both food search surfaces behavior.
- `testFetchAndRankFindsPersistedBarcodeAndBrandMatches` — guards against regressions in fetch and rank finds persisted barcode and brand matches behavior.

**FoodLogEditorStateTests.swift**
- `testOpeningIsClean` — guards against regressions in opening is clean behavior.
- `testNameEditAndRevert` — guards against regressions in name edit and revert behavior.
- `testWhitespaceOnlyNameIsClean` — guards against regressions in whitespace only name is clean behavior.
- `testNutrientEditAndRevert` — guards against regressions in nutrient edit and revert behavior.
- `testInvalidNumericTokenIsDirtyEvenWhenParsedValueMatches` — guards against regressions in invalid numeric token is dirty even when parsed value matches behavior.
- `testServingsOnlyChangeAndRevert` — guards against regressions in servings only change and revert behavior.
- `testModeAndGramsChangesAreDirty` — guards against regressions in mode and grams changes are dirty behavior.
- `testConfirmedZeroAndReusableToggleAreDirty` — guards against regressions in confirmed zero and reusable toggle are dirty behavior.
- `testRenamedLabelBaselineIsSeparateFromOriginalDraft` — guards against regressions in renamed label baseline is separate from original draft behavior.
- `testPruningKeepsOnlyUnresolvedConfirmations` — guards against regressions in pruning keeps only unresolved confirmations behavior.

**GoalCalculatorTests.swift**
- `testRejectsNonPositiveAndOutOfRangeMeasurements` — guards against regressions in rejects non positive and out of range measurements behavior.
- `testRejectsNonFiniteMeasurements` — guards against regressions in rejects non finite measurements behavior.
- `testUnspecifiedSexUsesMidpointMifflinStJeorConstant` — guards against regressions in unspecified sex uses midpoint mifflin st jeor constant behavior.
- `testBmrMatchesHandCalculatedMifflinStJeorReferences` — guards against regressions in bmr matches hand calculated mifflin st jeor references behavior.
- `testClampsBelowSafeMinimumForEachSex` — guards against regressions in clamps below safe minimum for each sex behavior.
- `testActivityMultipliersAndMacroPresetPercentages` — guards against regressions in activity multipliers and macro preset percentages behavior.
- `testRoundedMacroGramsRecomputeCaloriesWithinTwoPercent` — guards against regressions in rounded macro grams recompute calories within two percent behavior.
- `testMacroCaloriesStayAtOrAboveClampedTargetWithinTwoPercent` — guards against regressions in macro calories stay at or above clamped target within two percent behavior.
- `testUnitConversionsUseExactConstantsWithoutIntermediateRounding` — guards against regressions in unit conversions use exact constants without intermediate rounding behavior.
- `testImperialConversionsRoundTrip` — guards against regressions in imperial conversions round trip behavior.

**HealthSynchronizationTests.swift**
- `testNutritionWritesIncludeOnlyAuthorizedTypes` — guards against regressions in nutrition writes include only authorized types behavior.
- `testHealthImportGenerationRejectsStoppedAndOlderCallbacks` — guards against regressions in health import generation rejects stopped and older callbacks behavior.
- `testEditDuringWriteUsesCapturedSnapshotRevision` — guards against regressions in edit during write uses captured snapshot revision behavior.
- `testDeleteAfterWriteNeverResurrectsNutrition` — guards against regressions in delete after write never resurrects nutrition behavior.
- `testWriteAfterDeleteRecreatesNutrition` — guards against regressions in write after delete recreates nutrition behavior.
- `testDeleteCallsDeleteObjectsForEveryNutrientType` — guards against regressions in delete calls delete objects for every nutrient type behavior.
- `testDeleteSupersedesQueuedUserAndBackfillWrites` — guards against regressions in delete supersedes queued user and backfill writes behavior.
- `testBackfillReportsFailuresAndFirstError` — guards against regressions in backfill reports failures and first error behavior.
- `testBackfillCancellationWaitsForSuspendedStoreOperation` — guards against regressions in backfill cancellation waits for suspended store operation behavior.

**InsightsAnalyticsTests.swift**
- `testCurrentStreakIsZeroWithoutEntries` — guards against regressions in current streak is zero without entries behavior.
- `testCurrentStreakStopsAtGapBeforeToday` — guards against regressions in current streak stops at gap before today behavior.
- `testCurrentStreakIncludesYesterdayWhenTodayIsEmpty` — guards against regressions in current streak includes yesterday when today is empty behavior.
- `testCurrentStreakUsesAppCalendarTimeZoneAtDateBoundary` — guards against regressions in current streak uses app calendar time zone at date boundary behavior.
- `testMonthlyWeightNoticeDistinguishesNeverLoggedFromStale` — guards against regressions in monthly weight notice distinguishes never logged from stale behavior.
- `testRecentWeightSuppressesNoticeAndCutoffDayIsInclusive` — guards against regressions in recent weight suppresses notice and cutoff day is inclusive behavior.
- `testDismissalCooldownPersistsForBothNoticeTypesAndExpiresOnCalendarMonthDate` — guards against regressions in dismissal cooldown persists for both notice types and expires on calendar month date behavior.
- `testNoticeUsesCalendarMonthAcrossLeapYearEndOfMonthAndDST` — guards against regressions in notice uses calendar month across leap year end of month and dst behavior.
- `testRangeBuildsRollingDaysEndingToday` — guards against regressions in range builds rolling days ending today behavior.
- `testAllTimeDaysAreEmptyWithoutAnEarliestEntry` — guards against regressions in all time days are empty without an earliest entry behavior.
- `testAllTimeDaysIncludeEarliestEntryThroughToday` — guards against regressions in all time days include earliest entry through today behavior.
- `testLongFixedRangesPreserveCalendarDayCountAndPreviousPeriod` — guards against regressions in long fixed ranges preserve calendar day count and previous period behavior.
- `testRepeatedRangeRequestsWithSameAnchorAreStable` — guards against regressions in repeated range requests with same anchor are stable behavior.
- `testDailyChartBucketsOmitUnloggedDaysButKeepSummaryCoverage` — guards against regressions in daily chart buckets omit unlogged days but keep summary coverage behavior.
- `testEveryInsightsRangeUsesDailyChartPoints` — guards against regressions in every insights range uses daily chart points behavior.
- `testSevenConsecutiveLoggedDaysRemainSevenDailyChartPoints` — guards against regressions in seven consecutive logged days remain seven daily chart points behavior.
- `testSparseDailyChartPointsKeepCalendarDayPositionsAndOmitUnloggedDays` — guards against regressions in sparse daily chart points keep calendar day positions and omit unlogged days behavior.
- `testChartAxisKeepsSevenDailyLabelsAndIncludesLastLongRangeDay` — guards against regressions in chart axis keeps seven daily labels and includes last long range day behavior.
- `testChartSelectionDoesNotResolveOutsideCurrentCalendarDomain` — guards against regressions in chart selection does not resolve outside current calendar domain behavior.
- `testLongRangeDaysStaySeparateAcrossWeeksMonthsAndYears` — guards against regressions in long range days stay separate across weeks months and years behavior.
- `testMultipleEntriesOnOneDateRemainOneCombinedDailyTotal` — guards against regressions in multiple entries on one date remain one combined daily total behavior.
- `testDailyChartOffsetsRespectCalendarAcrossMonthLeapAndDSTBoundaries` — guards against regressions in daily chart offsets respect calendar across month leap and dst boundaries behavior.
- `testAverageExcludesDaysWithoutEntries` — guards against regressions in average excludes days without entries behavior.
- `testPreviousPeriodComparisonUsesPreviousAverage` — guards against regressions in previous period comparison uses previous average behavior.
- `testSecondaryNutrientCoverageExcludesMissingValuesButKeepsZero` — guards against regressions in secondary nutrient coverage excludes missing values but keeps zero behavior.
- `testCalorieAdherenceUsesTenPercentTargetRange` — guards against regressions in calorie adherence uses ten percent target range behavior.
- `testProteinAdherenceCountsAtLeastGoal` — guards against regressions in protein adherence counts at least goal behavior.

**LocalConfidenceTests.swift**
- `testSyntheticLabelImageThroughVisionAndParser` — guards against regressions in synthetic label image through vision and parser behavior.
- `testMissingNutritionRemainsExplicitlyReviewable` — guards against regressions in missing nutrition remains explicitly reviewable behavior.
- `testCorruptCommonFoodManifestDoesNotBlockContainerBootstrap` — guards against regressions in corrupt common food manifest does not block container bootstrap behavior.
- `testBarcodeImageThroughVision` — guards against regressions in barcode image through vision behavior.
- `testBlankBarcodeAndInvalidImageHaveControlledErrors` — guards against regressions in blank barcode and invalid image have controlled errors behavior.
- `testCancellationClassificationDoesNotHideOtherErrors` — guards against regressions in cancellation classification does not hide other errors behavior.
- `testCurrentSchemaLocalStoreReopenAndDayBoundarySnapshot` — guards against regressions in current schema local store reopen and day boundary snapshot behavior.

**LogEntryQueryTests.swift**
- `testCapturedHistoryWeekQueryUsesDSTAwareFinalDayBoundary` — guards against regressions in captured history week query uses dst aware final day boundary behavior.
- `testCapturedHistoryWeekQueryExcludesNextMidnightAfterSpringForward` — guards against regressions in captured history week query excludes next midnight after spring forward behavior.
- `testCapturedHistoryWeekQueryUsesNormalTwentyFourHourBoundary` — guards against regressions in captured history week query uses normal twenty four hour boundary behavior.

**LoggingStreakSummaryTests.swift**
- `testEmptyHistoryHasNoStreakAndNoMissedDays` — guards against regressions in empty history has no streak and no missed days behavior.
- `testWeeksRunMondayToSundayStartingWithTheCurrentWeek` — guards against regressions in weeks run monday to sunday starting with the current week behavior.
- `testYesterdayIsNotMissedUntilTodayEnds` — guards against regressions in yesterday is not missed until today ends behavior.
- `testStreakSurvivesOneMissedDayThroughTheWeeklyFlexDay` — guards against regressions in streak survives one missed day through the weekly flex day behavior.
- `testSecondMissInTheSameWeekBreaksTheStreak` — guards against regressions in second miss in the same week breaks the streak behavior.
- `testFlexDayBridgesWithoutAddingToTheStreak` — guards against regressions in flex day bridges without adding to the streak behavior.
- `testMarkedFlexDayShowsAheadOfTimeAndBridgesWhenUnlogged` — guards against regressions in marked flex day shows ahead of time and bridges when unlogged behavior.
- `testMarkedFlexDayTakesTheWeeksAllowanceFromTheAutomaticOne` — guards against regressions in marked flex day takes the weeks allowance from the automatic one behavior.
- `testFlexDayMarkedOnALoggedDayStillCountsAndUsesTheAllowance` — guards against regressions in flex day marked on a logged day still counts and uses the allowance behavior.
- `testEachWeekGetsItsOwnFlexDayAcrossSundayToMonday` — guards against regressions in each week gets its own flex day across sunday to monday behavior.
- `testFortyEightHourBoundaryIsInclusive` — guards against regressions in forty eight hour boundary is inclusive behavior.
- `testBackfillInsideTheWindowCountsAndOutsideOnlyAddsToTotal` — guards against regressions in backfill inside the window counts and outside only adds to total behavior.
- `testOneTimelyEntryCountsTheDayEvenWhenOthersAreLate` — guards against regressions in one timely entry counts the day even when others are late behavior.
- `testDaysBeforeTheFirstCountedDayAreNotMissed` — guards against regressions in days before the first counted day are not missed behavior.
- `testStaleStreakFallsToZeroAfterTheWindowAndKeepsBest` — guards against regressions in stale streak falls to zero after the window and keeps best behavior.
- `testStreakCountsThroughDaylightSavingChanges` — guards against regressions in streak counts through daylight saving changes behavior.
- `testTimeZoneChangeRederivesTheSameInstants` — guards against regressions in time zone change rederives the same instants behavior.
- `testBadgesAreEarnedAtExactThresholdsAndNeverLost` — guards against regressions in badges are earned at exact thresholds and never lost behavior.
- `testDeletingEntriesLowersBestButTheBadgeStays` — guards against regressions in deleting entries lowers best but the badge stays behavior.
- `testBackupCarriesStreakProgressAndOldBackupsStillDecode` — guards against regressions in backup carries streak progress and old backups still decode behavior.
- `testRestoreNeverLowersEarnedBadges` — guards against regressions in restore never lowers earned badges behavior.
- `testFlexMarksRoundTripReplaceWithinAWeekAndIgnoreJunk` — guards against regressions in flex marks round trip replace within a week and ignore junk behavior.

**MealPhotoTests.swift**
- `testParsesTypicalPlate` — guards against regressions in parses typical plate behavior.
- `testParsesServerMatchAndToleratesMissingOrNullMatch` — guards against regressions in parses server match and tolerates missing or null match behavior.
- `testDropsInvalidFoodsAndClampsGrams` — guards against regressions in drops invalid foods and clamps grams behavior.
- `testKeepsAtMostFifteenFoods` — guards against regressions in keeps at most fifteen foods behavior.
- `testNonOkStatusesCarryNoFoods` — guards against regressions in non ok statuses carry no foods behavior.
- `testRejectsMalformedResponses` — guards against regressions in rejects malformed responses behavior.
- `testDebugFixturesParse` — guards against regressions in debug fixtures parse behavior.
- `testClientMapsFailures` — guards against regressions in client maps failures behavior.
- `testTrialCounting` — guards against regressions in trial counting behavior.
- `testGramsScaleFromGramWeightedFood` — guards against regressions in grams scale from gram weighted food behavior.
- `testServerMatchBuildsPer100GramDraft` — guards against regressions in server match builds per100 gram draft behavior.
- `testServingsOnlyFoodNeedsUserQuantity` — guards against regressions in servings only food needs user quantity behavior.
- `testVolumeOnlySuggestionGetsNoInventedGrams` — guards against regressions in volume only suggestion gets no invented grams behavior.
- `testReplacingFoodCarriesGramsOnlyToGramWeightedFoods` — guards against regressions in replacing food carries grams only to gram weighted foods behavior.
- `testOilItemIsEditableTablespoon` — guards against regressions in oil item is editable tablespoon behavior.
- `testFeedbackCountsKeptEditedRemovedAndAdded` — guards against regressions in feedback counts kept edited removed and added behavior.
- `testFeedbackWithNoEditsHasNullMedian` — guards against regressions in feedback with no edits has null median behavior.
- `testVolumeOnlyConfirmationCountsAsEditWithoutPercentage` — guards against regressions in volume only confirmation counts as edit without percentage behavior.

**MealSchemaMigrationTests.swift**
- `testPreMealStoreMigratesPreservesDataAndReopensWithMealRecords` — guards against regressions in pre meal store migrates preserves data and reopens with meal records behavior.

**ProEntitlementTests.swift**
- `testConcurrentRefreshCallersAwaitTheSameCommittedReread` — guards against regressions in concurrent refresh callers await the same committed reread behavior.
- `testRequestsDuringDirtyRereadDrainBeforeAnyCallerReturns` — guards against regressions in requests during dirty reread drain before any caller returns behavior.
- `testStoppedRefreshCannotOverwriteNewerCommittedSnapshot` — guards against regressions in stopped refresh cannot overwrite newer committed snapshot behavior.
- `testSubscriptionStatusDistinguishesRenewalAndCancellation` — guards against regressions in subscription status distinguishes renewal and cancellation behavior.
- `testGraceUsesGraceDeadlineAndRetryDoesNotPromiseAccess` — guards against regressions in grace uses grace deadline and retry does not promise access behavior.
- `testAllFeaturesRequirePro` — guards against regressions in all features require pro behavior.
- `testRevocationClearsSourceAndExpiration` — guards against regressions in revocation clears source and expiration behavior.
- `testLifetimeDoesNotHideActiveSubscription` — guards against regressions in lifetime does not hide active subscription behavior.
- `testProductMappingExcludesUnknownProducts` — guards against regressions in product mapping excludes unknown products behavior.
- `testLifetimeBeatsEitherSubscriptionInBothOrders` — guards against regressions in lifetime beats either subscription in both orders behavior.
- `testLegacyProvidesLifetimeAccessInBothOrders` — guards against regressions in legacy provides lifetime access in both orders behavior.
- `testSubscriptionSelectionPreservesExpirationInBothOrders` — guards against regressions in subscription selection preserves expiration in both orders behavior.
- `testReducerRejectsUnverifiedRevokedUpgradedAndUnrelatedFacts` — guards against regressions in reducer rejects unverified revoked upgraded and unrelated facts behavior.
- `testReducerPreservesGraceEvenAfterBillingExpiration` — guards against regressions in reducer preserves grace even after billing expiration behavior.
- `testReducerDoesNotGuessExpiryWhenRenewalStatusIsUnavailable` — guards against regressions in reducer does not guess expiry when renewal status is unavailable behavior.
- `testReducerRejectsExpiredRevokedAndBillingRetrySubscriptions` — guards against regressions in reducer rejects expired revoked and billing retry subscriptions behavior.
- `testDuplicateSubscriptionFactsChooseLatestExpirationInBothOrders` — guards against regressions in duplicate subscription facts choose latest expiration in both orders behavior.
- `testEmptyInputResolvesToFree` — guards against regressions in empty input resolves to free behavior.

**PurchaseStoreStoreKitTests.swift**
- `testProductLoadFailureCanRetrySuccessfully` — guards against regressions in product load failure can retry successfully behavior.
- `testEmptyResponseRetriesAndLoadsProductsWithoutManualRetry` — guards against regressions in empty response retries and loads products without manual retry behavior.
- `testThrownRequestRetriesAndLoadsProducts` — guards against regressions in thrown request retries and loads products behavior.
- `testPartialResponseIsMergedWithLaterResponse` — guards against regressions in partial response is merged with later response behavior.
- `testAlwaysEmptyShowsErrorAfterBoundedAttemptsAndRetryCanRecover` — guards against regressions in always empty shows error after bounded attempts and retry can recover behavior.
- `testOverlappingLoadsShareOneRequestSequence` — guards against regressions in overlapping loads share one request sequence behavior.
- `testStalledDiagnosticsDoNotBlockProductRetries` — guards against regressions in stalled diagnostics do not block product retries behavior.
- `testStalledCancelledProductRequestTimesOutAndNextAttemptRuns` — guards against regressions in stalled cancelled product request times out and next attempt runs behavior.
- `testCancelledPreviousLoadCannotPublishFeedbackDuringNewLoad` — guards against regressions in cancelled previous load cannot publish feedback during new load behavior.
- `testPlanPriceLabelShowsLoadingUntilProductsFinishLoading` — guards against regressions in plan price label shows loading until products finish loading behavior.
- `testPurchaseFailureDoesNotGrantPro` — guards against regressions in purchase failure does not grant pro behavior.
- `testCancellationDoesNotGrantPro` — guards against regressions in cancellation does not grant pro behavior.
- `testPendingDoesNotGrantPro` — guards against regressions in pending does not grant pro behavior.
- `testTrialGrantsProWithExpirationAndExpiryRemovesIt` — guards against regressions in trial grants pro with expiration and expiry removes it behavior.
- `testMonthlyGrantsPro` — guards against regressions in monthly grants pro behavior.
- `testRefundRevokesLifetime` — guards against regressions in refund revokes lifetime behavior.
- `testAskToBuyApprovalUnlocksThroughListener` — guards against regressions in ask to buy approval unlocks through listener behavior.
- `testRenewalUpdatesExpirationThroughListener` — guards against regressions in renewal updates expiration through listener behavior.
- `testCancellationUpdatesStatusWithoutRemovingAccess` — guards against regressions in cancellation updates status without removing access behavior.
- `testLegacyGrantsLifetime` — guards against regressions in legacy grants lifetime behavior.
- `testLifetimeBeatsSubscription` — guards against regressions in lifetime beats subscription behavior.
- `testRestoreWithNothingReportsStatus` — guards against regressions in restore with nothing reports status behavior.
- `testRestoreFailurePreservesEntitlement` — guards against regressions in restore failure preserves entitlement behavior.
- `testIntroEligibilityAfterPriorSubscription` — checks prior-subscription intro eligibility; isolate known flaky StoreKit state.

**ReminderConfigurationTests.swift**
- `testFreeReminderIsLimitedToOne` — guards against regressions in free reminder is limited to one behavior.
- `testProRemindersAreCappedAtThreeAndDeduplicatedByTime` — guards against regressions in pro reminders are capped at three and deduplicated by time behavior.
- `testDailyAndEveningRemindersDeduplicateByTime` — guards against regressions in daily and evening reminders deduplicate by time behavior.
- `testLoggedDayUsesCalendarLocalDayNearMidnight` — guards against regressions in logged day uses calendar local day near midnight behavior.
- `testOverlappingRefreshesRunOnlyLatestQueuedConfiguration` — guards against regressions in overlapping refreshes run only latest queued configuration behavior.

**ReminderSchedulerTests.swift**
- `testSelectsUpcomingDaysChronologicallyAndSkipsLoggedDays` — guards against regressions in selects upcoming days chronologically and skips logged days behavior.
- `testZeroHorizonReturnsNoDays` — guards against regressions in zero horizon returns no days behavior.
- `testUsesCalendarDaysAcrossDSTTransition` — guards against regressions in uses calendar days across dst transition behavior.

**ReviewPromptEligibilityTests.swift**
- `testBaselineEligibilityAfterFiveEntriesAcrossThreeDays` — guards against regressions in baseline eligibility after five entries across three days behavior.
- `testPositiveMomentEligibilityAfterThreeConsecutiveDays` — guards against regressions in positive moment eligibility after three consecutive days behavior.
- `testRequiresVersionSpacingAndRecentUseGates` — guards against regressions in requires version spacing and recent use gates behavior.

**SharedPersonWidgetTests.swift**
- `testExtensionTokenExpiryAndDeploymentPolicy` — guards against regressions in extension token expiry and deployment policy behavior.
- `testCalendarMidnightAndRefreshAcrossDST` — guards against regressions in calendar midnight and refresh across dst behavior.
- `testIdentityMigrationPreservesBytesAndLegacyOperations` — guards against regressions in identity migration preserves bytes and legacy operations behavior.
- `testFreshIdentityIsSharedAndInviteIsPrivate` — guards against regressions in fresh identity is shared and invite is private behavior.

**SharedStoreMigrationTests.swift**
- `testPublishedBaseIsSelfContainedWithoutCopiedSidecars` — guards against regressions in published base is self contained without copied sidecars behavior.
- `testRelaunchDiscardsPartialStagingAndPreservesPublishedDestination` — guards against regressions in relaunch discards partial staging and preserves published destination behavior.
- `testCorruptSourceDoesNotPublishAndCanRetry` — guards against regressions in corrupt source does not publish and can retry behavior.
- `testPublishFailureLeavesLegacyIntactAndRelaunchRetries` — guards against regressions in publish failure leaves legacy intact and relaunch retries behavior.
- `testMissingSourceAndSamePathAreNoOps` — guards against regressions in missing source and same path are no ops behavior.

**SharingFoodPayloadTests.swift**
- `testFoodPayloadUsesOnlyWhitelistedFieldsAndTrimsText` — guards against regressions in food payload uses only whitelisted fields and trims text behavior.
- `testFoodPayloadTruncatesEmojiOnUtf16Boundary` — guards against regressions in food payload truncates emoji on utf16 boundary behavior.
- `testPurchaseSubmissionDedupeIncludesRenewalInfo` — guards against regressions in purchase submission dedupe includes renewal info behavior.
- `testFoodPayloadUsesDashboardQuantitySummaryWithServingDescription` — guards against regressions in food payload uses dashboard quantity summary with serving description behavior.
- `testServingQuantitySummaryPreservesUpToTwoDecimalPlaces` — guards against regressions in serving quantity summary preserves up to two decimal places behavior.
- `testPersonDayVisibilityDefaultsToSharedAndDecodesCurrentStates` — guards against regressions in person day visibility defaults to shared and decodes current states behavior.
- `testUploadPayloadCapsFoodsAtFirstHundredBySortIndex` — guards against regressions in upload payload caps foods at first hundred by sort index behavior.
- `testFoodChangesContributeToUploadHash` — guards against regressions in food changes contribute to upload hash behavior.
- `testDailyGoalsAreIncludedInPayloadAndStableHash` — guards against regressions in daily goals are included in payload and stable hash behavior.
- `testFoodsAreOmittedWhenNoRecipientHasFoodScope` — guards against regressions in foods are omitted when no recipient has food scope behavior.
- `testPurchaseSubmissionDeduplicatesByTransactionAndExpiry` — guards against regressions in purchase submission deduplicates by transaction and expiry behavior.
- `testSharingPersonDecodingUsesLegacyDefaults` — guards against regressions in sharing person decoding uses legacy defaults behavior.
- `testSharedDailySnapshotDecodesGoalsAndLegacySnapshots` — guards against regressions in shared daily snapshot decodes goals and legacy snapshots behavior.

**SharingRecognitionTests.swift**
- `testDashboardWithoutRecognitionDecodes` — guards against regressions in dashboard without recognition decodes behavior.
- `testDashboardDecodesRecognition` — guards against regressions in dashboard decodes recognition behavior.
- `testDecoderDropsInvalidValuesInsteadOfFailingTheDashboard` — guards against regressions in decoder drops invalid values instead of failing the dashboard behavior.
- `testPersonDayDecodesWithAndWithoutRecognition` — guards against regressions in person day decodes with and without recognition behavior.
- `testWidgetDayDecodesWithAndWithoutRecognition` — guards against regressions in widget day decodes with and without recognition behavior.
- `testWidgetCacheWithoutRecognitionStillDecodes` — guards against regressions in widget cache without recognition still decodes behavior.
- `testFreshAndStaleStreakText` — guards against regressions in fresh and stale streak text behavior.
- `testBadgeOnlyAndStreakOnlyLabels` — guards against regressions in badge only and streak only labels behavior.
- `testDefaultSharesHighestEarnedBadgeAndStreak` — guards against regressions in default shares highest earned badge and streak behavior.
- `testNoBadgesEarnedSendsNoBadgeButStillTheStreak` — guards against regressions in no badges earned sends no badge but still the streak behavior.
- `testBrokenStreakKeepsTheEarnedBadge` — guards against regressions in broken streak keeps the earned badge behavior.
- `testHidingTheStreakKeepsTheBadgeAndNothingElseLeaks` — guards against regressions in hiding the streak keeps the badge and nothing else leaks behavior.
- `testChoiceNoneSendsNoBadge` — guards against regressions in choice none sends no badge behavior.
- `testChoiceNotEarnedFallsBackToHighest` — guards against regressions in choice not earned falls back to highest behavior.
- `testOneDayStreakIsNotShared` — guards against regressions in one day streak is not shared behavior.
- `testChoiceStoredValueRoundTripsAndUnknownValuesMeanHighest` — guards against regressions in choice stored value round trips and unknown values mean highest behavior.
- `testWireArgumentsOmitMissingValuesAndTotalsArgumentsAreUnchanged` — guards against regressions in wire arguments omit missing values and totals arguments are unchanged behavior.
- `testSendDecisionSkipsRepeatsAndNeverClearsWhatWasNeverSent` — guards against regressions in send decision skips repeats and never clears what was never sent behavior.

**SharingReliabilityTests.swift**
- `testUploadRevertDrainsLatestSnapshotAndAcknowledgesFinalHash` — guards against regressions in upload revert drains latest snapshot and acknowledges final hash behavior.
- `testRecognitionFollowsTotalsAndComesFromLocalStreakRules` — guards against regressions in recognition follows totals and comes from local streak rules behavior.
- `testRecognitionFailureDoesNotFailTotalsOrLoop` — guards against regressions in recognition failure does not fail totals or loop behavior.
- `testBackendWithoutTheFunctionIsNotAskedAgainForTheSamePayload` — guards against regressions in backend without the function is not asked again for the same payload behavior.
- `testOfflineRecognitionPushesOnNextDrain` — guards against regressions in offline recognition pushes on next drain behavior.
- `testHidingAndReshowingStreakPushesEachChangeWithoutATotalsChange` — guards against regressions in hiding and reshowing streak pushes each change without a totals change behavior.
- `testChoosingNoneClearsTheBadgeAndLaterChoiceRestoresIt` — guards against regressions in choosing none clears the badge and later choice restores it behavior.
- `testNothingToShowSendsNothingAndHidingEverythingClearsWhatWasSent` — guards against regressions in nothing to show sends nothing and hiding everything clears what was sent behavior.
- `testClearingSurvivesARelaunchAfterAFailedClear` — guards against regressions in clearing survives a relaunch after a failed clear behavior.
- `testNewDayChangesThePayloadSoTheAsOfDayMoves` — guards against regressions in new day changes the payload so the as of day moves behavior.
- `testDisableResetsRecognitionSentState` — guards against regressions in disable resets recognition sent state behavior.
- `testConcurrentIdenticalRequestsAndRepeatedNoopsWriteOnce` — guards against regressions in concurrent identical requests and repeated noops write once behavior.
- `testFailureSettlesAndExplicitRecoveryUsesLatestLocalChange` — guards against regressions in failure settles and explicit recovery uses latest local change behavior.
- `testNewDayPublishesZeroAndHistoricalSelectionCannotChooseSharedDay` — guards against regressions in new day publishes zero and historical selection cannot choose shared day behavior.
- `testEffectiveTimezoneParticipatesInSnapshotHash` — guards against regressions in effective timezone participates in snapshot hash behavior.
- `testUploadOmitsFoodsWhenNobodyHasFoodSharingEnabled` — guards against regressions in upload omits foods when nobody has food sharing enabled behavior.
- `testPausedConnectionBlocksFoodUpload` — guards against regressions in paused connection blocks food upload behavior.
- `testFoodUploadHashInvalidatesWhenEligibilityEndsAndReturns` — guards against regressions in food upload hash invalidates when eligibility ends and returns behavior.
- `testPurchaseDedupeResetsAfterIdentityDisable` — guards against regressions in purchase dedupe resets after identity disable behavior.
- `testScopeRollbackDoesNotSubmitAnotherWrite` — guards against regressions in scope rollback does not submit another write behavior.
- `testSuccessfulScopeWriteWaitsForDashboardAndUploadsOnce` — guards against regressions in successful scope write waits for dashboard and uploads once behavior.
- `testDeletionDuringCommittedDelayedUploadCannotRepopulateMetadata` — guards against regressions in deletion during committed delayed upload cannot repopulate metadata behavior.
- `testCommittedDeletionCleanupFailureRetriesLocallyAcrossColdLaunch` — guards against regressions in committed deletion cleanup failure retries locally across cold launch behavior.
- `testFailedJoinedCredentialCleanupSettlesForLaterRetry` — guards against regressions in failed joined credential cleanup settles for later retry behavior.
- `testDeletionBeforeRemoteCommitPreservesEnabledState` — guards against regressions in deletion before remote commit preserves enabled state behavior.
- `testDeviceDisableOwnsGrantsSubscriptionAndDelayedUploadCleanup` — guards against regressions in device disable owns grants subscription and delayed upload cleanup behavior.
- `testEnableFinishesPendingCleanupBeforeAuthentication` — guards against regressions in enable finishes pending cleanup before authentication behavior.
- `testEnableAndDeleteRetryJoinPendingCredentialCleanup` — guards against regressions in enable and delete retry join pending credential cleanup behavior.
- `testStaleDeviceDisableResponseCannotDisableReplacementIdentity` — guards against regressions in stale device disable response cannot disable replacement identity behavior.
- `testDashboardReusesSameDayAndCancelsOnDayChangeAndDeletion` — guards against regressions in dashboard reuses same day and cancels on day change and deletion behavior.
- `testStaleAuthenticationCannotStartDashboardAfterDeletion` — guards against regressions in stale authentication cannot start dashboard after deletion behavior.
- `testDashboardValueFailureCompletionAndExplicitRestart` — guards against regressions in dashboard value failure completion and explicit restart behavior.
- `testReopenedPersonReadsLastKnownDayAndOnlyForThatPersonAndDay` — guards against regressions in reopened person reads last known day and only for that person and day behavior.
- `testNonSharedValueEvictsCachedDay` — guards against regressions in non shared value evicts cached day behavior.
- `testDashboardEvictsRevokedPausedAndRemovedPeopleAndStripsFoodsWhenScopeDrops` — guards against regressions in dashboard evicts revoked paused and removed people and strips foods when scope drops behavior.
- `testRemovePersonDropsCachedDay` — guards against regressions in remove person drops cached day behavior.
- `testDayRolloverDropsCachedDays` — guards against regressions in day rollover drops cached days behavior.
- `testSignOutAndDisabledSharingDropCachedDaysAndRefuseNewOnes` — guards against regressions in sign out and disabled sharing drop cached days and refuse new ones behavior.
- `testPersonDayUpdatesSkipsAuthenticationWhileIdentityIsUnchanged` — guards against regressions in person day updates skips authentication while identity is unchanged behavior.
- `testDashboardAuthenticationAlsoCoversPersonDayUpdates` — guards against regressions in dashboard authentication also covers person day updates behavior.
- `testSecureInviteMigrationColdLoadAndRevokeCleanup` — guards against regressions in secure invite migration cold load and revoke cleanup behavior.
- `testCreateInviteReusesCurrentIdentityLinkAcrossServiceRestartWithoutNetwork` — guards against regressions in create invite reuses current identity link across service restart without network behavior.
- `testCreateInviteReplacesExpiredNearExpiryAndUnboundLegacyLinks` — guards against regressions in create invite replaces expired near expiry and unbound legacy links behavior.
- `testCreateInviteDoesNotReuseAfterIdentityChangeOrRevocation` — guards against regressions in create invite does not reuse after identity change or revocation behavior.
- `testFailedSecureMigrationRetainsLegacyTokenAndThrows` — guards against regressions in failed secure migration retains legacy token and throws behavior.
- `testInviteSaveFailureAndExpiredCleanupAreExplicit` — guards against regressions in invite save failure and expired cleanup are explicit behavior.
- `testDeleteSecureFailureHidesInviteAndRetriesWithoutRemoteCall` — guards against regressions in delete secure failure hides invite and retries without remote call behavior.

**SupportRequestClientTests.swift**
- `testBuildsExpectedJSONRequestWithoutEmptyEmail` — guards against regressions in builds expected json request without empty email behavior.
- `testRejectsInvalidMessageAndEmail` — guards against regressions in rejects invalid message and email behavior.

**UnifiedFoodSearchParityTests.swift**
- `testBarcodeMappingMatchesSharedCompleteNutritionVectors` — guards against regressions in barcode mapping matches shared complete nutrition vectors behavior.
- `testUnknownSourceDecodesWithoutProviderSwitchAndRequiresMissingValues` — guards against regressions in unknown source decodes without provider switch and requires missing values behavior.
- `testNewerQueryWinsEvenWhenOldTransportIgnoresCancellation` — guards against regressions in newer query wins even when old transport ignores cancellation behavior.
- `testShortQueriesDoNotCallTransportAndErrorsAreRetryableWithoutServiceText` — guards against regressions in short queries do not call transport and errors are retryable without service text behavior.
- `testCancelledDebounceDoesNotCallTransport` — guards against regressions in cancelled debounce does not call transport behavior.

**WeightAnalyticsTests.swift**
- `testEmptyHistoryHasNoLatestOrTrend` — guards against regressions in empty history has no latest or trend behavior.
- `testLatestAndTrendResolveOutOfOrderDuplicateDaysByRecordedDate` — guards against regressions in latest and trend resolve out of order duplicate days by recorded date behavior.
- `testMovingAverageUsesAvailableValuesAndSkipsInvalidWeights` — guards against regressions in moving average uses available values and skips invalid weights behavior.
- `testWeeklyRateNeedsValidEndpointsAndScalesByElapsedDays` — guards against regressions in weekly rate needs valid endpoints and scales by elapsed days behavior.
- `testSevenDayChangeRequiresMatchingCalendarDay` — guards against regressions in seven day change requires matching calendar day behavior.
- `testSevenDayChangeDoesNotMatchAdjacentCalendarDay` — guards against regressions in seven day change does not match adjacent calendar day behavior.
- `testSevenDayChangeDoesNotUseAnArbitrarilyOldEntry` — guards against regressions in seven day change does not use an arbitrarily old entry behavior.
- `testMovingAverageUsesSlidingWindowAcrossLongHistory` — guards against regressions in moving average uses sliding window across long history behavior.

**WeightUnitTests.swift**
- `testRegionDefaultsAndLegacyProfilePrecedence` — guards against regressions in region defaults and legacy profile precedence behavior.
- `testConversionAndRepeatedSwitchesKeepPhysicalWeight` — guards against regressions in conversion and repeated switches keep physical weight behavior.
- `testPreferenceMigratesOnceAndDoesNotFollowLaterHeightChanges` — guards against regressions in preference migrates once and does not follow later height changes behavior.

**WidgetAppearanceStorageTests.swift**
- `testColorSelectionAcceptsOnlySixDigitSRGBHex` — guards against regressions in color selection accepts only six digit srgb hex behavior.
- `testVersionedRecordRoundTripsValidatedSelectionAndAccess` — guards against regressions in versioned record round trips validated selection and access behavior.
- `testMissingOrUnsupportedRecordFailsClosed` — guards against regressions in missing or unsupported record fails closed behavior.
- `testInvalidPersistedColorAndUnknownAccessDoNotUnlock` — guards against regressions in invalid persisted color and unknown access do not unlock behavior.
- `testPhotoSelectionUsesOnlyGeneratedUUIDIdentity` — guards against regressions in photo selection uses only generated uuid identity behavior.
- `testStorageRoundTripsAndReaderDoesNotRepairMissingRecord` — guards against regressions in storage round trips and reader does not repair missing record behavior.
- `testMissingAppGroupDefaultsCannotWriteOrGrant` — guards against regressions in missing app group defaults cannot write or grant behavior.

**WidgetBackgroundPhotoImportTests.swift**
- `testCommitWritesProtectedBackupExcludedPhotoAndRestoreDefaultRemovesIt` — guards against regressions in commit writes protected backup excluded photo and restore default removes it behavior.
- `testDeniedCommitLeavesSelectionNativeWithoutSelectionRecord` — guards against regressions in denied commit leaves selection native without selection record behavior.
- `testReplacingPhotoRemovesOnlyPreviousOwnedPhoto` — guards against regressions in replacing photo removes only previous owned photo behavior.

### `cal-macro-trackerUITests`
**CameraDetailsPerformanceUITests.swift**
- `testFocusTypeAndScrollInExpandedDetails` — checks camera details focus/type/scroll behavior; rewrite to avoid timeout.

**FoodImagesUITests.swift**
- `testSearchShowsPhotosAndPlaceholdersThenLoggedPhotoSurvivesOffline` — checks photo search/cache/offline persistence; rewrite fixture/assertion split.
- `testResultWithoutPhotoHasNoCreditAndPhotoFallbackStillLogs` — guards against regressions in result without photo has no credit and photo fallback still logs behavior.
- `testOfflineSearchRowsKeepPlaceholders` — guards against regressions in offline search rows keep placeholders behavior.

**MealPhotoUITests.swift**
- `testScanEditOilPromptLogsToToday` — guards against regressions in scan edit oil prompt logs to today behavior.
- `testReviewAtLargestAccessibilityTextSize` — guards against regressions in review at largest accessibility text size behavior.
- `testVolumeOnlyDrinkRequiresQuantity` — guards against regressions in volume only drink requires quantity behavior.
- `testNotFoodFallsBackToManualLogging` — guards against regressions in not food falls back to manual logging behavior.
- `testErrorKeepsManualLoggingAvailable` — guards against regressions in error keeps manual logging available behavior.
- `testPackagedFoodSuggestsExactCameraScan` — guards against regressions in packaged food suggests exact camera scan behavior.
- `testUnclearMealFallsBackToManualEntry` — guards against regressions in unclear meal falls back to manual entry behavior.
- `testExhaustedTrialShowsPaywall` — guards against regressions in exhausted trial shows paywall behavior.
- `testAvailableTrialCanEstimateFromCameraPhoto` — guards against regressions in available trial can estimate from camera photo behavior.

**ProPaywallUITests.swift**
- `testPaywallFitsWithoutScrolling` — guards against regressions in paywall fits without scrolling behavior.
- `testSettingsPaywallScreenshot` — guards against regressions in settings paywall screenshot behavior.
- `testPaywallAtLargestAccessibilityTextSizeStillScrollsToLegalLinks` — guards against regressions in paywall at largest accessibility text size still scrolls to legal links behavior.

**ShareScreenUITests.swift**
- `testSheetOpensWithDefaultsAndPreviewTracksStory` — guards against regressions in sheet opens with defaults and preview tracks story behavior.
- `testPreviewTracksPost` — checks Post preview selection; retain in the merged parameterized test.
- `testPreviewTracksSquare` — checks Square preview selection; retain in the merged parameterized test.
- `testShareCopiesEditedCaptionAndPresentsShareSheet` — guards against regressions in share copies edited caption and presents share sheet behavior.
- `testExportsStoryAtExactPixelsWithoutFoodNames` — guards against regressions in exports story at exact pixels without food names behavior.
- `testExportsPostAtExactPixelsWithoutFoodNames` — guards against regressions in exports post at exact pixels without food names behavior.
- `testExportsSquareAtExactPixelsWithoutFoodNames` — guards against regressions in exports square at exact pixels without food names behavior.
- `testSheetOpensAtFullHeightWithoutPersonRow` — guards against regressions in sheet opens at full height without person row behavior.
- `testMenuListsBothChoicesBeforeAnySheet` — guards against regressions in menu lists both choices before any sheet behavior.
- `testLiveSharingForFreeUserLeadsToSetupWithoutCount` — guards against regressions in live sharing for free user leads to setup without count behavior.
- `testLiveSharingForProWithSharingOffLeadsToSetup` — guards against regressions in live sharing for pro with sharing off leads to setup behavior.
- `testLiveSharingForProWithSharingOnShowsCountAndOpensDashboard` — guards against regressions in live sharing for pro with sharing on shows count and opens dashboard behavior.
- `testOfflineRemoteNeverBlocksTheImagePath` — guards against regressions in offline remote never blocks the image path behavior.
- `testCloseButtonDismissesTheSheet` — guards against regressions in close button dismisses the sheet behavior.
- `testPreviewPickersAndCaptionAreVisibleWithoutScrolling` — guards against regressions in preview pickers and caption are visible without scrolling behavior.
- `testPreviewFrameFollowsTheChosenSize` — guards against regressions in preview frame follows the chosen size behavior.
- `testShareButtonKeepsItsLabelAndIsDisabledWhileRendering` — guards against regressions in share button keeps its label and is disabled while rendering behavior.

**SharingRecognitionUITests.swift**
- `testRowsAndPersonScreenShowBadgeAndStreak` — guards against regressions in rows and person screen show badge and streak behavior.
- `testPersonScreenStaysReadableAtAccessibilitySize` — guards against regressions in person screen stays readable at accessibility size behavior.
- `testSettingsPickerListsEarnedBadgesAndNone` — guards against regressions in settings picker lists earned badges and none behavior.
- `testShareCardExportsWithChosenBadge` — guards against regressions in share card exports with chosen badge behavior.


### Knip package-by-package finding lists

These are the full Knip finding names, included so each reported unused file/export/dependency is visible. Interpret them with the preceding cross-reference triage: dynamic entrypoints, package scripts, generated types, CI and documented manual tools produced false positives. None was deleted.

#### `convex-backend`

```text
Resolving dependencies
Resolved, downloaded and extracted [158]
Saved lockfile
ERROR: Error loading vitest.qa.config.ts (Cannot find module 'vitest/config')
ERROR: Please fix or visit https://knip.dev/reference/known-issues
Unused devDependencies (1)
@edge-runtime/vm  package.json:21:6
Unlisted dependencies (3)
vite/client  convex/_qa/purchaseReview.integration.ts:1:1
vite/client  convex/_qa/quotas.integration.ts:1:1
vite/client  convex/_qa/sharing.integration.ts:1:1
Unlisted binaries (3)
convex  package.json
vitest  package.json
tsc     package.json
Unresolved imports (1)
bun-types  tsconfig.json
```

#### `docs_app-store`

```text
Unused files (3)
creative-assets/previews.mjs
creative-assets/render.mjs
screenshots-v2/render.mjs
Unused devDependencies (1)
playwright  package.json:6:6
```

#### `tools_food-db`

```text
Unlisted binaries (1)
tsc  package.json
Unused exports (1)
downloadPageUrl  src/fndds.ts:9:14
```

#### `tools_marketing`

```text
Unused files (1)
studio-extract.js
```

#### `tools_media_trailer`

```text
Unused files (1)
scripts/slides-to-reel.ts
Unused dependencies (3)
@remotion/cli    package.json:20:6
@remotion/media  package.json:22:6
react-dom        package.json:26:6
Unlisted binaries (1)
remotion  package.json
Unused exports (29)
REPO_ROOT      scripts/paths.ts:12:14
HOME_FULL      src/home-rings.ts:8:14
readout        src/home-rings.ts:101:14
drawHomeRings  src/home-rings.ts:108:14
Strawberries   src/lesson-foods.tsx:79:14
PeanutButter   src/lesson-foods.tsx:134:14
Croissant      src/lesson-foods.tsx:190:14
Sandwich       src/lesson-foods.tsx:211:14
Wrap           src/lesson-foods.tsx:253:14
EggBites       src/lesson-foods.tsx:273:14
FRAME          src/stage.ts:4:14
buildCamera    src/stage.ts:9:14
pixelOnPlane   src/stage.ts:20:14
inAir          src/stage.ts:40:14
BAR            src/three-bar.tsx:6:14
WRAPPER        src/three-bar.tsx:9:14
drawBarcode    src/three-bar.tsx:11:14
drawWrapper    src/three-bar.tsx:30:14
Chicken        src/three-foods.tsx:136:14
Broccoli       src/three-foods.tsx:289:14
Avocado        src/three-foods.tsx:300:14
PLATE_RADIUS   src/three-foods.tsx:352:14
Plate          src/three-foods.tsx:354:14
Egg            src/three-foods.tsx:392:14
lerp           src/three-motion.ts:18:14
lerp3          src/three-motion.ts:20:14
smooth         src/three-motion.ts:23:14
bezier         src/three-motion.ts:59:14
CTA_TEXT       src/tip-videos.ts:57:14
Unused exported types (8)
FoodProduct   type  src/food-sets.ts:3:13
FoodSwapItem  type  src/food-sets.ts:11:13
LiveRings     type  src/home-rings.ts:24:13
CounterStep   type  src/shots.ts:14:13
Clip          type  src/shots.ts:17:13
Screenshot    type  src/slides.ts:4:13
Slide         type  src/slides.ts:9:13
TipVisual     type  src/tip-videos.ts:20:13
```

#### `tools_oxlint`

```text
Unused files (35)
anti-slop/effect/index.ts
anti-slop/effect/rules/no-manual-effect-error-tag.ts
anti-slop/effect/rules/no-manual-tag-comparison.ts
anti-slop/effect/rules/no-manual-tagged-construction.ts
anti-slop/effect/rules/no-service-constructor-imports.ts
anti-slop/effect/rules/prefer-effect-match.ts
anti-slop/effect/shared/tagged-values.ts
anti-slop/index.ts
anti-slop/rules/no-array-filter-map.ts
anti-slop/rules/no-chained-type-assertions.ts
anti-slop/rules/no-conditional-empty-object-spread.ts
anti-slop/rules/no-known-value-widening.ts
anti-slop/rules/no-module-mocking.ts
anti-slop/rules/no-object-parameters.ts
anti-slop/rules/no-reduce-accumulator-copy.ts
anti-slop/rules/no-reflect-apply.ts
anti-slop/rules/no-reflect-get.ts
anti-slop/rules/no-runtime-typeof.ts
anti-slop/rules/no-shape-in-symbol-names.ts
anti-slop/rules/no-unknown-parameters.ts
anti-slop/rules/no-unknown-returns.ts
anti-slop/rules/no-unknown-type-aliases.ts
anti-slop/rules/no-unsafe-dictionary-type.ts
anti-slop/rules/no-widen-then-assert.ts
anti-slop/rules/require-readable-spacing.ts
anti-slop/rules/require-safety-comment-for-type-assertion.ts
anti-slop/shared/array-method.ts
anti-slop/shared/dictionary-types.ts
anti-slop/shared/function-parameters.ts
anti-slop/shared/lexical-type-parameters.ts
anti-slop/shared/reflect-method.ts
anti-slop/shared/scope.ts
anti-slop/shared/type-alias-resolution.ts
anti-slop/vendor/eslint-stylistic/padding-line-ast.ts
anti-slop/vendor/eslint-stylistic/padding-line-between-statements.ts
Unused devDependencies (2)
@oxlint/plugins  package.json:11:6
oxlint           package.json:12:6
Unlisted binaries (1)
tsc  package.json
Configuration hints (1)
. (root)  Create knip.json configuration file, and add entry and/or refine project files (35 unused files)
```

#### `tools_runtime-qa`

```text
Unused files (1)
usda-budget-failing-worker.mjs
Unlisted binaries (1)
tsc  package.json
```

#### `web`

```text
Unused files (2)
scripts/frame-screenshots.ts
src/worker.test.ts
Unused devDependencies (1)
wrangler  package.json:36:6
Unlisted dependencies (1)
sharp  src/lib/social.ts:4:19
Unlisted binaries (3)
astro     package.json
wrangler  package.json
tsc       package.json
Unused exports (14)
jsonObjectSchema                             src/lib/json.ts:10:14
organizationId                               src/lib/seo.ts:134:14
templateVersion                              src/lib/social.ts:9:14
fontFile                                     src/lib/social.ts:11:14
supportRequestLimits                         src/lib/support.ts:4:14
supportRequestInput                          src/lib/support.ts:32:14
waitlistFieldAttributes                      src/lib/waitlist-validation.ts:17:14
hasValidWaitlistEmailSyntax        function  src/lib/waitlist-validation.ts:61:17
hasValidWaitlistEmailTld           function  src/lib/waitlist-validation.ts:81:17
getWaitlistEmailValidationMessage            src/lib/waitlist.ts:11:2
normalizeWaitlistEmail                       src/lib/waitlist.ts:12:2
waitlistEntryLimits                          src/lib/waitlist.ts:13:2
waitlistFieldAttributes                      src/lib/waitlist.ts:14:2
waitlistRequestInput                         src/lib/waitlist.ts:18:14
Unused exported types (2)
SupportRequestFieldName   type  src/lib/support.ts:50:13
WaitlistRequestFieldName  type  src/lib/waitlist.ts:45:13
```

#### `worker_auth`

```text
Unused devDependencies (1)
wrangler  package.json:24:6
Unlisted binaries (2)
wrangler  package.json
tsc       package.json
Unresolved imports (1)
bun-types  tsconfig.json
```

#### `worker_support`

```text
Unused devDependencies (1)
wrangler  package.json:21:6
Unlisted binaries (2)
wrangler  package.json
tsc       package.json
Unresolved imports (1)
bun-types  tsconfig.json
```

#### `worker_usda-proxy`

```text
Unused files (11)
scripts/generateGenericFoods.ts
scripts/printGenericMatches.ts
tests/foodImages.test.ts
tests/hardening.test.ts
tests/http.test.ts
tests/index.test.ts
tests/packagedFoods.test.ts
tests/restaurantMenus.test.ts
tests/searchPresentation.test.ts
tests/unifiedFoods.test.ts
tests/usdaBudget.test.ts
Unused devDependencies (1)
wrangler  package.json:22:6
Unlisted binaries (2)
wrangler  package.json
tsc       package.json
Unused exports (9)
IMAGE_SIZE_PIXELS                         src/foodImageKey.ts:12:14
MAX_FOOD_IMAGE_BYTES                      src/foodImageRoute.ts:10:14
restaurantMenuCounts                      src/foodSources/restaurantMenus.ts:98:14
genericFoodsDataset                       src/mealPhoto/genericFoodData.ts:21:14
genericFoodCount                          src/mealPhoto/genericMatch.ts:148:14
RATE_LIMIT_ERROR                          src/rateLimit.ts:33:14
searchUSDAFoodsOnce             function  src/usda.ts:144:23
USDA_BUDGET_WINDOW_MS                     src/usdaBudgetLogic.ts:1:14
DEFAULT_USDA_BUDGET_PER_MINUTE            src/usdaBudgetLogic.ts:3:14
Unused exported types (5)
SearchDeadline            interface  src/foodSearchTypes.ts:28:18
SourcePageCache           interface  src/foodSearchTypes.ts:45:18
ChainMenu                 type       src/foodSources/restaurantMenuData/index.ts:16:15
GenericNutritionPer100g   interface  src/mealPhoto/genericMatch.ts:10:18
PackagedFoodSearchResult  type       src/types.ts:69:13
```
