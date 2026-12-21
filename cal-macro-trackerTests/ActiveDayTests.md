# Active Day Failure Modes

Written before the tests and the code. Each item has one test in `ActiveDayTests.swift`. Items 19 and 20 are proved by the
loopback end-to-end runs in `RetentionCountsUITests.swift` and `ActiveDayImportTests.swift`; see
`build/evidence/2026-12-21-retention-1.5/counts/README.md`.

1. An upgraded 1.4.x user (onboarding already done at the first 1.5 launch) gets a cohort, or gets one on a later launch.
2. A fresh install's cohort is rewritten by a later launch, so day N slides.
3. `cohortWeek` is not the UTC Monday of the install week: Sunday 23:59 UTC lands on the next Monday, Monday 00:00 UTC on the previous one, or the phone's time zone leaks in.
4. Day N counts 24-hour blocks, not local calendar days, so a 23:59 install and a 00:01 log both land on day 0 or on day 1 wrongly, or a DST change moves a day.
5. A log on a day that is not 0, 1, 7 or 30 sends something (days 2, 6, 8, 29, 31).
6. A missed day (no log on day 1) is sent later from a day 2 log.
7. Two logs on the same day send two events, or a reported day is sent again on a later launch.
8. An offline send is lost instead of staying pending, is retried while the network is still down more than once per run, or is sent twice after the network returns.
9. A 400 from the worker is retried forever. A 429, 5xx or network error is treated as final.
10. A pending day is retried forever, or dropped one day early (limit: 37 days after the Monday of the install week).
11. Anything is recorded or sent before onboarding is done.
12. A clock set before the install day sends something.
13. The body has any key other than `v`, `event`, `day`, `cohortWeek`, or the values differ from the contract.
14. Generalizing the client changes the purchase event bytes, the route, the timeout, or adds an identifying header.
15. A slow or hanging send delays the caller (logging, launch).
16. Triggers that arrive during a run (launch, foreground, log together) send the same day twice.
17. The reporter reads entitlements or StoreKit.
18. A pending day written before the send is lost when the app is killed mid-send, so it is never sent. It must stay pending until 2xx or 400.
19. A backup import or a bulk backfill counts as a day N log. Only `.didSuccessfullyLogFood` counts, and import never posts it.
20. The loopback run shows a request for an upgraded 1.4.x fixture, or a second request after the offline one is delivered.
