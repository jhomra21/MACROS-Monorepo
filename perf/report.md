# MACROS 1.4 performance baseline (phase 1, no app code changed)

Date: 2026-12-14. Branch perf/baseline at origin/main 02637561. Raw xcresult and trace files: ignored `build/evidence/2026-12-14-perf-baseline/`.

## Summary

Nothing in this baseline shows a severe regression on the demo dataset. Trace-backed findings: (a) one 749 ms main-thread hang and one 256 ms microhang during launch (the only two in a 50 s Time Profiler window), (b) SwiftData main-actor work on every log (`performAndWait` about 335 samples, 194 of them in `logAgain`), (c) CPU-side blur, conic-gradient and convolution work in the rings and onboarding glow, which on a simulator is software rendered. Code-backed only (no trace evidence): whole-table fetches on the main thread, local search running on the main actor, the 30 fps onboarding mesh. Most timings are dominated by XCUI waits and the simulator, so treat absolute numbers as a relative baseline for before/after comparison, not as device numbers.

## Device and build configuration

- Device: simulator iPhone 17 (918D29B9-97D3-42C0-9C47-00605E01E8DB), iOS 27.0, slimmed with `simslim on --except widgets,store,photos,health,icloud,siri`, default text size, Xcode 27.0.
- Physical iPhone: "Juan's iPhone (2)" (iPhone 17 Pro Max) was paired and unlocked, but the UI-test fixture (`MACROS_UI_FIXTURE`, in-memory demo store, scripted search route reading host-filesystem paths) is DEBUG and simulator-host only, so no device timings were taken.
- Build: scheme `cal-macro-trackerUITests`, configuration **Debug** with `SWIFT_OPTIMIZATION_LEVEL=-O SWIFT_COMPILATION_MODE=wholemodule ENABLE_DEBUG_DYLIB=NO`. The scheme's Release configuration cannot run the fixture (it is `#if DEBUG`), so this is Release-like optimization with DEBUG fixtures, not a true Release build. SwiftUI timing in particular will differ from a shipping build.
- Data: fixture demo dataset: 89 days of history (4 to 5 entries a day, about 400 entries) plus Today. For the "full day" tests six Log Again swipes bring Today to 10 rows (8 to 12 a day target met only for Today; the history days have 4 to 5, so History/Insights use about 400 entries, not 90 x 10). Pro on, sharing off, search routed to local fixtures (no production network).
- Method: XCTest `measure`, 5 iterations, mean / sample std dev / max of the 5 values. Tests are in `cal-macro-trackerUITests/AppPerformanceUITests.swift`.

## Metrics

| # | Metric | Test | Mean | Std dev | Max |
|---|---|---|---|---|---|
| 1 | Cold launch, app launch duration (XCTApplicationLaunchMetric) | `testColdLaunchFirstFrame` | 2.820 s | 0.020 | 2.843 |
| 1b | Cold launch to first frame responsive (waitUntilResponsive) | `testColdLaunchWaitUntilResponsive` | 3.972 s | 0.073 | 4.042 |
| 2 | Launch to Today populated (rings + first food row), clock | `testLaunchToTodayPopulated` | 8.016 s | 0.048 | 8.065 |
| 3a | Today scroll, full day (10 rows): deceleration | `testTodayScrollFullDay` | 2.423 s | 0.009 | 2.433 |
| 3b | Today scroll, full day: dragging | `testTodayScrollFullDay` | 0.140 s | 0.009 | 0.150 |
| 3c | Today scroll, expanded ring: deceleration | `testTodayScrollExpandedRing` | 2.347 s | 0.175 | 2.434 |
| 3d | Today scroll, expanded ring: dragging | `testTodayScrollExpandedRing` | 0.150 s | 0.000 | 0.150 |
| 4 | Day switching, 10 swipes back and forth (clock; includes XCUI waits) | `testDaySwitching` | 50.307 s | 0.137 | 50.539 |
| 5a | Add Food: tap to first row visible | `testAddFoodOpenToFirstRow` | 2.361 s | 0.021 | 2.385 |
| 5b | Search saved food "chicken ri": last keystroke to narrowed list (includes 400 ms typing pause) | `testSearchSavedFoodLastKeystroke` | 1.610 s | 0.060 | 1.716 |
| 5c | Search packaged (scripted offline route) "spinach fe": last keystroke to results | `testSearchPackagedLastKeystroke` | 1.494 s | 0.009 | 1.505 |
| 6 | Log from search: tap Log Food to Today count updated | `testLogFoodFromSearch` | 3.430 s | 0.019 | 3.449 |
| 8a | Open History (tap to screen, includes 0.5 s sleep) | `testOpenHistory` | 3.501 s | 0.016 | 3.519 |
| 8b | Open Insights (90 days, same overhead) | `testOpenInsights` | 3.521 s | 0.021 | 3.549 |
| 9 | Open Settings (same overhead) | `testOpenSettings` | 3.450 s | 0.027 | 3.497 |
| 10a | Onboarding welcome idle 5 s: CPU time | `testOnboardingWelcomeIdle` | 0.121 s | 0.013 | 0.131 |
| 10b | Onboarding welcome idle 5 s: CPU cycles | `testOnboardingWelcomeIdle` | 118965.5 kC | 18316.4 | 132474.4 |
| 10c | Onboarding welcome: absolute physical memory | `testOnboardingWelcomeIdle` | 33.9 MB | 0.0 | 33.9 |
| 10d | Onboarding welcome: peak physical memory | `testOnboardingWelcomeIdle` | 33.9 MB | 0.1 | 34.0 |
| 7 | Camera details: focus a field (keyboard up), type " Test", one run | `CameraDetailsPerformanceUITests` | focus 1.955 s, type 0.512 s | single run | n/a |

Notes on reading the table:
- Rows 4, 6, 8, 9 are wall clock around XCUI taps and waits (4 includes 20 waits for existence). Rows 8 and 9 include a fixed 0.5 s sleep and UI-test polling overhead, so the screens themselves are faster than about 3.5 s. They are only comparable with each other and with future runs of the same test. History, Insights and Settings are indistinguishable (3.45 to 3.52 s), which says the cost is dominated by the push transition plus harness, not by Insights chart work at this data size.
- Scroll metrics (3a to 3d) are the OS signpost durations of the whole gesture, deceleration of 2.4 s is the system's fling length and is not a stall indicator. No dropped-frame number is available: `XCTHitchMetric` was attached to scroll, day-switch, log and screen-open tests but produced no values on the simulator.
- 5b includes the 400 ms `typingPause` in `FoodSearchSession` (the local search runs on its own `.task(id:)`). 5c is for a scripted offline route standing in for a USDA/packaged hit.
- 10: 0.121 s CPU for 5 s idle is about 2.4% of one core. Memory deltas over the 5 s were about 0, absolute about 33.9 MB. The idle run is on the onboarding welcome page; the mesh TimelineView at 30 fps is visible only in cycles, there is no growth. Simulator CPU is not device CPU.
- 11 Widget timeline provider time: not measured, no test harness exists (`DailyMacroWidgetProvider.getTimeline` loads via `SharedModelContainerFactory` and is only reachable inside the extension).
- Test harness note: `testSearchSavedFoodLastKeystroke` relaunches the app each iteration because repeated sheet open/close in one launch made the second open not show the list (a test artifact, not investigated as an app bug).

## Hangs (Instruments, Time Profiler template, 50 s attached to the app during the Today scroll test)

The SwiftUI template was not tried (it is a device-oriented template and the run was already attached by hand), so Time Profiler plus the `potential-hangs` table were used. The window starts at app launch and covers launch, fixture seeding, the six Log Again setup swipes and part of the scroll.

| Start | Duration | Type | Thread |
|---|---|---|---|
| 00:01.8 | 748.8 ms | Hang | Main |
| 00:02.95 | 256.1 ms | Microhang | Main |

Both fall in launch, when the in-memory demo store is seeded (fixture-only cost, `DemoDataSeeder.seed` runs `BackupImporter.apply` before first render). They are not evidence of a production hang, but production launch also runs `AppBootstrap.bootstrapIfNeeded` (parses the 1.7 MB `common_foods.json` on first launch and whenever the seed version changes) and has not been traced. No hangs occurred during scroll or during the Log Again taps.

## Instruments top frames (Time Profiler, 13,273 samples, 9,168 on the main thread)

About half the main-thread samples are the XCUI harness querying the accessibility tree inside the app process (`XCTElementQuery`, `XCTAccessibilityFramework`), so they are excluded from the list. App-side top self frames, after launch (8 to 60 s, 8,405 samples):

| # | Self samples | Frame |
|---|---|---|
| 1 | 617 (2,204 overall, 1,390 of them in the first 3 s) | `swift_conformsToProtocolMaybeInstantiateSuperclasses` (reached from `AG::LayoutDescriptor::make_layout`, SwiftUI view type layout) |
| 2 | 522 | `vSepConvolveARGB8bgf_vec` (blur convolution) |
| 3 | 432 | `mach_msg2_trap` (idle/wait) |
| 4 | 221 | `writev` (logging) |
| 5 | 207 | `start_wqthread` |
| 6 | 197 | `argb32_shade_conic_RGB` (AngularGradient) |
| 7 | 168 | `objc_msgSend` |
| 8 | 144 | `madvise` |
| 9 | 142 | `_platform_memmove` |
| 10 | 107 | `atan2f` (conic gradient math) |

Notable inclusive app-side frames (8 to 60 s): `NSManagedObjectContext.performAndWait` 335 (SwiftData work on the main actor), `DashboardScreen.logEntryAgain` to `LogEntryRepository.logAgain` 194, `CGDisplayListDrawInContextDelegate` 419 and `RB::CGContext::apply_blur` 165 (CPU rendering, a simulator artifact for the most part), `ViewGraphRootValueUpdater.render` 378, `UICollectionView layoutSubviews` 168. SwiftUI body update counts per view were not captured (no SwiftUI instrument run).

## Ranked suspects

Each is code-backed unless it says trace-backed. Gains are estimates, not measured.

1. **Whole-history streak fetch on Today, every Today appearance and every log.** `Features/Streaks/LoggingStreakReader.swift:23-26` fetches every `LogEntry` from `.distantPast`, and `body` (lines 28 to 56) walks `entries` for a checksum on every parent re-render (line 42, an O(n) reduce) before the cache check. It is memoized but still O(total entries) per body, grows without bound with history (about 400 rows in this fixture, 3 to 5 years for a real user). Evidence: code only; not isolated by the traces. Fix: maintain a small persisted streak summary (updated on log mutation) or query distinct days with a count, and fingerprint with `fetchCount` plus the max `dateLogged`. Expected gain: removes an O(n) main-thread cost from Today scroll/render at 1,000+ entries; none visible at today's fixture size.
2. **SwiftData work on the main actor on each log.** Trace-backed: `performAndWait` 335 inclusive samples, 194 in `DashboardScreen.logEntryAgain` / `LogEntryRepository.logAgain` (`Features/Dashboard/DashboardScreen.swift:339-354`), plus `cal_macro_trackerApp.swift:188-199`: when Health write is enabled, every `logEntryDidMutate` does `fetch(FetchDescriptor<LogEntry>())` (all entries) then `first(where:)` on the main context. Fix: fetch by `id` with a predicate and `fetchLimit = 1`. Expected gain: removes an O(n) fetch per log for Health users; the log-from-search metric (3.43 s, harness dominated) should drop slightly.
3. **Local food search runs on the main actor.** `Features/AddFood/AddFoodSearchResults.swift:288-379`: `updateLocalFoods` wraps the work in `Task(priority: .userInitiated) { @MainActor in ... }`, so up to four fetches (60/250-row limits, with `localizedStandardContains` over the `searchableText` of a library that includes the 1.7 MB common-food seed), ranking and sorting happen on the main thread per keystroke after the 400 ms pause. Evidence: code; 5b/5c measure 1.5 to 1.6 s including 400 ms pause and harness, the rest not attributable. Fix: run the fetch on a background `ModelContext` (the pattern already used in `AppBootstrap`) and pass only value results back. Expected gain: keeps typing responsive on large libraries; unknown on this dataset.
4. **Rings and onboarding glow rely on CPU-expensive effects.** Trace-backed (simulator): `vSepConvolveARGB8bgf_vec` 522, `argb32_shade_conic_RGB` 197, `atan2f` 107, `apply_blur` 165. Sources: `Shared/MacroRingSetView.swift:363` (`.blur`), 341-345 and 466-479 (`AngularGradient` inside `.mask`), 374 (`.glassEffect` on each ring), and `Features/Onboarding/OnboardingHero.swift:192` (large blur) plus `:85` (30 fps `TimelineView` driving a `MeshGradient`, with motion updates at 30 Hz on line 127). On device these run on the GPU, so the simulator overstates the cost; verify on hardware. Fix if confirmed: wrap the static ring stack in `.drawingGroup()` or pre-render, drop the blur when not overlapping 100%, and lower the mesh to 15 fps or freeze it after the entrance. Expected gain: lower scroll and idle CPU on older phones; unmeasured here (idle CPU is only 2.4% of a core in the simulator).
5. **Launch cost (trace-backed for the symptom, fixture-driven for the cause).** One 749 ms hang plus a 256 ms microhang at launch, and `swift_conformsToProtocol` is 1,390 of 3,862 samples in the first 3 s. Contributors in code: `AppLaunchState.makeContainer` seeding (`App/AppLaunchState.swift:19-31`, fixture only), `AppBootstrap.bootstrapIfNeeded` JSON decode and reconcile when the seed version changes (`Data/Services/AppBootstrap.swift:27-31`, `CommonFoodSeedLoader.swift:84-130` fetches all common foods and sorts them, run on the main actor), and `AppWarmupCoordinator.swift:20` rendering a share image 350 ms after first render, which can land inside the first interaction. Fix: do the seed reconcile on a background context, move the share warm-up to idle or the first time the user opens the menu. Expected gain: removes the largest launch hang for fresh installs and seed-version bumps; launch-to-first-frame itself (2.8 s here) needs a release build on device to judge.
6. **Smaller items, no evidence of impact.** `Features/History/HistoryScreen.swift:150` and `InsightsScreen.swift:295-305` recompute day snapshots in computed properties (once per body, plus a second pass for the prior period), `DashboardScreen.swift:220-225` mutates two `@State`s from `onScrollGeometryChange` on every offset change (both guarded, so they only fire on threshold crossings), `LogEntryListSection.swift:161/186` builds rows eagerly in a `List` (fine at 10 rows). None is worth changing without a trace.

## Code audit against the skill smell list

- `@Query` without a predicate over large tables: `LoggingStreakReader` (all entries, `propertiesToFetch` limits columns, suspect 1), `SettingsScreen.swift:308,357` (`[FoodItem]` unfiltered, includes the 1.7 MB common-food seed rows; only evaluated on those settings subscreens), `WeightScreen.swift:6` and `InsightsWeightCard.swift:6` (weights, small). Everything else on Today, History, Insights and Add Food is date-bounded (`LogEntryQuery`) or limited.
- Work in view bodies: streak checksum reduce (1), History/Insights point building (6). Sorting and filtering in bodies: none in Today. Formatters in bodies: none found (`Date.formatted` in `timeTitle` is called per row per render, cheap, cached by the system).
- GeometryReader / geometry feedback: `BottomPinnedActionBar.swift:47`, the tutorial overlay in `AppRootView.swift:131-141` (only when the tutorial is running), `onScrollGeometryChange` on Today (guarded). No loops found.
- Broad observation: `DashboardScreen` holds 13 `@State` values and reads `dayContext`, `entitlements`, `sharingSyncService`, `tutorial` from the environment, so any change in those re-runs the whole body; not trace-confirmed.
- Images on the main thread: `FoodThumbnailView.swift:47-48` decodes with `UIImage(data:)` on the main actor after an async fetch (44 pt thumbnails, memory-cached; low risk).
- Timers and loops: onboarding `TimelineView` (30 fps) and `CMMotionManager` (30 Hz) are documented and bounded to the hero pages; `StreakMedallionView.swift:50` has a `repeatForever` shine.

## Not measured

- Device timings (fixture is DEBUG/simulator only), a true Release build, hitch/dropped-frame counts (`XCTHitchMetric` returned nothing), SwiftUI body update counts (SwiftUI instrument not run), widget timeline time (no harness), onboarding-welcome CPU as a frame-rate number, and 8 to 12 entries a day across all 90 days (the fixture has 4 to 5).
- Launch-to-Today (8.0 s) and the trace's launch window include the fixture seeding (89 days into an in-memory store); a production launch reads an existing store and will be faster.

## Next step

Capture a device trace with the SwiftUI template on a Release build and a real-size history (1,000+ entries), then try suspects 1 and 2 first (cheapest, bounded changes).
