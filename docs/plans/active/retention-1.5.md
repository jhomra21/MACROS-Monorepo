# Retention for 1.5

Status: proposed 2026-12-21, not started. Plan only; no app code changes in this task. Owner decisions 2026-12-21: 1.5 ships three things (A weekly recap, B day-complete moment, C retention counts) and gets one What's New card built around them. Pairs with [review requests 1.5](review-requests-1.5.md), which ships in 1.4.3 and already reacts to the same goal crossing.

Owner answers 2026-12-21: (1) day complete = calories within 90% to 110% and protein at or above goal; (2) keep the Monday recap for last week; (4) send day 0 as well as days 1, 7 and 30; (6) recap, day complete and the weekly notification are all free. The other open questions use the recommended answers unless the owner changes them.

## 1. Goal and funnel

| Item | Moves | How |
| --- | --- | --- |
| A Weekly recap | D7, D30 logging; ratings | A reason to open the app on a fixed day and a plain, honest look back. The week is the unit people reflect on; the streak (already present) covers the daily unit. |
| B Day complete | D1, D7 logging; ratings; conversion | A finish line: the day ends in "done", not in an open ring. A reward tied to the real action (hitting the goal), never random. Also the best moment to ask for a review (already wired). |
| C Retention counts | Nothing directly; makes D1/D7/D30 visible | Today there is no cohort retention number. Without it, A and B cannot be judged and the 1.5 bet is a guess. |

Design rules (owner research): reward tied to the real action; the small routine (log anything keeps the streak, already true with flex days) stays separate from the bigger goal; reminders tied to the person's own intention; a clear finish line; measure repeat logging, not app opens. Not allowed: guilt or shaming copy, fake urgency, lockouts, paid continues, social debt, random rewards. A quiet week is never shown as a failure.

## 2. What already exists (read before building)

- `Features/Dashboard/WeeklyRecap.swift` already builds a recap: days logged, average calories, days protein goal met, weeks run Monday to Sunday, **shown on Mondays for last week** (`TodayMomentSlot.dueRecap`, seen key `recap:<weekStart>`, `UITestFixture.forcesMondayRecap`). A is therefore an upgrade of this card, not a new feature, and it keeps the Monday timing (see section 3). It adds calorie-goal days, the streak, and an optional Monday notification that opens it.
- Another task is making a tap on any Today moment card (except the first-log card) open Insights. This plan assumes that exists: the recap and day-complete cards get it for free and need no tap handling of their own. The recap notification uses its own open request (section 3).
- `Features/Dashboard/TodayMoments.swift` has `balancedDay` (all macros in 90% to 110%, `MacroGoalRange`) and `proteinGoal` moments, a seen-key store (`TodayMomentSeen`, 80 keys), and a goal baseline so a goal already met at open gets no card.
- `Features/Dashboard/TodayMomentSlot.swift` waits 1.2 s after any change, only when Today is quiet (`canShowTodayMoments`, no tip showing). `Features/Streaks/StreakCelebration.swift` presents the badge sheet 1 s after a log. `App/ReviewPromptModifier.swift` asks for a review 2 s after a goal-crossing log once Today is idle, using `ReviewPromptEligibility.completesGoal` (calories or protein crossing, at or above goal).
- `Features/Reminders/ReminderScheduler.swift`: one daily reminder is free, extra reminders are Pro; notification taps carry `userInfo["openRequest"]`, handled in `App/HomeScreenQuickActionSupport.swift`. `refresh` only removes ids starting `reminder.daily.` and `reminder.pro.`.
- `Features/Attribution`: `AttributionReporter` (background, never awaited, 3 launches or 48 h to resolve), `AttributionEventClient` (POST `/v1/attribution/events`, 10 s timeout, 400 final, everything else retried on a later launch), `AttributionStore` (UserDefaults), first launch time in `installAttributionState`. Worker: `worker/usda-proxy/src/attribution/*` (strict zod schema, Durable Object `AttributionLedger` with daily sums, 500 events a day cap, 365-day prune), report script `worker/usda-proxy/scripts/attributionReport.ts`.
- `Features/WhatsNew/WhatsNewRelease.swift` (`all`, checked by `tools/release/whats_new_check.py`).

## 3. A. Weekly recap

### Failure modes (write first)

1. Shows a recap for a week with no logs (a failure screen). `WeeklyRecap.make` returns nil for no days; keep that.
2. Shows twice for the same week (card, then a notification-opened card). Everything uses the one key `recap:<weekStart>`; opening from the notification marks it seen.
3. Week boundary wrong around DST, a time zone change or travel (a log at 23:30 counted in the next week). Use `today.resolvedCalendar` and `CalendarDay`, never UTC or raw `Date` math.
4. Counts a flex day or a planned day off as a logged day. Days logged means days with at least one entry; the streak is a separate number.
5. Calorie or protein "met" is computed differently from Today's rings or from B, so the recap and Today disagree. One shared function (section 4 rule) for both.
6. Goals changed mid-week: the recap judges all days against today's goals, not the goal that applied then. State this in the card ("against your current goals") or store per-day goals. Recommend the former for 1.5.
7. Unset goals (0) counted as met on every day. A goal of 0 never counts as met; with no goals set, the goal lines are left out and only days logged and streak show.
8. Notification arrives for a week with no logs (guilt-like). Schedule it only when the week so far has at least one log, and re-evaluate on every `ReminderScheduler.refresh`.
9. Notification body holds numbers that may be stale by the time it fires. Body is static ("Your week in MACROS is ready."), numbers live only in the card.
10. Tap opens nothing or opens Add Food (the existing `add-food` handler). Needs its own `openRequest` value and routing, and must work from cold start, background and while a sheet is open.
11. Recap card collides with the day-complete card, the badge sheet, the review request or the What's New card. See section 4 order.
12. Notifications denied or off: the Today card still works; no nag to enable them.
13. Recap rebuilt from `[LogEntry]` fetch every time Today appears (slow with years of history). Fetch one week only, as `dueRecap` does today.

### Behavior and exact rules

- Card: the existing `TodayMoment.weeklyRecap` row under the rings (glass card, dismissible, tap opens Insights via the other task). Today's lines are days logged of 7, average kcal against goal, and protein goal days. Add: calorie goal days ("Calories on target 4 days", same 90% to 110% band as B) and the streak ("Streak: 12 days"). Keep average kcal. Drop nothing that exists. No best day in 1.5 (open question 3).
- Week: Monday to Sunday, fixed, same as the streak card and the current recap. The locale's first weekday is deliberately not used, so the recap always covers the same seven days for everyone. (Open question 2.)
- When: unchanged. Monday, once, for last week, when last week had food (`TodayMomentSlot.dueRecap`, key `recap:<weekStart>`). The owner asked for a Sunday card. I recommend Monday instead: the card then covers a full finished week with no "week so far" caveat, it keeps the shipped behavior and its tests (`forcesMondayRecap`), and a Sunday evening card would compete with the day-complete card and the end-of-day review request on the busiest logging night. A Sunday card is about 1 day of extra work if the owner still wants it (open question 2).
- Days logged: distinct local days with at least one entry. Calorie day: calories inside `MacroGoalRange` (90% to 110%). Protein day: `MacroGoalRange.proteinGoalReached` (at or above goal). Streak: `LoggingStreakSummary.current` (flex days already applied).
- Edits and deletes: the card is computed from SwiftData when it is due, so changes made before it shows are included. Once shown and dismissed it is not redrawn, so a later edit does not change a seen card. Reopening Insights always shows live numbers.
- Backfilled logs for past days count (they are real entries). A log for a future day never counts toward the current week's recap.
- Reinstall: SwiftData is gone unless the user imported a backup; the recap uses whatever is on the phone. The seen keys live in UserDefaults and reset with the install, so a recap may show once more. Harmless.
- Multiple devices and sharing: data is per device; there is no sync. Sharing is unchanged and the recap is never sent to anyone.
- Notification: optional, off by default, a new toggle in `ReminderSettingsSection` ("Weekly recap, Mondays at 9:00", time editable). Id prefix `recap.weekly.<weekKey>`, so the existing removal loops do not touch it. Schedule the next 4 Mondays at most (no 64-limit pressure). Copy: title "Your week", body "Your week in MACROS is ready." No streak-at-risk language. Tap opens Today with the recap card due: a new `weekly-recap` open request that opens Today and forces that week's card even if its 1.2 s quiet wait has not passed (still not on top of a sheet), then the card's own tap goes to Insights.
- Free vs Pro: **free**. It is local math and one local notification that does not take a reminder slot (it is not a meal reminder). Retention is what we are buying with it; gating it behind Pro hides it from the people who most need a reason to come back, before they ever see Pro's value. The Pro boundary stays at multiple meal reminders and long Insights ranges.

### Files

`Features/Dashboard/WeeklyRecap.swift` (current week, goal days, streak, shared goal-day rule), `TodayMomentSlot.swift` (`dueRecap` stays Monday; add the notification-forced case), `TodayMomentCard.swift` (lines), `Features/Reminders/ReminderScheduler.swift` and `ReminderRefreshCoordinator.swift` (weekly recap schedule), `ReminderSettingsSection.swift` (toggle), `ReminderCopy.swift` (static strings), `App/HomeScreenQuickActionSupport.swift` and `AppOpenRequest` (new `weekly-recap` request), `App/AppStorageKeys.swift`, `App/UITestFixture.swift` (reuse `MACROS_FIXTURE_MONDAY_RECAP`).

### Failing tests first

Unit (`TodayMomentsTests`, `ReminderSchedulerTests`, new `WeeklyRecapTests`): the 13 failure modes above as cases, including a week across the DST change, a 23:59 and a 00:01 log, goals 0, flex day, no logs, notification-opened then Monday same key, schedule skipped with no logs, ids do not collide with `reminder.*`.

### E2E scenarios (repeatable artifacts)

Fixture-driven on an existing simulator (runbook lock first): (1) Monday with 5 logged days last week shows the card with the right numbers (days, calorie days, protein days, streak); dismiss; relaunch, not shown again. (2) Not Monday: no card. (3) No logs last week: no card. (4) Notification: schedule listing via a debug accessibility value shows one `recap.weekly.*` request only when the week has a log; tap simulated through the notification response path opens Today with the recap. Artifact: `build/evidence/<date>-retention-1.5/recap/README.md` plus at most five images; test names and fixture env values recorded in it.

## 4. B. Day complete

### Failure modes (write first)

1. Fires twice in a day (edit down, edit up). Latch it with seen key `complete:<day>`; the finish-line state is live, the celebration is once.
2. Fires on open for a day that was already complete (baseline). No card; the finish-line state still shows.
3. Fires when a goal is unset (0) or only one of the two goals is set. Rule below.
4. Fires on a past day being viewed or on a backfill. Celebration only for today, only while Today is quiet and viewed.
5. Stacks with the badge sheet, a `balancedDay` or `proteinGoal` card, the recap card, a tip, or the review request. One card, one order.
6. Celebrates a huge overshoot ("done" at 160% calories). Calories need the 90% to 110% band.
7. Review request lands on top of the card (review checks `isTodayIdle`, not the moment card). Review must wait while a moment card is showing (`TodayTipGate.isMomentShowing`) and then its 2 s idle.
8. Sound or haptic plays with sound off or Reduce Motion on, or repeats with a re-render. Reuse `CelebrationSound`, `onGoalMoment`, and `.sensoryFeedback` once, respect Reduce Motion.
9. "Done for today" state stays after the user deletes a log and drops below the goal. State is derived live, not stored.
10. The state reads as a lockout (hides Add Food) or as pressure to stop eating. It never hides or disables logging, and wording stays neutral ("Goals met today").
11. VoiceOver misses it. Use the existing announcement path (`announce`).

### Behavior and exact rules

- Complete = calories inside the 90% to 110% band **and** protein at or above the protein goal, both goals above 0. If the protein goal is 0 but calories are set, calories alone count (a person who turned protein off is not locked out of the finish line); if the calorie goal is 0 nothing is complete. (Open question 1.)
- New `TodayMoment.dayComplete`, first in `TodayMomentPlanner.candidates`. Marking it seen also marks `balanced:<day>` and `protein:<day>`, so one log gives one card, not three. This is a fit, not a replacement: `proteinGoal` still shows when protein is reached before calories, and day complete supersedes it only on the log that completes both. Like the other cards, a tap opens Insights (separate task, assumed). `balancedDay` still shows for a day where protein, carbs and fat are in range but calories are not.
- Order of everything after a log: badge sheet (1 s) goes first and holds the card back (card needs a quiet Today); then the day-complete card (1.2 s after quiet); then, only if still eligible, the review request 2 s after the card settles. The Monday recap and a day-complete card never show together: day complete wins, and the recap shows the next time Today is quiet that Monday (its seen key is not burned).
- Finish line: a small persistent "Goals met today" line with a checkmark in the Today header area (`LoggingStreakLine` neighbor), shown while the condition holds. Add Food stays available. Copy on the card: title "Day complete.", detail "Calories and protein are both on target. That is a wrap for today." No streak mention.
- Edits, deletes, backfill: live state follows today's totals; the celebration is latched. Entries for today logged late at night count for that local day.
- Time zones: uses `AppDayContext.today`; crossing midnight resets the state and the latch key is per day.
- Reinstall and devices: nothing stored beyond seen keys in UserDefaults; on a second device the card can show again for the same day. Harmless.
- Free vs Pro: **free**, same reason as A. It is the reward for the core action, and it is the strongest repeated reason to finish a day in the app.

### Files

`TodayMoments.swift` (case, planner, keys), `TodayMomentCard.swift` (copy, symbol), `TodayMomentSlot.swift` (wiring, `onGoalMoment`), `Features/Dashboard/DashboardScreen.swift` (finish-line line), `App/ReviewPromptModifier.swift` (wait while a moment is showing), shared helper in `MacroGoalRange` for the day-complete rule (used by A too), tests below.

### Failing tests first

`TodayMomentsTests`: rule table (both met, calories only, protein only, 89% and 111% edges, goals 0, only calories set), double-fire after edit, seen-key covers `balanced` and `protein`, baseline on open. `ReviewPromptEligibilityTests`: no request while a moment card shows.

### E2E scenarios

Extend `TodayMomentsUITests` and `ReviewPromptUITests`: (1) log up to calories then protein: one card, state line appears, sound log value set once; (2) delete the last log: state line goes, no second card on re-adding; (3) day already complete at launch: no card, state line shows; (4) day-complete log on a streak badge day: sheet first, card after dismissal, review request after; (5) Reduce Motion. Artifact folder as in A.

## 5. C. Retention counts

### Failure modes (write first)

1. Anything that could link to a person: no ID, no exact install date, no device, version or country in the body. Install cohort is a week, not a day.
2. Existing 1.4.x users get a new cohort when the 1.5 build first runs (their `firstSeen` is set late). Must not be counted. Track only installs whose first launch happened on 1.5 or later (store `retentionCohortWeek` at first run, only if onboarding was not yet completed).
3. Blocks launch or logging when offline or slow. Fire and forget in the background, 10 s timeout, never awaited by logging.
4. Retries forever, or re-sends after success. Per-day pending and reported sets, retry up to 37 days.
5. Counts a restore, import or bulk backfill as a day-N log. Only the single-entry log path (`.didSuccessfullyLogFood`) counts, by the day the person did the logging (now), not the entry's date.
6. Counts a day that did not happen after a clock change. Worker rejects a day N that is impossible for the cohort week at receipt date.
7. Retention events fill the shared 500 events a day cap and silently block purchase events. Use a separate counter and cap.
8. Sends before onboarding (the existing reporter also waits for it).
9. Event content leaks food: the body has no food, calories, goals or counts.
10. Privacy text says "none of this is sent" unless a trial or purchase happens. That becomes false.
11. Reinstall and second devices count as new installs (known bias; document it, do not try to fix it, because fixing needs an identifier).
12. Tiny cohorts plus IP could single someone out. The worker never stores IPs in this route, keeps no per-event rows, and the report is token only; the route keeps its no-log rule.

### Event, exactly

`POST /v1/attribution/events`, same route, same client transport:

```json
{"v":1,"event":"active_day","day":7,"cohortWeek":"2026-12-14"}
```

- `event` is `"active_day"`. `day` is one of 0, 1, 7, 30: the number of local calendar days since the install day. `cohortWeek` is the Monday (UTC date string) of the install week. Nothing else: no product, ads, heard, date, country, device, version, identifier, or food data.
- Fires on the first single-entry log of local day N (N in 0, 1, 7, 30) for an install that began on 1.5 or later, after onboarding. Day 0 is the first log on the install day, so D1/D7/D30 can be read as a share of the people who logged on day 0 (installs per week come from App Store Connect for a true install denominator).
- Dedupe on the phone: `pendingActiveDays` and `reportedActiveDays` in UserDefaults (set of ints), written before sending and after 2xx or 400. The worker cannot dedupe (no ID), so duplicates are prevented only on the device.
- Offline: a failed send leaves the day pending. Retry on the next launch, foreground and log, until 37 days after the install week start; then drop. Logging never waits for it.
- Reuse: new `Features/Attribution/ActiveDayReporter.swift` (pure rule plus injected send, like `AttributionReporter`), `AttributionEvent.swift` gets a second event type, `AttributionEventClient.makeRequest` generalized to any `Encodable` event.

### Worker changes (`worker/usda-proxy`)

- `src/attribution/eventSchema.ts`: `z.union` of the existing purchase schema and a new strict `activeDayEventSchema` (`v` 1, `event` literal, `day` in 0/1/7/30, `cohortWeek` a real Monday date). Cross check: `cohortWeek + day - 6 <= receiptDay <= cohortWeek + day + 37` and `cohortWeek` not in the future and within 400 days, else 400.
- `src/attribution/ledger.ts`: second table `retention_daily (day TEXT, cohort_week TEXT, active_day INTEGER, count INTEGER, PRIMARY KEY (day, cohort_week, active_day))`, created with `CREATE TABLE IF NOT EXISTS` in the same Durable Object (no new migration tag). Own daily cap (`RETENTION_DAILY_CAP`, proposal 2000), same 365-day prune on write. `record` splits by event type.
- `src/attribution/index.ts`: same route; no logging; report response gains `retention` rows (additive, old report script still parses).
- `scripts/attributionReport.ts` and `ledgerLogic.ts`: a "Retention by install week" table: week, D0, D1, D7, D30 counts and the share of D0, with the note that a cohort younger than N days has no DN yet.
- Tests (failure modes first, as comment block at the top of each file): `tests/attribution.test.ts`, `attributionLedger.test.ts`, `attributionLedgerLogic.test.ts`; runtime group `make qa-network` artifact `build/runtime-qa/attribution-e2e.json` gets retention cases. No deploy in this task or in the build PR without owner authorization.

### Privacy label diff

Current: Purchase History, Advertising Data, Other Data Types, all Analytics, not linked, not used for tracking. Add exactly one:

| Data type | Purpose | Linked | Tracking |
| --- | --- | --- | --- |
| Usage Data, Product Interaction | Analytics | No | No |

Nothing else changes. Also: `PrivacyInfo.xcprivacy` gets `NSPrivacyCollectedDataTypeProductInteraction` (not linked, not tracking, Analytics); `docs/app-store/privacy-labels-attribution.md` (answers table, "What leaves the phone", review notes sentence); `docs/app-store/privacy-labels.md` published label list.

### Privacy policy wording (`web/src/pages/privacy.astro`)

The trial and purchase section (about lines 55 to 58) says "If you never start a free trial or buy MACROS Pro, none of this is sent to us." That becomes false. Proposed replacement for that sentence and a new one after the event description: "From version 1.5 the app also sends one anonymous count when you log food on your first day, and again on days 1, 7 and 30 after you install. The count has no name, account, device, install identifier or food data. It says only which of those days it was, and the week you installed. We use these counts to see how many people come back." The closing line near 80 ("The anonymous trial and purchase totals are described above.") becomes "The anonymous trial, purchase and return counts are described above." Retention row (12 months) and the sampled-IP caveat apply unchanged. Run the web checks (`web/AGENTS.md`) and deploy only with owner authorization.

### E2E scenarios

Unit-level pure rule is minimal; the proof is E2E: (1) airplane mode, log on fixture day 1, event pending, restore network, relaunch, one POST observed at the local mock worker, none after; (2) day 7 and day 30 once each; (3) upgraded 1.4.x fixture (onboarding done, old `firstSeen`) sends nothing; (4) backup import sends nothing; (5) worker mock rejects an impossible day; (6) report script against the mock prints the cohort table. Artifact: `build/evidence/<date>-retention-1.5/counts/README.md` plus the mock worker request log (body fields only).

## 6. What's New 1.5 card

`WhatsNewRelease(version: "1.5", ...)`, three items:

- Title "Your week, recapped": "Every Monday, see how many days you logged and how many hit your goals."
- Title "A clear finish line": "When calories and protein are both on target, Today tells you the day is done."
- Title "Optional weekly reminder": "Turn on a weekly recap reminder in Settings. It is off until you do."

Symbols `calendar`, `checkmark.circle`, `bell`. No prices, no competitor names, no em dashes. Retention counts are not a feature and get no card line; they live in the privacy policy and label. Update `whats_new_check.py` expectations if it needs the new literal.

## 7. Open questions for the owner

1. **What counts as day complete?** Recommend: calories inside 90% to 110% and protein at or above goal, each only if its goal is set, calories required. Alternative: calories at or above goal (matches the review trigger).
2. **Recap day.** You said Sunday. Recommend keeping the shipped Monday card for last week (full week, no new timing rules, no collision with Sunday-night day-complete and review moments) with the notification on Monday morning. Week stays fixed Monday to Sunday, not the locale's first weekday. Alternative: Sunday card for the week so far, about 1 extra day.
3. **Best day in the recap?** Recommend leave it out for 1.5; "best" invites comparison and needs a rule people could dispute.
4. **Day 0 event.** Your 2026-12-20 decision was "no install events". Day 0 here is "logged on the install day", not an install event, but it is a new kind of count. Recommend approve it; it makes D1/D7/D30 rates readable. Otherwise use App Store Connect installs as the denominator and send only days 1, 7 and 30.
5. **Recap notification default.** Recommend off, offered once from the recap card after the first recap is seen (not a system permission prompt until the person taps).
6. **Free for A, B and the recap notification.** Recommend free, reasons in sections 3 and 4.
7. **Goals changed mid-week.** Recommend judge against current goals and say so on the card; per-day goal history is out of scope.
8. **Review request on day complete.** Keep (already in 1.4.3), but after the new card settles. Recommend yes.
9. **Deploy order.** Worker deploy (new schema, report change) must go before the 1.5 build reaches users, or events will 400 and be dropped (400 is final in the client). Recommend deploy first, with your authorization, and the report script check.
10. **Price check.** Nothing in A, B or C touches StoreKit, `PurchaseStore` or Pro gating, so `PRICES_UNCHANGED=1` should apply after you confirm App Store Connect, per the root rule. `ActiveDayReporter` must not read entitlements.

## 8. Order of work and rough size

1. Owner answers questions 1, 2, 4. (blocking)
2. Failure-mode docs and failing tests for A, B, C (S, about half a day).
3. B day complete plus finish line plus review wait fix (M, 1 day). Goes first because A depends on its shared goal rule and card order.
4. A recap upgrade (calorie goal days, streak), then notification and routing (M-L, 1.5 days; notification routing is the risky part).
5. C worker schema, ledger, report, tests, mock E2E (M, 1 day), then app reporter (S-M, 1 day).
6. Privacy docs, `PrivacyInfo.xcprivacy`, web privacy page, What's New card (S, half a day).
7. E2E runs and evidence, `changes-log.md` entry, owner review, then worker deploy, then the 1.5 build (S-M, 1 day).

Total about 6 working days. Release gates stay with the owner: worker deploy, App Privacy answers in App Store Connect, privacy page publish, TestFlight check of the notification tap on a real device.
