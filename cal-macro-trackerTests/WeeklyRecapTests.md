# Weekly Recap Failure Modes

Written before the code for part A of [retention for 1.5](../docs/plans/active/retention-1.5.md). Each line is covered by a unit test in `WeeklyRecapTests` or `TodayMomentsTests` unless it says E2E. E2E lives in `TodayMomentsUITests` and `WeeklyRecapUITests`.

## Card numbers

- A recap for a week with no logs. `WeeklyRecap.make` returns nil for no days. Unit.
- Shows twice for one week. One seen key `recap:<weekStart>` for the card and the notification path. Unit, E2E.
- Week boundary wrong around a DST change or a time zone. All week math uses `CalendarDay` and the day's own calendar. Unit (a week across the US spring forward, a 23:59 and a 00:01 log).
- A flex day or a planned day off counts as logged. Days logged means days with at least one entry; the streak is a separate number. Unit.
- Calorie or protein "met" differs from Today or from day complete. One shared rule in `MacroGoalRange`. Unit.
- Goals changed mid-week. The card judges all days against current goals and says so ("Judged against your current goals."). Unit.
- Goals of 0 counted as met. A goal of 0 is never met; with no goals set the goal lines and the note are left out, and days logged, average and streak stay. Unit.
- Backfilled logs count; a future day in the week never counts. The fetch is bounded to last week, so a future-dated entry is outside it. Unit.
- Rebuilt from every log on every render. It is fetched for one week only when due (existing), and not at all once seen. Review of the code.
- A recap collides with day complete, the badge sheet, the review request or a tip. Day complete wins and does not burn the recap key; sheets and tips gate the slot. Unit, E2E.

## Notification

- Scheduled for a week with no logs. Only Mondays whose previous week has at least one log (up to now) are scheduled, re-evaluated on every refresh. Unit.
- Numbers go stale. The body is static: "Your week in MACROS is ready." Unit.
- Ids collide with or are removed by the daily and Pro loops. Prefix `recap.weekly.<weekStart>`, not `reminder.`. Unit.
- Far-future Mondays are scheduled with no way to know they will have logs. Only the Monday this week and the next are candidates, because a Monday two weeks out follows a week with no logs yet. Unit.
- Fire date wrong across DST. Built from calendar date components in the current calendar. Unit.
- A Monday whose fire time already passed is scheduled. Only dates after now. Unit.
- Notifications denied or off: the card still works, and nothing nags. Review of the code; the offer button only asks when tapped.
- A system permission prompt before the person asks. The prompt appears only after the toggle in Settings or the recap card button is tapped. E2E.

## Tap routing

- The tap opens nothing, or Add Food. The `weekly-recap` value maps to its own open request, never `add-food`. Unit.
- An unknown or missing value opens Add Food by accident. Unknown values map to no request. Unit.
- It must work from cold start, from the background and with a sheet open. The request resets presented screens, and the slot consumes a stored flag when Today is quiet, so a cold start does not lose it. E2E (cold start via the fixture open request); background and sheet-open are not run on a device.
- The card appears on a day that is not Monday after a notification. The forced path skips the Monday check but not the seen check. E2E.
- A request with nothing due (seen, or no logs) shows nothing and clears the flag. Unit-level rule, E2E.
