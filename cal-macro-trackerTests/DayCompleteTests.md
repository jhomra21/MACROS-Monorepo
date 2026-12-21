# Day Complete Failure Modes

Written before the code for part B of [retention for 1.5](../docs/plans/active/retention-1.5.md). Each line is covered by a unit test in `TodayMomentsTests` or `ReviewPromptEligibilityTests` unless it says E2E. E2E lives in `TodayMomentsUITests` and `ReviewPromptUITests`.

Rule (owner answer 2026-12-21): calories inside 90% to 110% of the calorie goal, and protein at or above the protein goal. A protein goal of 0 means calories alone decide. A calorie goal of 0 means the day is never complete.

## Rule

- Calories at 89% or 111% of the goal are not complete; 90% and 110% are. Unit.
- Calories on target but protein below goal is not complete. Unit.
- Protein at goal but calories outside the band (low or 160%) is not complete. A huge overshoot is never "done". Unit.
- Calorie goal 0 is never complete, even with protein met or no goals at all. Unit.
- Protein goal 0 with calories in the band is complete, and it does not shine the protein ring. Unit.

## Card

- It fires twice in one day (edit down, edit up). The seen key `complete:<day>` latches it, and the finish line is live. Unit.
- It fires on open for a day that was already complete. The open-time baseline marks it seen, so no card; the finish line still shows. Unit, E2E.
- One log gives one card, not three: marking it seen also marks `balanced:<day>` and `protein:<day>`. Unit, E2E.
- A protein-only crossing (calories not in the band) still shows the protein card; day complete does not replace it. Unit, E2E.
- A balanced macro day with calories out of the band still shows the balanced card. Unit, E2E.
- It shows together with the Monday recap. Day complete wins, and the recap is not burned: its seen key stays unset so it shows on the next quiet moment. Unit.
- It shows for a past day being viewed or a backfill. The slot only presents while Today is shown and quiet. Existing slot tests, E2E.
- It lands on top of the badge sheet or a tip. The card waits for a quiet Today. Existing gate, E2E (badge day).
- Copy reads as a lockout or pressure. Title "Day complete.", detail "Calories and protein are both on target. That is a wrap for today." No streak mention. Unit.

## Finish line

- The line stays after a delete drops the day below goal. It is derived from today's totals on every render, never stored. E2E.
- The line hides or disables Add Food, or pushes people to stop eating. It never touches logging; wording is "Goals met today". E2E (Add Food stays tappable).
- The line shows for a day that is not today. It sits under today's rings and is checked against today's totals only. Review of the code.
- VoiceOver misses the card. The slot announces it through the existing announcement path. Review of the code.

## Sound and haptic

- Sound plays with the setting off, or repeats on a re-render. It plays once, from the same slot code that marks the key seen, and only with the setting on. E2E (count stays 1).
- Reduce Motion: the card uses the existing reduce-motion animation and the ring shine is skipped inside the ring. Review of the code; not run in UI tests (the simulator setting cannot be set from XCUITest).

## Review request

- The review request lands on top of the card. It waits while a moment card shows, then its own two idle seconds. Unit (`canRequestNow`), E2E.
- A day-complete log on a badge day: badge sheet first, then the card, then the review request. E2E.
