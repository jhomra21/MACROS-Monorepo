# Changes Log

Current history. Older records retain their original wording and dated limitations.

See the [app archive index](docs/history/app/README.md) for every archived heading. See [plans](docs/plans/README.md) for current obligations.

## 2026-12-31 Add Food: steady Camera button and search list (1.6.1, released 2027-01-01)

- **Camera button.** It shrank and grew again and again during one upward scroll. As rows appear, the list replaces their estimated heights with real ones, which moves the scroll position down by 30 pt without any finger movement, and any downward move shrank the button. Those corrections no longer count. It now shrinks after 24 pt of downward scrolling and still expands after 192 pt upward or at the top.
- **Search list.** Every letter replaced the list with "Searching on-device foods and meals…" for a few frames. The previous rows, or the previous message, now stay until the new answer arrives, for on-device and online results. Until then they do not respond to taps, swipes, long presses or VoiceOver. A new answer starts at the top of the list. While old online results are kept, a small spinner in the Search Results header replaces the "Searching…" row.

Known, not changed: the food picker inside the meal editor still flashes its own on-device list on every letter. No test covers VoiceOver activation of old rows.

Validation: 701 unit tests, 8 new UI checks and 29 existing search and meal UI tests pass. Performance against 1.6.1 (82), three Debug runs each on the iPhone 17 simulator, is worse in two places: about 3 MB (5%) more memory after repeated searches, with a 3.8% higher peak, and a 25% longer first drag in the list (0.167 s against 0.134 s). It is better in two: frames over 20 ms while dragging fell from 9.9% to 2.4%, and search CPU time by 3.5%. The owner accepted the worse results for build 83 on 2027-01-01. Not checked on a real device or in a Release build. Build 83 (`f1ee8f52`) was uploaded on 2027-01-01 and is in the internal TestFlight group `MACROS Beta`. It was submitted to App Review on 2027-01-01 at 10:56 CST and went live the same day at 23:27 CST.

## 2026-12-30 Food search: no false "No results found" when a source is skipped (live)

Version 848d24ad (tag search-7de9ac9f) is at 100%. Rollback: 94c5574a. No app update needed. ([PR #43](https://github.com/jhomra21/MACROS-Monorepo/pull/43))

- **Empty results.** When nothing was found and Open Food Facts or USDA had been skipped, the server now answers 503, so released apps show "Can't reach online search right now" with "Try again" instead of "No results found".
- **Slow limiter.** If our shared limiter takes over 500 ms or fails, a backup limiter decides (4 a minute per source and Cloudflare location). Before, the source was dropped. An explicit refusal is still final.
- **Separate budgets.** Typed search 8, restaurant search 8 and barcode search 12 a minute; they used to share 8.
- **Log.** Each sampled search line says why a source was skipped and how long each one took, never the search text. The privacy page sentence about this is merged but not published; it goes out with the next website release, which must be built on the Mac.
- **Dropped searches.** `enable_request_signal` lets the server stop when the app drops a search. Confirmed live: a search dropped after 0.35 s ended as `cancelled` for both sources.

Live check after the deploy: 12 searches answered 200 with no source skipped. Eight new typed searches had a median of 1.02 s, against 1.22 s for eight different ones just before. These are different words and a small sample, so this is not evidence of a speed-up, only that searches did not get slower. Not seen live: a real skipped source or the backup limiter, which are covered by tests and runtime QA.

Next, approved but waiting for the Workers Paid plan (the account has none): a Cloudflare test, then our own copy of US Open Food Facts and USDA data for searches and barcodes. Plan: `build/evidence/2026-12-30-food-search-research/` on the Windows PC.

Validation: 306 proxy tests pass (the line-ending test fails on Windows only and passes in CI), lint, types, web checks and runtime QA pass.

## 2026-12-30 One search for foods and meals (1.6.1, released 2027-01-01)

Add Food has two tabs, Search and Manual. The Meals tab and its separate search are gone: Search, now "Search foods and meals", already listed saved meals and matches them by name and ingredient. Create Meal moved to the top of Manual. The 1.6 What's New card no longer mentions the Meals tab. Search ranking is unchanged, so a meal that only matches by ingredient sits below foods named after the query.

## 2026-12-30 Food server: unknown barcodes and faster food photos (live)

Version 94c5574a (tag photos-47ab5c68) is at 100%. Rollback: 53c29af8 (barcode fix only), 140a9eb9 (neither change). No app update needed.

- **Unknown barcodes.** A barcode missing from Open Food Facts answered 503, so the app said the service was down. It now tries the other form of the barcode, then answers "no product" and caches that for a day. If any form could not be checked, the answer stays 503 and is not cached. Typing an unknown barcode into food search no longer counts Open Food Facts as failed. All 12 of the server's 5xx responses in the 7 days before were this. ([PR #41](https://github.com/jhomra21/MACROS-Monorepo/pull/41))
- **Food photos.** The photo is sent before our R2 copy is saved, and the backup source starts after 1.2 s instead of 2.5 s. ([PR #42](https://github.com/jhomra21/MACROS-Monorepo/pull/42)) Before release, the new version ran at 0% beside the old one and each loaded 25 photos not saved yet, in turn: median 4.02 s to 2.51 s, p90 4.84 s to 5.13 s, worst 7.40 s to 8.72 s. The photo source was slow that day (30 of 50 loads used the backup). One new-version load answered 503 because neither source delivered; the old version handles that case the same way.

Known, not changed: food search v2 asks Open Food Facts at most 8 times a minute for all users together. Above that it leaves Open Food Facts out of the results. In 2 of 22 sampled searches in the 7 days before, Open Food Facts was skipped and the search returned nothing.

Validation: 276 proxy tests pass (one line-ending test fails on Windows only and passes in CI), lint, types and runtime QA pass.

## 2026-12-29 Permission before a meal photo is sent to Google, and 1.6 build 80 (tested in the simulator, not on a device)

Before the first meal photo goes to Google Gemini, a sheet says so and asks: Continue sends that photo and never asks again; Not Now or swiping the sheet away sends nothing, uses no free scan and asks again next time. Everyone is asked once, including Pro users and people who already used meal photos. Settings has a "Meal photo estimates" switch to withdraw it, and the camera and photo library purpose strings now mention meal photos. Barcode and label scans are unaffected. The sheet has a solid background, and the system camera's photo is now used only after that camera has closed. Version 1.6, build 80, has no What's New card; Settings there still opens the 1.5 card. The owner then approved a 1.6 card (one meal per photo, saved meals, the permission question), which ships in build 81 with the "Reading photo…" message (uploaded on 2026-12-29 from `d8ad4926` and available to the internal group `MACROS Beta`; not yet tested on a device). Build 81 was submitted to App Review on 2026-12-29 at 21:57 CST, and 1.6 went live on the App Store on 2026-12-30 at 08:20 CST. The App Store description now says Google keeps meal photos for 55 days, instead of "Photos are not stored."

Tested on the iPhone 17e simulator at `24ea0afd`: format check, both builds, unit tests 688/688, and 160 UI tests (Meal Photo 48, Logging Speed 22, Today Moments 23, First Run 11, Widget Routing 9, What's New 8, Camera State Machine 7, Meals 6, Retention, Review Prompt and Weekly Recap 5 each, Sharing Recognition 4, Camera Result Card and Pro Paywall 3 each, Open Settings speed 1). Launch, photo-to-card and memory after launch match `33a7aab6`. Build 80 was uploaded for TestFlight on 2026-12-29 from `1141fb4f` and is available to the internal group `MACROS Beta`. Not tested: a real iPhone, the system camera path (the simulator has no camera), VoiceOver order, scrolling smoothness. Tracker: [meals](docs/plans/active/meals-implementation-tracker.md), [release](docs/plans/active/testflight-release-tracker.md).

## 2026-12-28 Meal photo server: portion sizes, meal names and cooking fat (live)

Version bb4da298 (tag meals-1c352ce1) went to 100% at 20:43:52Z. Rollback target: 923751a9.

- **Portion sizes.** A bare unit such as "slice" could select a snack-size or miniature portion, so toast counted as 9 g a slice. When the table only has sizes of the unit, the photo's weight per item now picks one, or stays in charge when no size is within 2x.
- **New fields.** `mealName` for plates with more than one food, and `hiddenFat {kind, teaspoons}` per food. Metadata only; the server never adds oil or butter to the foods. 1.5.1 ignores both, 1.6 uses them.
- **Prompt.** `prompt.ts` now carries the count, unit, restaurant and menu item instructions that were only in `prompt.md`.

Before the switch, the new code ran at 0% beside the live version and both answered the same photos: three runs each on 33 photos at 9eb5d169, then one run each on 35 photos at 1c352ce1 (268 calls, none failed). Logged amounts more than 2x off the photo's weight fell from 25 of 352 foods to 6 of 341. The new version was 0.12 s slower (median of paired calls; about 2 s per call, with 0.4 s of normal variation). 261 proxy tests, lint, types and runtime QA pass.

Known, in both versions: some foods match the wrong USDA row (roasted vegetables to honey roasted nuts, cherry tomatoes to cherries, ground beef to beef bacon). New with this version: a Chick-fil-A Egg White Grill photo with no logo (300 kcal) is named as another Chick-fil-A item (410 or 460 kcal); the old version listed its parts at 443 to 548 kcal.

## 2026-12-27 Meals tab and photo-meal integration

The Meals tab lets people create, search, edit and log saved meals. Logged meals keep ingredient snapshots, support Log Again and can be saved for next time, including when their original saved meal no longer exists. Meal Photo logs multiple reviewed foods as one named meal entry, optionally saves it for next time, and still asks "Did you add oil, butter or dressing?" before logging, as in 1.5.1. Yes adds an editable row from the photo's per-kind cooking-fat estimates, or a tablespoon of olive oil when there are none; nothing is added or counted before the answer. The editor opens at that row, which is edited in teaspoons (typed, or a stepper in halves) and still stored in grams. It keeps default names in sync with review edits and handles duplicate bundled foods. Older responses still work, and one-food scans still log a food entry. Tested on the iPhone 17e simulator: unit tests 688/688, and the Meals (6), Meal Photo (35), Logging Speed (22) and First Run (11) UI classes all pass. Not run on a device. The Search, Meals and Manual tabs, and the food picker's Add button, stay visible while searching. The photo meal editor labels its name field.

## 2026-12-27 Meal photo errors say what went wrong (1.5.1)

A failed meal photo scan now says why: offline, the daily meal photo limit, too many scans, a slow scan, or an unreadable photo. Each message comes from one source (MealPhotoError.message and MealPhotoMessage), and the daily limit no longer suggests trying another photo. The unused code found in the 1.5 audit was removed in a separate commit on the same branch. Debug-only fixtures for the four new messages back the UI tests.

## 2026-12-23 MACROS 1.5 (78) submitted to App Review

Submitted at 19:33 CST after the owner's price check on build 78 passed. Releases automatically after approval. App Privacy already listed Product Interaction, so it needed no change. The submission includes the new subtitle, secondary category, description, keywords and promotional text. Still open: the Monday recap notification on a real device (next Monday is 2026-12-28) and the Reduce Motion check. Tracker: [build 78](docs/plans/active/testflight-release-tracker.md).

## 2026-12-21 MACROS 1.5 build 78 prepared

Version 1.5, build 78: the 1.5 What's New card, the version bump, and the `WhatsNewUITests` "Version 1.5" expectation fix. 1.5 contains the day complete card, the weekly recap upgrade, the Monday reminder (off by default), tappable moment cards, and anonymous retention counts. 1.5 adds Product Interaction to `PrivacyInfo.xcprivacy`, so App Store Connect App Privacy needs Product Interaction (Analytics, not linked, not tracking) before 1.5 goes to App Review. TestFlight only. Tracker: [build 78](docs/plans/active/testflight-release-tracker.md).
## 2026-12-21 Day complete and weekly recap upgrade (1.5, not shipped yet)

Day complete: when today's calories are inside 90% to 110% of the goal and protein is at or above its goal (protein goal 0 means calories alone, calorie goal 0 never completes), Today shows one "Day complete." card, a small "Goals met today" line under the rings that follows the live totals, and the review request waits until any moment card has left. One log gives one card (it also covers the balanced and protein cards). Weekly recap: the Monday card for last week now adds "Calories on target" days (same rule), the streak, and a line saying it is judged against current goals; goal lines are left out when goals are unset. An optional Monday 9:00 notification (off by default, Settings or a button on the recap card, no permission prompt until tapped) opens that card; it is scheduled only after a week with a log and has a static body. Free for everyone. No version bump and no What's New card yet. Plan: [retention for 1.5](docs/plans/active/retention-1.5.md). Failure modes: `DayCompleteTests.md`, `WeeklyRecapTests.md`. Evidence: `build/evidence/2026-12-21-retention-1.5/` (ignored).

## 2026-12-21 1.5 anonymous retention counts (app and privacy text)

New `ActiveDayReporter` sends one anonymous `{"v":1,"event":"active_day","day":N,"cohortWeek":"YYYY-MM-DD"}` to the existing attribution route on the first single-entry log of local day 0, 1, 7 and 30 after an install that began on 1.5 or later, after onboarding. An upgrade from 1.4.x sends nothing, a backup import sends nothing, offline days stay pending and retry until 37 days after the install week, 2xx and 400 are final, and it never reads entitlements. `AttributionEventClient` now sends any Encodable event with the same bytes for purchases. `PrivacyInfo.xcprivacy`, both App Store privacy docs and `privacy.astro` now declare Product Interaction (Analytics, not linked, no tracking). Worker must be deployed before the 1.5 build (owner authorization). Unit suite 655/655 and loopback E2E on iPhone 17; four `FirstRunUITests` timed out under machine load. Evidence: `build/evidence/2026-12-21-retention-1.5/counts/`.

## 2026-12-21 Tappable Today moments

Tapping a Today moment's icon and text now opens Insights. This covers every moment except the first-food card, which keeps its own "How streaks work" button and is not tappable as a whole. The X still only dismisses, and tapping a moment leaves it on Today. This fixes the "Last week" card from TestFlight, which could be dismissed but not pressed. Validation on iPhone 17e: TodayMomentsUITests and FirstRunUITests 31/31 (three new tests), unit suite 635/635, format check, and Oxlint with 0 warnings and 0 errors.

## 2026-12-21 Review requests (1.4.3)

The review request now fires after only two moments: the log that first completes the day's calorie or protein goal, and closing the 7-day streak celebration, then the existing two seconds of idle Today. At most one request per minor version (patch versions share their minor's slot) and 90 days apart, at least 3 logged days in the last 90, and none in a session with a failed meal photo estimate, a food search error or a purchase or restore error (memory only). The old "5 entries over 3 days or a 3-day streak" rule is gone. The reinstall Pro check found no bug and no change in `Features/Purchases`. Plan: [review requests 1.5](docs/plans/active/review-requests-1.5.md). Unit suite 635/635 and four new E2E scenarios on iPhone 17. Ships in 1.4.3 build 77.

## 2026-12-20 Private trial and purchase attribution

The app asks Apple (AdServices) once per install whether it followed an Apple Ads ad and keeps the answer on the phone, and onboarding has an optional "How did you hear about MACROS?" page after the Pro trial page (Skip, answer kept on the phone). Only when a trial starts or a first payment happens, after onboarding, does the app send one anonymous event to `usda-proxy`; a new SQLite Durable Object, `AttributionLedger`, adds 1 to a daily counter (500 a day cap, 12 months kept, no identifier, IP, token or transaction ID). Sandbox, TestFlight, restored, family-shared, revoked and legacy purchases are never sent. Not deployed: the report secret and the worker deploy need owner authorization, and the app tolerates the route being absent. Details: [tracker](docs/plans/active/private-attribution-tracker.md), [privacy label answers](docs/app-store/privacy-labels-attribution.md).
## 2026-12-17 Food photo hero states

The food detail hero is one explicit phase (measuring, loading with the home thumbnail as preview, photo with a pending, rejected or ready cutout, unavailable) changed by a pure reducer that ignores answers to an older request and never lets a failure or a thumbnail replace a photo already shown. Decoded hero photos and cutouts are kept in a separate 16 MB cache keyed by kind and pixel size, so reopening a food shows its final image on the first frame, and the credit area always reserves two caption lines so nothing below the stage moves. The thumbnail tile reads the memory cache while drawing and drops a photo that belongs to another key. First open crossfades photo to cutout in 0.2 s (none with Reduce Motion).

## 2026-12-17 Food photo client scaling

Food photos are decoded with ImageIO at the exact pixel size a view draws (thumbnail 44 pt, hero its width), off the main actor, never upscaled. Decoded thumbnails live in a 16 MB byte-bounded cache keyed by pixel size. A failed photo download is not retried for 60 s. Cutouts are stored as HEIC with alpha (6 real products: PNG cutouts were 5.9x the source JPEG on average, HEIC 0.9x); existing PNG cutouts are still read. Details: [evidence](docs/evidence/food-photo-client/README.md).

## 2026-12-15 Version 1.4 build 74: onboarding Pro trial page, Log Again swipe and performance

Build 74 adds a skippable Pro trial page to onboarding. It appears after the goal reveal, only for people without Pro who are eligible for the 1-week trial, and explains the trial benefits (copy and layout aligned with the other steps, no truncation at accessibility sizes). Today rows now offer Log Again as a leading swipe, only for entries with a repeatable amount, and the ring legend stacks one macro per row at accessibility text sizes. Performance work from `perf/fixes`: the streak index updates from saves and rebuilds only recent days instead of rereading history; Add Food runs local search on a background context, stops replaced searches and drops results that predate a delete; the launch seed reconcile runs off the main actor; Health fetches the one changed entry by id. Unit suite 531/531; UI scheme 147/149 on iPhone 17 with the slim profile, the 2 failures being the known `ControlCenterUITests` flake. Uploaded to TestFlight (internal) 2026-12-15.

## 2026-12-13 Paged onboarding (merged from onboarding/paged 2026-12-14)

Onboarding no longer has a form. Goal, pace, about you, height, weight and activity are one question per page with progress dots, native segmented controls and wheel pickers, and option cards. "I know my numbers" leads to two pages (calories, then macros). Welcome, the target reveal (rings fill while the calories count up, Balanced / High protein / Higher fat menu, Adjust) and a new finish page (rings close, confetti, Start) use a dark animated hero with rings that tilt with the phone (CoreMotion) and a glow that moves against the tilt; Reduce Motion pauses the mesh, skips tilt and confetti. The widget guide now leads to the finish page. Today's rings pulse once, with one glow ring, when the first food ends the tutorial (not on Skip). Settings keeps `BodyProfileFormScreen`, `TargetReviewScreen` and `GoalSetupScreen`; the calculation and the save are shared helpers. Removed `OnboardingChoiceScreen` and `OnboardingGoalPreviewScreen`. The first-run Today tutorial now animates between stages: the spotlight grows from the bottom bar's center, the overlay fades (not pops) when a sheet covers Today and fades back with the spotlight in place, and after the first log the rings fill, pulse once, and only then can the first-food card appear (inserted in one animation with the rows below). Reduce Motion cross-fades. Pace cards show rounded pounds for lb users (0.5 / 1 / 1.5 lb a week, gain 0.5 / 1) and store the kg equivalent, so the calorie offset matches the label and Settings reopens on the same option; kg users keep 0.25 / 0.5 / 0.75. Validation on iPhone 17 (slim profile): BodyProfileDraftTests 13/13, GoalCalculatorTests 10/10, BackupRoundTripTests 17/17, FirstRunUITests 9/9, TodayMomentsUITests 17/17.

## 2026-12-13 Version 1.4 build 73: widget guide wording and Meal Photo accuracy

Build 73 merges `delight/widget-copy` and `mealphoto/fixes`. The Home Screen widget guide has plainer wording (onboarding page "Add the MACROS Widget") and an adaptive layout: the sheet opens at medium with the four steps and grows to large with a bigger preview and the tap-to-log hint. Meal Photo matching now prefers cooked over frozen foods, shows household portions with counts, and matches chain menu items when a logo or packaging is visible. Today rows now put Log Again first in leading swipe actions, and the Today ring legend becomes one macro per row (label and value on one line, goal below) at accessibility text sizes. The server side (usda-proxy version 0c87d552) has been live since 2026-12-13 16:07 UTC. Unit suite 508/508; MealPhotoUITests 25/25; CameraStateMachine 7/7, WidgetRouting 9/9, FirstRun 6/6, WhatsNew 8/8, LoggingSpeed 22/22 and TodayMoments 17/17 on iPhone 17e. On iPhone 17, `TodayMomentsUITests.testEmptyTodayScrollsClearOfTheBottomBarAtLargestTextSize` fails twice (message not reachable at the largest text size) with Today code unchanged since build 72; it passes on iPhone 17e.

## 2026-12-13 usda-proxy Meal Photo fixes live

Version 0c87d552 (tag mealphoto-38da91f1-b, built from worker code identical to 38da91f1) went to 100% at 16:07:20Z and is live. The first attempt (f6df2190) was rolled back after about 30 seconds; its saved responses still matched "Pancakes, plain, frozen" and had no count/unit or match.portions fields, and that version was created at 15:04Z, before the final commit, so it was probably not built from the final code. The clean dry-run bundle contains the new code (portionUnitMatched, menuItem, genericPortionData). The new shape appeared on the first production poll and held for three polls. Verification: cfa-white, sbux-full-white, pancake-stack, pancake-syrup, creamer and the egg white grill and banana searches all returned 200; pancakes match "Pancakes, plain"; non-packaged foods carry count and match.portions. Rollback target if needed: e479e4c4.

## 2026-12-12 Widget guide sheet layout

The widget guide sheet (Settings row and one-time Today prompt) now uses one detent model, `presentationDetents([.medium, .large], selection:)`, and opens at medium. Medium shows a compact preview and the four steps without scrolling on iPhone 17e at default text size; large adds a bigger preview and the "Tap the widget to log food" section, which fades and slides in (opacity only with Reduce Motion). At accessibility text sizes medium scrolls. The onboarding page uses the expanded layout and clears the Continue bar. Copy is unchanged. WidgetRoutingUITests drag the sheet medium to large and back.

## 2026-12-12 Version 1.4 build 72: owner feedback merged

Build 72 merges the three feedback branches. Today has no suggestion pills or widget tip. The Home Screen widget guide moved to a skippable last onboarding page plus a one-time sheet for existing users. Icon buttons follow the HIG (the Camera button lost its white circle and uses the plain "camera" symbol). Add Food search rows and pills were redesigned: one shared row layout, no inline "+", and Log Again as a leading swipe action or long-press menu. Search-row follow-ups: the name and brand block is vertically centered in the equal-height row, names stored in ALL CAPS display in title case (display only; USDA, BBQ and PB&J stay), calories group as "1,234 kcal" in search and Today rows, and the largest text size scrolls the last row clear of the Camera button. Unit suite 499/499 (StoreKit intro-eligibility flake passes alone); UI tests ran on iPhone 17 with the slim profile plus Siri enabled; `ControlCenterUITests` fail only on the slim profile and pass 2/2 on a stock device.

## 2026-12-12 Build 71 feedback: Home Screen guide moved out of Today

Owner feedback: a system message does not belong where food sits. The inline Today widget tip is gone, and nothing about widgets appears on Today. The existing Home Screen guide (widget preview, four steps, tap hint) is now a skippable last onboarding page, "Add MACROS to your Home Screen" (Continue or Not now, same layout as the reminders page). Users who onboarded before this page get the same guide once, as a system sheet (medium and large detents, drag indicator, Done), after three logged days and only when Today is quiet and no moment is due; seeing the onboarding page or the sheet marks it seen for good. The Settings row still opens it. Apple HIG: Onboarding, Sheets. Unit suite 488/488 on iPhone 17e; the widget extension's Log Again control needs the slim profile's Siri category enabled to run UI tests, restored afterwards.

## 2026-12-12 Build 71 feedback: Today empty state and widget tip

Removed the "Start with one of these" suggestion pills from the empty Today screen (Food Suggestions stay in Add Food search). The empty message is now compact and clears the pinned Camera and Add Food bar on iPhone 17e at default text size, and scrolls clear of it at the largest text size. The Home Screen widget tip is now TipKit's own inline `TipView` (hint style) with a standard `Tips.Action`, below the rings instead of a popover over them; it stays in the Today `TipGroup(.firstAvailable)` and the three-logged-days rule. Unit suite 488/488. `LoggingSpeedUITests` has 3 failures on iPhone 17e that also fail on main (81deea43).

## 2026-12-12 Add Food search polish (1.4 build 71 feedback)

The owner found the Add Food pills and rows unbalanced: some had a "+", spacing varied, macro lines wrapped. Every inline "+" is gone. Log Again is now a leading swipe action on rows and a context menu on rows and pills (plus a VoiceOver action), all using the existing latest-amount path and Undo banner. Pills are system glass buttons (one line, tail truncation, name as stored). Every row shares one layout: 44 pt thumbnail, name up to two lines, one-line brand, and a fixed-width trailing column with whole-number calories and macros. The What's New "Log again in one tap" subtitle now says to swipe right.

## 2026-12-11 Version 1.4 delight features and review fixes

Version 1.4 (`delight/integration`, not yet released) adds the Delight features: Today moments and tips, one-tap Log Again (list, widget and a Control Center control), widget and Lock Screen routing, onboarding and retention touches (streak levels, prior-period Insights for Pro, reminders) and celebration sounds under 1 s. Its What's New card has four rows: Log again in one tap, See what's left today, Insights free for 7 days, Level up your streak.

A review of the branch found 11 real problems, all fixed: a typed amount that disabled Log in the camera sheet (and packaged foods ignoring it), locale-aware quantity parsing ("1,5" no longer becomes 15 in en_US), the Log Again control now runs a foreground AppIntent instead of opening a URL, the evening check-in reminder replaces the daily reminder only when it is actually scheduled, existing reminder users keep their 20:00 hour, repeat uses the latest entry, free Insights no longer loads prior-period data, Today moments wait for Today, the Today link and the Lock Screen widget return to today, and restoring a backup republishes the widget habit data.


Apple approved 1.3 (build 56) and it went live automatically on the App Store at 19:33 CST (2026-12-09 01:33 UTC), confirmed by the public App Store lookup.
## 2026-12-07 Repository cleanup

Removed confirmed unused Swift declarations and the unreferenced trailer script, and stabilized/merged the audited UI tests without changing app behavior. The [cleanup audit](docs/plans/active/cleanup-audit-2026-12.md) records scope and validation.

## 2026-11-30 Version 1.2 released

Build 47 is live on the App Store in all 175 storefronts (manual release, no phased rollout). It adds meal photo scanning, streak badges with a weekly flex day, in-app support requests, and the redesigned tutorial and Pro screens. The meal photo and support endpoints answered live before release.

## 2026-12-08 Version 1.3 submitted for review

Build 56 (`522cc359`) submitted to App Review at 12:51 CST with automatic release after approval. Before submitting: the owner's non-Pro sandbox price check on build 56 was recorded and `make submission-check BUILD=56` passed; all 7 screenshots were recaptured from release/1.3 for both 6.9-inch (1260×2736) and 6.1-inch (1179×2556) sets (`transfer/appstore-screenshots-1.3`, `b8b31f19`), replacing a 6-shot 6.9-inch set and a shot 1 that showed the old camera card; the 1.1 preview video was removed; the description now covers meal photo scanning, streaks, friend badges, the current sharing choices (it previously said individual foods are not shared), and "over 10x smaller than other popular calorie trackers" (14.1 MB vs Cronometer 158 MB on 2026-12-08); What's New and review notes were rewritten for 1.3.
## 2026-12-10 What's New automation

The What's New card is now chosen by the app's own version from one list (`WhatsNewRelease.all`): 1.4 and 1.3 entries, exact entry first, then the "major.minor" entry. A version with no entry shows nothing. Settings > About has a What's New row that opens the card for the current version at any time. `make release-check` (`tools/release/whats_new_check.py`) fails a release whose marketing version has no card and no silent mark; `make submission-check` runs it too. Unit tests cover version matching and the guard; `WhatsNewUITests` covers the 1.4 card (once after update, light, dark, largest text) and the Settings row.

## 2026-12-06 Version 1.3, What's New

Added a one-time 1.3 update sheet for existing users, with a reusable macro-ring animation and release highlights. It stays out of onboarding and other presentations.

## 2026-12-07 Version 1.3, build 56

Build 56 adds the balanced camera result card (card footer spacing and compact log rules, from `feature/camera-card-layout`) to build 55. Validation: format check and quality build passed; unit suite 418/418, `CameraResultCardScreenshotUITests` 2/2 and `CameraStateMachineUITests` 6/6 passed with no reruns. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-10 Version 1.3.1, build 59

Build 59 adds build 58 plus native Liquid Glass macro rings: the track and progress arcs on Today are plain system glass (`glassEffect` with a lighter tint, track 0.25 and progress 0.6), with an end-tinted glass arc marking the new lap past 100%. The system adapts them to Reduce Transparency, Increase Contrast and the Clear/Tinted Liquid Glass setting. Widgets and the share image keep the solid rings. Validation: format check and quality build passed; unit suite 418/418; UI suite 63/64 (`ProPaywallUITests.testPaywallAtLargestAccessibilityTextSizeStillScrollsToLegalLinks` fails the same way on origin/main). Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-10 Version 1.3.1, build 60

Build 60 adds build 59 plus a full-strength fill on the glass macro rings: the progress arcs, including the end arc past 100%, are tinted with the plain macro color (build 59 used 0.6 opacity); the track keeps its 0.25 tint. Widgets and the share image keep the solid rings. Validation: format check and quality build passed; unit suite 418/418; `GlassRingUITests`, `StreakCardUITests` and `ProPaywallUITests` 7/7 (the paywall test that failed in build 59 passed). Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-10 Version 1.4, build 70

Build 70 is TestFlight only and is version 1.4: build 69 plus a staggered What's New ring fill. Each ring now fills over 0.75 s with the same ease-out curve (was 0.5 s for all three at once), and the rings start 0.1 s apart, outermost first (protein, then carbs, then fat), so the last ring closes about 0.95 s after the first starts (`feature/whats-new-stagger` `cc928e4c`, merged into main as `d5424759`). `MacroRingSetView` gained optional `middleRingProgress` and `innerRingProgress` that default to `ringProgress`, so Today, widgets, the share card, history and onboarding render as before (a Today screenshot differs from origin/main by 0 in every pixel). The 0.5 s presentation delay, Reduce Motion (no animation) and the DEBUG `-WhatsNewRingAnimationDuration` override are kept; the override sets each ring's duration. A dark-mode recording at the default speed measured the rings starting 0.1 s apart (5.493, 5.593 and 5.697 s into the recording) and their last visible changes at 6.242, 6.337 and 6.435 s, so each ring fills in 0.74 to 0.75 s and the last one closes 0.94 s after the first starts; every frame around each ring's 100% crossover has one round head, no seam, no circle outline, and the shadow only ahead of the head. Validation (iPhone 17e): unit suite 426/426; `WhatsNewUITests`, `GlassRingUITests`, `ShareScreenUITests` 25/25; format check passed. Screenshots: `transfer/glass-rings-shots` `0795a8d1` (`whats-new-stagger/`); recording in `build/evidence/2026-12-10-whats-new-stagger/`.

## 2026-12-10 Version 1.4, build 69

Build 69 is TestFlight only and is version 1.4: build 68 plus a faster What's New ring fill. The sheet's rings now fill in 0.5 s instead of 1.1 s (`fix/whats-new-ring-speed` `b638ded0`, merged into main as `a1825530`); the 0.5 s presentation delay, the ease-out curve and the DEBUG `-WhatsNewRingAnimationDuration` override are unchanged. A dark-mode recording of the sheet at the default speed shows the fill running about 0.5 s, and every frame around the 100% crossover has one round head per ring with no seam or circle outline. Validation (iPhone 17e): unit suite 426/426; `WhatsNewUITests` and `GlassRingUITests` 9/9; format check passed.

## 2026-12-10 Version 1.4, build 68

Build 68 is TestFlight only and is version 1.4: build 67 plus a fix for the faint circular outline left on each ring behind the head at the 100% crossover (`fix/ring-crossover-shadow` `48f9645b`, merged into main as `fc157ade`). The solid head's shadow disc was a full circle centered on the cap, so half of it fell on the filled stroke behind the head and drew a soft round edge there. The shadow now keeps only the half ahead of the cap center and is clipped to the ring band, in both the closing stretch and the overlap renderer, so nothing changes at the handoff. The glass renderer was unchanged: its head shadow already sits ahead of the cap and the Today sweep showed no outline. Validation (iPhone 17e): unit suite 426/426; `GlassRingUITests`, `WhatsNewUITests`, `StreakCardUITests`, `ShareScreenUITests`, `ProPaywallUITests` 31/31; format check passed. Screenshots: `transfer/glass-rings-shots` (`ring-crossover-3/`).

## 2026-12-10 Version 1.4, build 67

Build 67 is TestFlight only and is version 1.4: build 66 plus a fix for the last glitch at the 100% ring crossover (`fix/ring-crossover-discs` `05b4806c`, merged into main as `ba32f571`). In build 66 the start-cap and head discs drawn in the last stretch before 100% faded in with opacity, so the black shadow disc beneath them showed through as translucent ghost circles for 2-3 frames. Both cap discs are now fully opaque and coincide with the stroke's own caps; only the shadow ramps (with the square of the ramp). The glass renderer was unchanged: its head band showed one head per ring across the sweep. Validation (iPhone 17e): unit suite 426/426; `GlassRingUITests`, `WhatsNewUITests`, `StreakCardUITests`, `ShareScreenUITests`, `ProPaywallUITests` 31/31; format check passed. Screenshots: `transfer/glass-rings-shots` (`ring-crossover-2/`).

## 2026-12-10 Version 1.4, build 66

Build 66 is TestFlight only and is version 1.4: build 65 plus a continuous macro ring head at the 100% crossover (`fix/ring-crossover` `b47117c5`, merged into main as `32bb68f9`). Below 100% the solid ring's head cap was part of its gradient stroke, so as it reached 12 o'clock the wrapped gradient painted a hard vertical seam and the cap vanished until the overlap renderer took over at `progress >= 1`. Over the last four cap widths before 100% the start cap and the head are now discs, with the head on top, and its tail and shadow ramp in by distance; the glass renderer's head band and shadow ramp over the same stretch. Validation (iPhone 17e): unit suite 426/426; `GlassRingUITests`, `WhatsNewUITests`, `StreakCardUITests`, `ShareScreenUITests`, `ProPaywallUITests` 31/31; format check passed; widget extension builds. Screenshots: `transfer/glass-rings-shots` (`ring-crossover/`).

## 2026-12-10 Version 1.4, build 65

Build 65 is TestFlight only and is version 1.4: it adds the streak badges as bronze, silver, gold, diamond and supernova materials (from build 64) and the What's New automation. The app picks its What's New card by its own version from `WhatsNewRelease.all`; 1.4's card has two rows ("Level up your streak" and "See your best streak"), and Settings > About has a What's New row that reopens it at any time. `make release-check` fails a release whose version has no card and no silent mark. The 1.3.1 builds 57 to 64 were TestFlight-only and roll into 1.4 (the App Store version stays 1.3 until 1.4 ships). Validation (iPhone 17e): unit suite 426/426; full UI suite 68/68; format check passed; widget extension builds. Screenshots: `transfer/whats-new-1.4-shots` `a9b9f530`.

## 2026-12-10 Version 1.3.1, build 64

Build 64 adds build 63 plus the new streak badges (`feature/ring-skins` `a088988c`, merged into main as `3c4ce621`): streak badges now render as bronze, silver, gold, diamond and supernova materials (angular reflection gradients with a bevel and hairline edges); the laurels and the filled center are removed. Diamond leans icy cyan and blue on light pages, and the Supernova halo is softer on light pages (opacity 0.3, radius 0.05 of the diameter; dark 0.55 and 0.075, down from 0.65 and 0.09). Diamond and Supernova catch a slow shine only in the app, never in widgets or the share image. Today rings are unchanged: `git diff` of `MacroRingSetView.swift`, `MacroRingView.swift` and `Features/Dashboard/` against build 63 is empty. The DEBUG-only `BadgeGalleryFixture` is absent from the Release binaries. Validation (iPhone 17e): format check and quality build passed; unit suite 418/418; `StreakCardUITests`, `ShareScreenUITests`, `SharingRecognitionUITests`, `GlassRingUITests` and `ProPaywallUITests` 27/27; widget extension builds. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-10 Version 1.3.1, build 63

Build 63 adds build 62 plus the glass ring head tail fix: the owner saw a faint thin curved light mark on the blue and orange rings, about a quarter lap behind the head, past 100%. It was the glass rim of the head band's round tail cap showing through the low-opacity start of the angular fade mask, a visible second start point. The head band now starts three cap widths before the visible fade and the mask is exactly 0 over that stretch, so the tail cap sits where nothing shows; the fade, head cap, shadow and tints are unchanged. Measured on iPhone 17e captures (over-goal fixture and ring multiples 1.25,1.75,2.5 and 1.01,2.0,3.4, dark and light), the largest 0.5-degree luminance step along each ring's centerline away from the head fell from 6.6-15.2 (at head minus 59 degrees, the mark) to 0.7-1.2 (the smooth fade). Validation: format check and quality build passed; unit suite 418/418; `GlassRingUITests` 1/1, `StreakCardUITests` 3/3, `ProPaywallUITests` 3/3. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-10 Version 1.3.1, build 62

Build 62 adds build 61 plus the Apple Fitness style ring overlap: past 100% the glass ring stays full and the only visible cap is the head at the current value (progress modulo 1). The head is an end-tinted glass band whose tail fades in through an angular mask, so no second start cap or hard color edge shows, and it casts a soft shadow onto the ring beneath (the only non-glass drawing). It fades in over the first 1% past 100%, so crossing the goal does not pop. Build 61 drew a second end-tinted band with its own round start cap, the "second starting point" the owner saw. Below 100%, widgets and the share image are unchanged; tints are unchanged. DEBUG-only fixtures (`MACROS_FIXTURE_RING_MULTIPLES`, `MACROS_FIXTURE_RING_SWEEP`) set exact over-goal amounts and sweep the rings for a crossing recording. Validation: format check and quality build passed; unit suite 418/418; `GlassRingUITests` 1/1, `StreakCardUITests` 3/3, `ProPaywallUITests` 3/3. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-10 Version 1.3.1, build 61

Build 61 adds build 60 plus the glass ring seam fix: the owner saw a line down the middle of every ring band (inner half lighter, outer half darker, mostly on the unfilled track). Native glass on the band's own stroked outline shades inward from both edges, and the two shadings meet at the centerline. The track and progress arcs, including the end arc past 100%, are now glass on a filled disc cut to the band by a mask; tints are unchanged (track 0.25, progress the plain macro color). Measured on iPhone 17e captures, the largest adjacent-pixel luminance jump in the middle 40-60% of a band fell from 8.7 to 0.9 (dark) and 3.5 to 0.7 (light). Widgets and the share image keep the solid rings. Validation: format check and quality build passed; unit suite 418/418; `GlassRingUITests`, `StreakCardUITests` and `ProPaywallUITests` 7/7. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-09 Version 1.3.1, build 58

Build 58 adds the balanced selected packaged row: the selected row sits right below the back button, and its progress ring lines up with the first line of a long product name. Adds it to build 57. The UI test checks that layout (gap and ring offset) at default and accessibility text sizes. Validation: format check, quality build, unit suite 418/418, and the camera result card, camera state machine and streak card UI tests (12/12) passed. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; build 56 stays in App Review; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-09 Version 1.3.1, build 57

Build 57 adds the 1.3 build 56 contents to main with a redesigned Insights streak card: a Current / Best / Days logged stats row (stacked at accessibility sizes), the permanent flex day footnote removed, and a one-time TipKit "Flex day" tip that ends when dismissed or a flex day is chosen. UI test fixtures hide tips unless `MACROS_FIXTURE_SHOW_TIPS=1`. Streak math is unchanged. Validation: format check, quality build, unit suite 418/418 and the Insights/streak UI tests passed. Uploaded to TestFlight; App Store Connect reports the package processing. TestFlight only; build 56 stays in App Review; no App Review submission, tester changes, or App Store metadata changes.

## 2026-12-06 Version 1.3, build 55

Build 55 adds the native Liquid Glass Continue button on the What's New sheet to build 54. Validation: format check and quality build passed; unit suite 418/418 passed on an independent full run after one StoreKit intro-eligibility assertion failed on the first run and passed in isolation. Uploaded to TestFlight; App Store Connect reports the package processing.

## 2026-12-06 Version 1.3, build 54

Build 54 adds the one-time What's New sheet for existing users to build 53, highlighting meal photos, streaks, and friend badges. Validation: format check and quality build passed; unit suite 418/418 passed. Uploaded to TestFlight; App Store Connect reports the package processing.

## 2026-12-03 Version 1.3, build 53

Read-only daily and aggregate totals now use whole-number display in Sharing, the share-screen accessibility label, and selected Insights chart values; stored values and calculations are unchanged. Build 53 also includes the reviewed camera state-machine and whole-number food-row fixes. Validation: format check and quality build passed; unit suite 418/418 and the six requested UI suites 50/50 passed.

## 2026-12-03 Whole-number food rows

Read-only food rows that show logged totals (Today and history rows, logged meal details, and a shared person's food list) now show calories and protein, carbs, and fat grams as whole numbers. Editors, search results, pre-save previews, and summary totals keep their values. Stored data and nutrition math are unchanged. Validation: format, build, Oxlint, and unit 393/393 passed; UI suite passed except the known `CameraDetailsPerformanceUITests` failure, which also fails on base.

## 2026-12-02 Today ring whole-number display

Today’s ring calories and macro grams now display as whole numbers after logging, while logged food values and nutrition math retain their fractions. The accessibility summaries announce the same whole-number values. The shared ring/summary components also cover their widget callers. Validation: format and quality build passed; unit suite 393/393, full MealPhoto UI class 19/19, and fractional-food Today UI scenario 1/1 passed.

## 2026-12-02 Camera card fixes (build 51 reports)

The packaged result card is always the dark camera glass (same as barcode and label), sized up to 70% of the screen so a selected result shows its whole Servings section above the Details and Log footer. Rows now have a thumbnail or placeholder, a name up to two lines, brand and serving beneath it, calories and a chevron, and a pressed state. Results are deduplicated, rows with no nutrition rank last and read "Add nutrition", never "0 kcal". Root causes: after a failed photo the live scanner is stopped, so the shutter found no scanning scanner and opened the system camera; the shutter now restarts our scanner first, and the system camera only remains as the fallback for devices without live scanning. A packaged photo searched only one query, and the Worker needs every word to match, so a store brand such as "Central Market" returned nothing; the search now drops words in steps, then falls back to Vision text. Validation: format, build, 393 unit and 46 of 47 UI tests pass; the one UI failure (`CameraDetailsPerformanceUITests`) passes alone on this branch and on release/1.3.
## 2026-12-01 Camera result polish

UI tests now use real JPEG stills (a plated meal and a seltzer can, `cal-macro-trackerUITests/Fixtures`) through `MACROS_FIXTURE_CAMERA_IMAGE`. Estimating shows only the photo overlay (the top card stays hidden, the dim is lighter). Meal and packaged results sit on the grouped background instead of glass, with grouped section fills in the editor, the standard secondary macro line, and white Log labels. Packaged rows are single-line name, brand and trailing kcal; the tapped row is the one view that grows into the detail while the others fade out, then one spring grows it (and shrinks it back from Results). Dark mode lifts the card one level (secondary grouped, rows tertiary). Reading a photo shows only the photo overlay for meal and packaged alike. Validation: see the final report on the branch.

## 2026-12-01 Meal photo stays in the camera

A meal photo no longer pushes a full-screen "Scan a Meal" page. The captured photo stays frozen in the camera strip under a dim, glass label ("Finding foods in your photo…") and a scan shimmer (static with Reduce Motion), with Cancel available. The result appears in the top card as a compact summary (food names, kcal with P/C/F in the ring palette, Edit foods, Log Meal) that expands in place into the per-food editor, with Done in the card header while typing. Not-food, unclear and failed scans use the card's message with Retake and Enter manually; packaged photos still open the three packaged rows. `MealPhotoScanScreen` and `MealPhotoCapture` were removed (the card fits at every text size, so no fallback page is kept). `MealPhotoSession`, trial counting and logging are unchanged. Restored a coarse panel `.id` so result kinds blur-replace again while packaged rows and a selected match still morph. Validation: unit 393/393; UI 40/41 on iPhone 17, with `CameraDetailsPerformanceUITests.testFocusTypeAndScrollInExpandedDetails` ("Inline editor missing") also failing on the untouched base db800d9.

## 2026-12-01 Packaged product photo search

Packaged meal photos return visible product text without nutrition data. The camera uses it to search packaged foods, with on-device Vision text recognition when product text is missing, and shows up to three matches in the camera card. Selecting a match expands it in place with Results, Log, and Details actions; barcode and nutrition-label scans retain their existing single-result behavior. The Worker was not deployed. Validation before the in-card redesign: worker 123/123, runtime QA 137 requests/64 assertion groups, Convex integration 82/82, app unit 393/393, full UI suite 37/38 (`FoodImagesUITests.testSearchShowsPhotosAndPlaceholdersThenLoggedPhotoSurvivesOffline` failed its logged-brand assertion). After redesign: focused packaged UI 1/1, full UI 38/38, formatting and Oxlint passed.

## 2026-12-01 Meal photo review as a native list

The "Scan a Meal" review is now an inset grouped list: a card per food with a Food row that opens the picker, a right-aligned Amount field, and calories with protein/carbs/fat in the macro ring colors, plus a Total card and the standard pinned Log Meal bar, which hides while an amount field is focused. Session and logging behavior is unchanged. `MealPhotoItemRow` became `MealPhotoItemSection`; the UI tests gained a keyboard capture and a dark-mode capture. Evidence: [meal-review-native](docs/evidence/meal-review-native/README.md). Validation: format/build pass, unit 391/391, UI 37/38 on iPhone 17; the one failure, FoodImagesUITests.testSearchShowsPhotosAndPlaceholdersThenLoggedPhotoSurvivesOffline, fails the same way on the untouched base.

## 2026-11-29 Brand display

Brand formatting must handle: language-tag prefixes leaking into UI (`xx:ferrero`); multiple comma-separated tags; empty values and case-insensitive duplicates; lowercase brands that need readable capitalization; already-cased brands such as `KIND`, `McDonald's`, and `Chick-fil-A` losing their casing; canonical restaurant names being rendered inconsistently; and stale saved/barcode brands bypassing normalization. Formatting must not alter product names or persisted values.

Open Food Facts `brands` (search and barcode), USDA `brandOwner`/`brandName`, and bundled restaurant menu chain labels now share a pure Worker formatter. Swift applies an equivalent formatter at app display boundaries for local and remote search, food editing/details, camera previews, saved foods, and logged entries; existing persisted strings are not migrated. Examples: `xx:ferrero, xx:nutella` → `Ferrero, Nutella`, `chick-fil-a` → `Chick-fil-A`, and `KIND` stays `KIND`. Validation: Worker 117/117, app unit 391/391, food-search UI 3/3, format/build/typecheck pass; `make lint-js` still reports 302 existing errors elsewhere, while changed Worker formatter/provider files pass Oxlint.

## 2026-11-29 Bare restaurant chain search

An exact recognized chain name now returns its bundled restaurant menu in stable 20-item pages, while generic one-word searches remain empty and item-specific queries stay filtered. This addresses the expectation that searching "chick fil a" shows its menu; the search behavior was unchanged between builds 48 and 50, and this Worker fix has not been deployed. Validation: Worker 120/120, runtime QA 135 requests/63 assertion groups, Convex integration 82/82, app unit 391/391, and food-image UI 3/3.

## 2026-11-29 Food images

Open Food Facts search results, barcode scans, saved foods and logged entries show the product photo: a 44 pt thumbnail on every food row (an emoji tile when there is no photo, including USDA, restaurant and meal rows) and a large photo at the top of the food detail screen with the credit "Photo: Open Food Facts contributors, CC BY-SA 4.0". Vision lifts the product off its background on device when the result passes a coverage check, and the credit then adds "Background removed"; otherwise the original photo shows. Photos for saved foods and logged entries are kept on the device (excluded from backup, removed when nothing references them); search-only photos sit in a 50 MB cache. The Worker has a `/v2/foods/images/:size/*` route with its own rate limiter and returns an `imageKey` for Open Food Facts foods. It deployed to production on 2026-11-29 as version `1cf243fd`. See [the tracker](docs/plans/active/food-images-tracker.md).

## 2026-11-29 Version 1.3, build 49

Adds Open Food Facts product photos to food rows and food details; photos are fetched through the production Worker image route, deployed 2026-11-29 as version `1cf243fd`. Validation: format and quality build passed; unit suite 388/388, full UI suite 37/37, and live production image smoke passed on iPhone 17e. TestFlight only. Before 1.3 App Review, the privacy page still needs a line about product photos being fetched through our server.

## 2026-11-28 Badges and streaks in Sharing

People in a sharing circle see each other's chosen streak badge and logging streak in the Sharing list rows, the person screen and the shared-person widget. Sharing settings has a "Badge and Streak" section: pick any earned badge, Highest earned (default) or None, and a switch to hide the streak count. The daily share image has an optional Badge picker (earned badges, default None) drawn into the exported card. Free for everyone. The badge and streak travel through a new best-effort Convex mutation, `sharing:setMyRecognition`, stored on the sharing profile with its own as-of day; the existing totals mutations are unchanged, so an app ahead of the backend deploy keeps syncing totals and simply shows no badges. A streak older than today reads "as of Nov 26", and the widget shows only the badge when stale. The server cannot verify a streak or earned badge, so a modified client could claim any threshold badge (cosmetic). Needs a production Convex deploy and App Store privacy label update (see the sharing tracker). Validation: format/build pass, unit 365 tests, UI 33 tests (the camera performance test and the share-sheet preview height check, relaxed for the new badge row, passed on rerun), Convex 24 bun and 82 integration tests on iPhone 17e.

## 2026-11-28 Camera meal-photo scan

Meal photos now use the existing Camera shutter or library picker. Barcode lookup remains first, and OCR keeps partial label reads in the editable label review; images with no required nutrition values estimate through the existing meal-photo review and logging flow. Estimation checks Pro/free-scan access only when requested; exhausted trials retain manual entry and offer the meal-photo paywall. Add Food no longer has a separate meal-scan row. Camera reducer coverage and camera-based UI fixtures cover estimate success, failure, not-food, packaged, volume-only, manual fallback, and exhausted-trial paywall. Validation: format/build pass, 337/337 unit tests, 30/30 UI tests, and 26 changed-document links pass on iPhone 17e.

## 2026-11-28 Version 1.2, build 47

Routes meal photos through the Camera flow. Build number increased to 47.

## 2026-11-28 Version 1.3, build 48

Adds optional streak badge and logging streak sharing across people, person screens, shared-person widgets, settings, and exported share cards. Recognition is sent through the best-effort `sharing:setMyRecognition` mutation; production Convex was deployed around 21:24 CST (the CLI did not print a completion timestamp). Validation: formatting, quality build, Convex checks (24 unit, 82 integration), iPhone 17e unit suite (365/365) and UI suite (34/34) passed. App Store privacy labels and description still need the optional badge/streak data added before 1.3 App Review; this upload is TestFlight only.

## 2026-11-27 Meal photo scanning (app side)

Add Food has a "Scan a meal" entry (camera or photo library; Pro badge and free scans left for people without Pro). The photo is shrunk to a 1024 px JPEG and sent to the planned `/v1/meal-photo/estimate` route with a random per-install ID. A pure parser validates the reply, a matcher maps each suggested food to the on-device catalog first and then the existing remote search, and a review screen lets the user change the match, edit grams (volume-only items must be confirmed), remove or add foods, answer the oil prompt, and log through the normal path. Nutrition is always matched food data times grams. Non-Pro people get 5 lifetime scans counted on the device, then the Pro paywall. After logging (or leaving the review screen) one counts-only accuracy report goes to `/v1/meal-photo/feedback`. A DEBUG launch argument (`-MealPhotoMockResponse typical-plate|not-food|volume-only-drink|error`) stands in for the Worker, which is not deployed yet. Validation: unit suite 330/330 and UI suite 25 tests (24 passed, then the one camera performance failure passed alone) on iPhone 17e.

## 2026-11-27 Version 1.2, build 44

Meal photo scanning is a Pro feature with 5 free trial scans. Open Add Food > Scan a meal; suggested foods match USDA generic foods on the server and can be reviewed and edited before logging, with an optional oil prompt. The share caption stays above the pinned button.

## 2026-11-27 Version 1.2, build 45

One-screen MACROS Pro paywall with a short feature list, three side-by-side plans, and a one-line renewal note. Everything else is as in build 44.

## 2026-11-27 Version 1.2, build 46

The MACROS Pro plan picker now presents three compact stacked rows. Build number increased to 46.

## 2026-11-26 Version 1.2, build 42

Includes the dashboard tutorial redesign, contextual Pro cards and optional onboarding Pro step, permanent streak badges with the 48-hour rule and weekly flex day, in-app support requests, and updated App Store rating prompt timing.

## 2026-11-26 Version 1.2, build 43

The Insights streak card keeps its seven weekday markers within the available card width at accessibility text sizes. Nutrition-label OCR now rejects values that overflow `Double`, and display rounding checks the rounded value before converting to `Int`; malformed OCR values could otherwise propagate infinity into the camera preview and a large finite value could still trap during integer conversion.

The image-sharing sheet reserves two more points beside its preview so the Copy caption control clears the pinned Share button. Validation: UI suite 18/18 on iPhone 17e after restoring its content size to Medium.

## 2026-11-29 Version 1.3, build 50

Includes the food brand name cleanup; the Worker brand cleanup is live as version `6e412479`. TestFlight only.

## 2026-12-01 Version 1.3, build 51

Adds camera meal capture, packaged-food photo search, and native meal review. Merge `41c15ed2`, release commit `923694e3`. Validation: Oxlint clean, Worker check and 123 tests passed, formatting and Release build passed, unit suite 393/393 and `MealPhotoUITests` 15/15 passed. Internal TestFlight upload succeeded; no App Review submission or App Store metadata changes.

## 2026-12-02 Version 1.3, build 52

Includes the Today ring whole-number display fix and build 51 camera-card fixes. Validation: formatting and quality build passed; unit suite 393/393 and `MealPhotoUITests` 19/19 passed, with the fractional-food Today scenario 1/1. TestFlight upload succeeded at 22:35 CST, build upload ID `1e591bfb-cec2-46b8-9547-73288fd7ba5b`; no App Review submission or TestFlight group changes.

## 2026-11-25 Streak milestones, phase 1 (on device)

Free for everyone, no backend. A pure `LoggingStreakSummary` gives current and best streak, total logged days and four weeks of day states. A day counts only if an entry was created by the end of the following day (late food is saved but does not count). Each Monday-to-Sunday week has one flex day, marked ahead or used automatically on the first settled miss; it bridges the streak without adding to it. Badges at 7, 30, 90, 180 and 365 days are permanent (a persisted highest threshold survives deletions). New: ring-style medallions, a rosette on the Today streak line, a Milestones card in Insights with a flex day menu, a celebration sheet after a log save, and an onboarding screen before the Pro step. Flex marks and badge state use UserDefaults and ride in backups; `createdAt` is non-optional and preserved by backup, so restored history is not wiped. Validation: `make quality-build` and `make quality-format-check` pass; the macOS ImageRenderer confirms distinct 180- and 365-day medallions. Simulator XCTest attempts ended at `BUILD INTERRUPTED` before tests ran; the iPhone 17 remained locked by another task and repaired iPhone Air also could not execute tests, so the XCTest and E2E screenshot checks remain open. Convex sharing, leaderboard and privacy copy are phase 2.

## 2026-11-25 Dashboard tutorial finish redesign

The completion recap now sits directly on the dimmed scrim above a pinned Done action, which morphs from the two tutorial controls. The finish message scrolls independently at accessibility sizes; Done retains VoiceOver focus and success feedback. Build and format checks pass; unit tests pass 263/263 with StoreKit excluded.

## 2026-11-25 Dashboard tutorial redesign, round 7

Step captions and both actions now share one inset Liquid Glass panel. Completion grows that same panel into the recap card, with the actions merging into its Done button. Accessibility-size content scrolls inside the panel while actions stay pinned; spotlight positioning, gestures, skips, success feedback, and Done focus remain intact.

## 2026-11-25 In-app support and rating timing

Added a Settings support form that sends only its category, message, optional reply email, app/build, iOS version, and device model; failed sends preserve the draft. Added a support Worker with strict validation, 16 KiB request limit, five-per-hour IP rate limit, and email delivery, plus the website privacy disclosure and App Store privacy-label guidance. Rating requests now also qualify after three consecutive logging days while retaining the existing usage, version, spacing, idle, and paywall gates. Cloudflare deployment and DNS remain owner steps. Build, format, worker checks (5/5), web check, links, and targeted Worker lint pass; simulator tests stalled before reporting a test result.

## 2026-11-24 MACROS Pro feature cards
- Paired feature cards now share the tallest card’s row height, including context-reordered rows.

- Replaced the Pro benefits list with contextual feature cards and small SwiftUI chart/ring visuals. Added the same purchase experience as an optional onboarding step after goals and before reminders; existing Pro users skip it and free users can continue without purchasing.
- Validation: quality build and formatting passed, 263 non-StoreKit unit tests passed, and PurchaseStoreStoreKitTests passed 24/24 on both release and feature branches; real-price UI captures verified onboarding, contextual/general paywalls, dark mode, and AX XXXL.

## 2026-11-24 Dashboard tutorial redesign, round 5

The completion card now fits its standard-size content and stays above the safe area. At AX XXXL, completion details scroll inside the card while Done stays pinned; step captions sit clear of their active spotlight. Verified on iPhone Air and 17e with six UI capture flows, frame assertions, build, format, and 263/263 unit tests (StoreKit excluded). Screenshots are on `transfer/tutorial-redesign-2026-11-24` under `tutorial-redesign-r5/`.

## 2026-11-24 Dashboard tutorial redesign, round 3

The first-run tutorial now uses only two dashboard-matched floating controls, Skip Tutorial and Skip Step. Spotlighted gestures and taps advance the walkthrough directly; the Sharing return step spotlights Back. The recap animates in with its own full-width Done button and VoiceOver focus. AX XXXL macro steps focus Protein, Carbs, and Fat individually. Final light/gesture, skip-step, dark, and AX XXXL capture flows passed on iPhone Air and iPhone 17e. Build and format checks pass, with 263/263 unit tests passing (StoreKit tests excluded).

## 2026-11-23 App Store creative assets

Prepared fresh build-39 creative assets and a six-image screenshot set for later App Store use. The screenshot set uses a consistent pale background, large benefit caption, and enlarged phone screen bleeding off the bottom. Apple-safe header/search formats and screenshot sizes were checked with sips; full-size exports and captures are in ignored `build/evidence/2026-11-23-appstore-creative/`. Captures use synthetic data. The 1.0 listing was not changed or uploaded; the share-choice screen was omitted because no synthetic connected participant was available without remote writes.

The six-image screenshot set was recaptured separately from current `origin/main` as Debug version 1.1 (40) on iPhone Air at 9:41, with the sixth beat showing Daily Goals in Settings. Exports use 1260 × 2736 and 1179 × 2556; the build-39 header and search creative above remain unchanged. App Store Connect was not accessed.
## 2026-11-23 Version 1.1, build 40 preparation

- Prepared the 1.1 release from current `main`, with version 1.1/build 40 on the app and widget and build 40 on test targets.
- What's New highlights unified food search, saved meals, scan review, saved-food Undo, weight units, share-card formats, per-person food sharing, and shared-person widgets. The copy is in [the listing draft](docs/app-store/listing.md).
- Verified the 1.0 hotfix's IAP-loading changes are already present in `main`; no port was needed. The reviewed `PurchaseStore` retry behavior is retained, with later main changes limited to server-verified purchase submission and UI-test fixture integration.
- Validation: Swift format, StoreKit catalog, Debug and Release builds, Markdown links, and 287/287 unit tests passed. The full UI suite had 17/18 pass; the camera test passed once in isolation on iPhone 17, but a later full run lost the app during a measured swipe, and an isolated iPhone 17e run failed before measurement because the inline editor did not appear. UI coverage remains unresolved. Story export passed after scoping OCR to the macro row, avoiding a full-height Vision false negative.
- Archived version 1.1/build 40 from the release worktree on 2026-11-23 and uploaded it to App Store Connect for TestFlight; Xcode reported “Upload succeeded” and “Uploaded package is processing.” Archive: `~/Library/Developer/Xcode/Archives/2026-11-23/MACROS-build40.xcarchive`. No App Review submission was made. The exact-build submission check remains pending.
- Build 41 replaces build 40 with the updated rings app icon; archived at `/Users/juan/Library/Developer/Xcode/Archives/2026-11-23/MACROS-build41.xcarchive` and uploaded successfully to App Store Connect for TestFlight (“Uploaded package is processing”). No App Review submission was made.

## 2026-11-11 App Review IAP product loading

PurchaseStore now loads App Store products after launch and again when the app returns active, retries an empty, partial, failed or timed-out request up to three times (1 s and 3 s backoff, 15 s hard deadline per try that does not wait for a stuck StoreKit call), keeps partial results, and shares one request between overlapping loads. A cancelled load never writes state once a newer load starts. The paywall's plan rows and button show "Loading…" during automatic retries and say "Unavailable" only after loading ends without the product. Each try logs requested and returned IDs and the error; storefront and App Store environment are logged off the retry path. No user data is logged. Sol reviewed it twice; its four findings and one follow-up were fixed. Validation on `0711212`: StoreKit suite 24/24, serial unit suite 263/263, UI 18/18, build and format checks pass. The simulator could not reach the Apple sandbox (it stayed in the Xcode StoreKit environment), so live product loading still needs a TestFlight check. Build 37 was uploaded without authorization from an earlier, unreviewed state of this work and must not be submitted. See [evidence](docs/evidence/iap-load-hardening/README.md).

## 2026-11-10 TestFlight build 36

Version 1.0 build 36 was archived from `bfce0a0` and uploaded (delivery `3cda1fab-a6ef-41b7-a7ff-ac550ed27402`, 19:38 CST). It adds the Share sheet polish and the camera details typing fix to build 35. Archive checks matched build 35: version 36 in the app and widget, entitlements, the photo add string, and no UI-test fixture code. Processing and tester groups are owner steps in App Store Connect.

## 2026-11-10 UI test phone layout and shared source membership

`CameraDetailsPerformanceUITests` failed on iPhone 17e because the phone's inline editor is a fixed-height list: the nutrient rows, including Protein, sit below the fold and are not in the accessibility tree until scrolled. The test now scrolls the editor to reveal Protein before measuring and uses the runbook's 90-second allowance. App behavior is unchanged. The app target also compiled `Shared/MacroSummaryText.swift` and `Shared/WeightUnit.swift` twice; both are now excluded from the root group, so each compiles once per target and the widget keeps them through the Shared group. Validation: UI scheme 18/18 on iPhone 17e, unit suite 263/263 on iPad Air with the StoreKit class excluded.

## 2026-11-10 Camera details typing lag

Typing in the camera result's inline Details editor re-ran the whole camera sheet, its result panel, the Form and all ten nutrient rows about four times per keystroke, because the editor binding wrote identical values and `FoodLogEditorState` was not `Equatable`. It is now `Equatable`, so identical writes are skipped: while typing five digits, editor and Form body evaluations dropped from about 5 each to 0 and nutrient row evaluations from 52 to 0, and main-thread time fell from about 350 ms to about 100 ms (iPad Air simulator, Debug). Keyboard appearance is still about 800 ms of main-thread work because the card height and Form re-lay out with the keyboard; left for an owner device check. A UI performance test records the flow without a threshold. See [evidence](docs/evidence/camera-details-perf/README.md).

## 2026-11-10 Share sheet polish

The "Post an image" sheet now has a system close button instead of "Done", a larger preview (309 pt on iPhone 17e) with the pickers, caption field and Copy caption visible without scrolling, a smooth size and detail change, a success haptic on copy, and a "Caption copied" note that fades in on the Caption header. Native first: no haptic on the pickers, no spinner in the Share button (it is only disabled while rendering) and no style on the toolbar Share Menu. Keyboard overlap is unverified on the simulator. UI 17/17 and unit 263/263 on the 17e; see [evidence](docs/evidence/unified-sharing/README.md#round-3-polish).

## 2026-11-10 Share menu and full height sheet

Owner feedback on build 34: Home's share button now opens a menu with "Post an image" and "Live sharing". "Post an image" opens the Share sheet, which now opens at full height; the "Share with a person" row is gone from it. "Live sharing" opens the Sharing dashboard (Pro with sharing on, subtitle "With N people") or setup. See [evidence](docs/evidence/unified-sharing/README.md#round-2-menu-and-full-height). Shipped as version 1.0 build 35 from `9d476e7` (delivery `bc0cf2fb-44a4-44f4-b396-566ca7978db0`, uploaded 13:43 CST).

## 2026-11-10 TestFlight build 34 and weekly pace labels

Weekly pace labels now show true values: 0.25 / 0.5 / 0.75 kg and 0.55 / 1.1 / 1.65 lb per week. They had been rounded half-to-even to one decimal place (0.2 / 0.5 / 0.8 kg); the pace math was unchanged. Version 1.0 build 34 was archived from `4d274ac` and uploaded to App Store Connect (delivery `cdee4f3d-2ba5-4195-a4a6-6a51e9657af4`). It includes the Share sheet, saved-food delete with Undo, the Pro legal links and the AMDR macro presets. The release build has the HealthKit and app group entitlements and the photo add-only usage string, and it contains no UI-test fixture code. Processing, tester groups and What to Test are still owner steps in App Store Connect.

## 2026-11-10 Share sheet and person row

Home's share button now opens a Share sheet instead of sharing straight away: a live preview, Story (1080x1920), Post (1080x1350) or Square (1080x1080), detail Rings, Macros (default) or Full, and a caption ("My macros today, tracked with MACROS. macrosios.com") that is copied when Share is tapped. A "Share with a person" row opens the Sharing dashboard with the number of connected people (Pro with sharing on), or setup otherwise; offline never blocks the image. Food names never appear. Save Image saved nothing on the simulator until `NSPhotoLibraryAddUsageDescription` was added. Validated with a new XCUITest target on fixtures (7 red, then 11 green) and 262 unit tests; see [evidence](docs/evidence/unified-sharing/README.md).

## 2026-11-08 Website Learn hub

The header's Guides and Blog links are now one Learn link to a new `/learn/` page, which lists published guides and blog posts in two groups with links to each full index. Learn is marked current on `/learn/` and on every guides and blog page; their URLs are unchanged. The guides and blog indexes and every article's closing line now link to the other section, and the footer's Company group adds Learn. The page has its own title, description, sitemap entry, breadcrumb, and social image. Not deployed.

## 2026-11-08 Website brand lockup

The header and footer logos now read "MACROS" with "Nutrition Tracker" beneath it, at the same visible width. A shared inline SVG gives both lines one `textLength`, so the width holds at every text size and zoom without client JavaScript; the subtitle is inset by the wordmark's larger side bearings. Measured ink widths matched to 0.13px or better at 320, 390, and 1280px, 200% text, and light and dark, and stayed within 0.5px across seven installed Windows fonts. The brand links are named "MACROS Nutrition Tracker home". Social images add the subtitle under the wordmark, scaled to the wordmark's ink width (`macros-rings-3`); their final Helvetica look still needs a macOS build. Not deployed.

## 2026-11-07 USDA v1 nutrition basis

v1 USDA search, packaged search, and details now reuse the v2 normalizer. FDC Branded nutrients are per 100 g or per 100 ml by serving unit, and are now scaled to the label's gram or ml serving, so build 23 shows per-serving values (2026852: 519 → 270 kcal per 52 g, matching the printed label). Volume servings (`MLT`, `ml`) never get `gramsPerServing`, so beverages and oils are not gram-loggable at an assumed density of 1. A Branded record with an unknown unit or size keeps its unscaled values on a "100 g or ml" serving without grams, and Foundation, SR Legacy, and Survey records stay "100 g". This also changes v2, which gave volume foods a 100 g serving. `GRM` now counts as grams for v1 and v2, and gram serving text without a household serving renders as "<size> g" whatever the upstream spelling. v1 values are rounded and its names and brands are display-cased like v2, so v1 details now produce the same repair key as v2 search; before, only some v2 foods (100 g servings with values unchanged by rounding) matched. Foods saved by older builds through v1 match only when the new fields happen to agree; otherwise repair marks them not repairable. The USDA v1 cache keys and the v2 USDA source-page key carry a basis version so a deploy does not serve 24 h of stale values; Open Food Facts and barcode keys are unchanged. Worker tests, runtime QA, Convex integration, and lint pass; the round 2 live `DEMO_KEY` check hit the hourly quota, so captured FDC JSON was replayed instead. Not deployed. See [evidence](docs/evidence/usda-v1-basis/README.md).

## 2026-11-07 Saved food Undo: cross-provider duplicates and VoiceOver countdown

Undo now refuses to restore an external saved food when the same product was saved again through the other lookup provider. It matches by external product ID or by barcode across `barcodeLookup` and `searchLookup`, using the existing Open Food Facts barcode aliases, so 12- and 13-digit forms of one barcode match. Before, a USDA food deleted, rescanned through Open Food Facts, then undone was inserted as a duplicate. VoiceOver is now part of the Undo countdown's task identity: turning it on mid-countdown keeps the banner, and turning it off starts a fresh 5-second countdown instead of leaving the banner up for good. E2E ran red then green through a loopback fixture for the lookup proxy and a photo-picked barcode; it also covered AX5 layout and Undo failures on Add Food and the meal picker. Format, build, and 262 iPad tests pass. See [evidence](docs/evidence/delete-saved-foods/README.md).

## 2026-11-07 Undo for deleted saved foods

Deleting a saved food now shows a "Deleted ‹name›" banner with Undo for 5 seconds, on untinted Liquid Glass. Undo re-inserts the exact row (same UUID, every field, timestamps, `searchableText`) and refreshes Add Food, the meal picker (re-selecting the food if it was selected), and Settings. Only the latest delete can be undone. The countdown pauses during error alerts and is off under VoiceOver. Root cause of a crash on a full swipe of the last row: `role: .destructive` deletes the UIKit item before the data changes, so a failed save or empty-state row crashed. The swipe is now a red-tinted plain button. A DEBUG-only launch hook forces delete or restore failures for E2E. The evidence script now hashes every column of every log entry and meal snapshot, preserving NULLs. E2E covered full swipe, last rows, repeated deletes, forced failures on all three surfaces, the VoiceOver Delete action, meal-guard updates, meal history, and re-adding an external food. Format, build, and 262 iPad tests pass; iOS 26 was not run (only the iOS 27 runtime is installed). See [evidence](docs/evidence/delete-saved-foods/README.md).
## 2026-11-07 Delete saved foods

Added a native trailing swipe-to-delete for saved foods in Add Food's On Device list, the meal builder's food picker, and Settings' saved food lists. Common seed foods and foods used by saved meals offer no action; their existing editor still explains the meal block. Log entries and logged meals are snapshots with a plain food ID, so deletion leaves diary history, totals, widgets, Health sync versions, and shared-day data unchanged. E2E store digests matched before and after deletes; format, build, and 262 tests pass. A confirmation-dialog first draft crashed UICollectionView and was replaced. See [failure modes and evidence](docs/evidence/delete-saved-foods/README.md).

## 2026-11-07 AMDR macro presets

Moved the goal calculator presets inside the adult AMDRs (protein 10–35%, carbs 45–65%, fat 20–35%): Balanced 30/40/30 → 20/50/30, High protein 40/30/30 → 31/47/22, and Low carb 35/20/45 → renamed Higher fat at 20/47/33, keeping the stored raw value `lowCarb` so existing profiles and backups decode. The edge presets stop a few points inside the limits because 5 g rounding moves saved shares by up to about 2 points; a replay of every target from 1,200 to 4,500 kcal finds none outside the AMDR. Saved goals change only when the user taps Continue. The macro goals guide, AMDR chart, calculator steps, and launch post now use the new presets and worked example (130/320/85 g); the website needs a separate deploy. See [evidence](docs/evidence/amdr-macro-presets/README.md).

## 2026-11-06 Website feature screenshots

Revised the crops to fill continuous cover frames without letterboxing. Logging extends its sampled app background; Privacy starts at food rows; Portion uses the compact scan-review controls; Widgets shows only the medium personal widget on real wallpaper. Four reduced-motion 2× captures, web checks, nine Worker tests, build and lint pass; desktop AVIFs total 77,398 bytes.

Replaced the six home feature glyphs with deterministic app screenshot crops and responsive AVIF/WebP images, preserving copy and motion. Personal widget crops exclude shared data. Web checks, nine Worker tests, build, lint, and six viewport/theme captures pass; desktop images total 58 KB at 1×. See [crop rectangles and visual evidence](docs/evidence/web-feature-images/README.md).

## 2026-11-05 StoreKit test timing

Stabilized StoreKit test delivery/reset ordering, moved Ask to Buy test IPC off the main actor, and retained cold legacy-refresh coverage without changing app entitlement behavior. Legacy publication timing reproduced; the historical Ask to Buy timeout's blocking site remains unproven. Validation: ten independent 15/15 StoreKit passes, 262/262 remaining tests, formatting, build, and catalog checks pass. See [evidence and same-process stress limitation](docs/evidence/storekit-test-timing/README.md).

## 2026-11-05 Apple configuration paths

Moved the three Info plists and StoreKit catalog to `config/apple/`, updating Xcode, the shared scheme, validation tooling, and active docs without changing configuration contents or source. Validation: build, plist/settings, StoreKit config, lint, formatting, links, bundle parity and 262 tests pass; Xcode 26.4 StoreKit tests execute zero tests because the iPad destination is unavailable, reproduced on unchanged `a12f579`.

## 2026-11-05 Repository cleanup

Corrected tooling/purchase docs, split scoped instructions, moved development guides and status-indexed plans, and archived old history. Removed approved old evidence media while retaining build-33 captures and text reports; untracked personal scheme metadata. Linux-only quality CI and the rule migration checklist are in the [cleanup record](docs/repo-cleanup-plan.md). Native/web and offline checks pass; no release/device gate was closed.
