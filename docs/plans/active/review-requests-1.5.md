# Review requests for 1.5

Status: implemented 2026-12-21 on `feat/review-requests-1.5` (PR open, not merged, not released). Items 1 to 3 are code and tested; item 4 (reinstall Pro) was investigated and needs no code change (finding below). Still open: the sandbox-account reinstall check on a real device, and a TestFlight build to see the prompt (development builds only show it). MACROS had 0 App Store ratings on 2026-12-20.

Ships in 1.4.3 (build 77), not 1.5: the per-minor-version slot means 1.4.3 shares the 1.4 slot with earlier 1.4.x requests.

## Implementation notes (2026-12-21)

- `ReviewPromptEligibility` is pure: slot (`slot(forVersion:)`, major.minor; a legacy stored full version maps to its minor), 90-day gap, floor of 3 distinct logged days in the last 90, no session problem. `completesGoal` and `isMoment(afterClosing:)` are the two moments.
- `ReviewPromptModifier` listens for `.didSuccessfullyLogFood` (now carrying the logged entry's id) and judges the crossing from today's totals minus that entry, so edits or deletes earlier the same day cannot fake or hide it; the 7-day sheet closing comes from `streakCelebration` going from `.oneWeek` to nil. The 2 s idle Today wait and every blocker are unchanged.
- `ReviewPromptSession` is the in-memory session flag. It is set where a meal photo estimate throws (`MealPhotoSession.scan`), where a food search throws (`FoodSearchSession`), and, without touching `Features/Purchases`, when `PurchaseStore.feedback` becomes an error (observed by the modifier). A search error also covers an offline phone: a person whose search failed gets no request that session.
- `reviewPromptedAppVersion` now stores the major.minor slot.
- Tests: failure modes in `cal-macro-trackerTests/ReviewPromptTests.md`, 22 unit tests in `ReviewPromptEligibilityTests`, 4 E2E scenarios in `ReviewPromptUITests`. Evidence and repeatable steps: `build/evidence/2026-12-21-review-requests/README.md` (local, ignored).

## Reinstall Pro finding (item 4)

Failure mode considered: on the first launch after a reinstall, `Transaction.currentEntitlements` is empty or slow, `AppEntitlements.hasPro` stays false and a paying user meets the paywall.

- `AppEntitlements.hasPro` is in memory only and starts false on every launch; the app never caches a previous Pro state, so an empty first read cannot downgrade anything. `PurchaseStore.start()` reads entitlements once after `launchState.start()`, and again whenever `Transaction.updates`, `Status.updates` or the scene becoming active fires.
- No path presents a paywall by itself. Every `ProPaywallSheet` is behind a user tap (locked rows, Insights ranges, the meal photo trial offer, sharing invites) or, in onboarding, the Pro trial page. The trial page already skips itself when `hasPro` turns true. An open paywall already swaps to its "Done" view when `hasPro` becomes true, so a late read corrects itself on screen. The meal photo trial counter lives in AppStorage and resets after a reinstall, so a reinstalled paying user is not blocked from scanning.
- The widget writes `denied` from the first read; it returns to `allowed` on the next read. That is the only place a slow or empty read shows for longer, and it is bounded by the same events.
- Residual risk, not a code bug: if StoreKit has no entitlement on a new device until the user restores, the Restore button handles it. A real-device check on a sandbox account is still open.
- Decision: no change in `Features/Purchases` (so no real-device price check is needed because of this work).

Research and Apple sources: `build/evidence/2026-12-20-review-prompt/research.md` (ignored, local). Rules that bind this work: Guideline 5.6.1 (only Apple's review prompt, no custom prompts), 5.6.3 (no manipulation: no rewards, no "5 stars" copy, no filtering who can review), and `RequestReviewAction` (never from a button tap; buttons use `https://apps.apple.com/app/id6767565938?action=write-review`).

## Owner decisions (2026-12-20)

1. **Frequency.** Ask at most once per minor version (1.5, 1.6; patch versions reuse their minor's slot) and at least 90 days after the last request. Replaces "once per version, 14 days".
2. **Moments.** Ask only after one of these, then wait for an idle Today as today's code already does:
   - the log that completes the day's calorie or protein goal;
   - closing the 7-day streak celebration.
   The current "5 entries over 3 days, or a 3-day streak" rule is removed. Keep a minimum-use floor so a brand-new user who hits a goal on day one is not asked (proposal: at least 3 distinct logged days in the last 90; confirm in review).
3. **Skip after a problem.** No request in an app session that had a failed meal photo estimate, a food search error, or a purchase or restore error.
4. **Reinstall Pro check.** A paying user who deletes and reinstalls must never be shown the paywall as if they had not paid. Check how `PurchaseStore` and `AppEntitlements` behave when the first `Transaction.currentEntitlements` read after a reinstall is empty or slow; fix if Pro can flash off.

Not chosen: a "Rate MACROS" link on the streak sheet, daily App Store review replies. The Settings > About link stays as is.

## Files

- `cal-macro-tracker/App/ReviewPromptEligibility.swift`: pure rule (version slot by major.minor, 90-day gap, moment, floor, session problems).
- `cal-macro-tracker/App/ReviewPromptModifier.swift`: listens for the two moments instead of every successful log; keeps the idle-Today wait and every existing blocker (sheets, paywall, share, What's New, tutorial, streak sheet).
- Session problem flag: set by the meal photo, search and purchase error paths; in memory only, cleared on next launch.
- `cal-macro-trackerTests/ReviewPromptEligibilityTests.swift`.

## Testing (owner rules: failure modes first, failing tests first, E2E preferred)

Write the failure modes before code:
- asks on a patch version after asking on its minor;
- asks within 90 days;
- asks on an ordinary log that does not complete a goal;
- asks on day one;
- asks in a session after a photo, search or purchase error;
- asks while any sheet, paywall, share sheet or celebration is up;
- asks during onboarding or the dashboard tutorial;
- a paying user sees the paywall after reinstall.

Then failing unit tests for the pure rule, then the code. E2E: extend the existing review-prompt timing method (`docs/evidence/review-prompt-timing/README.md`) on a simulator with Debug (`requestReview` only shows in development builds, never in TestFlight), recording the goal-completion and 7-day-streak moments and a session with a forced photo error. Reinstall check on a sandbox account on a real device.

## Release notes

1.5 gets a What's New card only if it also ships a user-facing feature; this change alone is not one.
