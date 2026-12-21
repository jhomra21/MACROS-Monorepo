# Review Prompt Failure Modes

Written before the code for [review requests for 1.5](../docs/plans/active/review-requests-1.5.md). Each line is covered by a unit test in `ReviewPromptEligibilityTests` unless it says E2E or UI.

## Slot (once per major.minor, 90 days apart)

- A patch release (1.5.1) asks again after 1.5 asked. Unit.
- A legacy stored value that is a full version ("1.4.2") must count as the 1.4 slot, so 1.4.3 does not ask and 1.5.0 can. Unit.
- A two-part ("1.5") and a three-part ("1.5.0") version share one slot. Unit.
- An empty or unreadable app version asks. It must not. Unit.
- A request 89 days ago asks; 90 days ago may ask. Unit (boundary).
- A clock set backwards (last request in the future) must not ask. Unit.
- No stored date but a stored slot for this version does not ask. Unit.

## Moments

- An ordinary log that does not complete a goal asks. Unit (pure crossing rule), E2E (b).
- A second log the same day, after the goal was already met, asks. Unit, E2E (b).
- A log that leaves calories and protein both already met asks. Unit.
- A goal of 0 (not set) counts as met by any log. It must never be a moment. Unit.
- Crossing is judged from today's totals before this log (totals now minus the logged entry), so edits and deletes made earlier the same day cannot hide or fake a crossing. Unit.
- A log that is not for today (past day) is judged as no change to today. Unit (zero added).
- A log of zero calories and zero protein while already below goal asks. Unit.
- Calories and protein cross on one log, or one after the other the same day: each crossing is a moment, but the first request records the slot, so only one request happens. Unit (slot) and E2E.
- The 7-day streak sheet closing asks; any other badge or the sheet opening does not. Unit.

## Floor

- A brand-new user who hits a goal on day one asks. Unit (fewer than 3 logged days).
- 3 distinct logged days in the last 90 asks; 2 does not. Unit.
- Many entries on 2 days (old rule would count) must not pass. Unit.
- Entries older than 90 days do not count toward the floor. Unit.
- Entries dated in the future do not count toward the floor. Unit.

## Session problems

- A failed meal photo estimate, a food search error, or a purchase or restore error earlier in this process still lets a request through. Unit (rule input), E2E (d).
- The flag survives a relaunch. It must not: memory only.
- A cancelled search or scan, or a "not food" or "unclear" answer from the estimate, is not a failure. Review of the code: only the thrown error path sets the flag.
- A purchase the user cancels is not an error. PurchaseStore only sets `feedback = .error` on real failures.

## Blockers that stay (existing, not rewritten)

- Asks while any sheet, paywall, share sheet, What's New, home screen guide, or the streak celebration is up. Existing idle-Today wait; E2E (a) and the existing UI classes.
- Asks during onboarding or the dashboard tutorial. The tutorial counts as not idle; onboarding runs before AppRootView exists. UI (FirstRunUITests).
- Asks while the scene is inactive. Existing `scenePhase` gate.
- A pending request survives leaving Today and fires after two quiet seconds. Existing; E2E (a).
- A request is recorded (slot and date) only when it is about to be made. Review of the code.

## Day complete card (1.5)

- A review request lands on top of the day-complete or any moment card. It waits while a moment card shows, then asks after its own two idle seconds. Unit (`canRequestNow`), E2E. See [day complete failure modes](DayCompleteTests.md).

## Reinstall (Pro)

- A paying user sees the paywall after reinstall because the first entitlement read is empty or slow. See the finding in the plan: no code path presents a paywall by itself after the app starts, and a late read flips the open paywall to its success view. No change; documented in the plan.
