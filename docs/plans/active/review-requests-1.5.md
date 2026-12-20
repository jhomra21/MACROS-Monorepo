# Review requests for 1.5

Status: planned 2026-12-20, owner decisions recorded. Not started. MACROS had 0 App Store ratings that day.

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
