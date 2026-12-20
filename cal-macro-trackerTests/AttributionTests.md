# Attribution Failure Modes

Written before the tests and the code. Each item has one test in `AttributionTests.swift`.

1. The Apple test payload (campaign 1234567890, developer mode) is reported as a real campaign.
2. `attribution=false` is stored as `unknown`, or `unknown` is stored as `none`.
3. A payload with no `keywordId` (search match) fails to parse.
4. The 404 retry runs more than 3 attempts in total, or runs for a 400 or a 5xx answer.
5. A second launch asks Apple again after the state is resolved.
6. A failed lookup never gives up, so trial events are held forever (limit: 3 sessions or 48 hours).
7. A restored, family-shared, revoked, legacy (`fullunlock001`), or non-production purchase is reported.
8. A free trial is reported as `paid`, or the paid renewal after a trial is never reported.
9. The same milestone is sent twice after a 204, or dropped after a 429.
10. A 400 from the worker is retried forever.
11. An event is sent before onboarding finishes, losing the optional answer.
12. The encoded JSON contains any key outside the contract (a date, an ID, a country), or differs from the shared fixture bodies.
13. Ad IDs, claim, or conversion are sent when `ads` is not `apple_ads`.
14. A slow or hanging Apple or worker call delays the caller (`PurchaseStore.start()` or a purchase).
15. Reporting continues more than 30 days after the first launch.
16. Fields Apple sends that the contract drops (`orgId`, `adId`, dates, country) end up stored on the device.
