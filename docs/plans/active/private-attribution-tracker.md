# Private Trial and Purchase Attribution

Started 2026-12-20. Owner decisions the same day: add the optional "How did you hear about MACROS?" onboarding page, accept the App Privacy label change, events only for trials and purchases (no install events), the phone calls Apple directly, 12-month retention, privacy text and review notes as drafted. The owner authorized the worker deploy, the report token and the privacy policy publish the same day (see Status).

## What it does

On first launch the app asks Apple (AdServices) whether the install followed an Apple Ads ad and keeps the answer on the phone. Onboarding has one optional question, also kept on the phone. Only when a trial starts or a first payment happens does the app send one anonymous event to `usda-proxy`, which adds 1 to a daily counter. No install ID, IP, token or transaction ID is stored.

The worker also accepts an `active_day` event on the same route for D0, D1, D7 and D30, bucketed by the install's Monday week. It stores only daily cohort/day sums in a separate capped table and adds those rows to the token-protected report. This worker change was deployed 2026-12-21; the live route accepted the event when checked on 2026-12-23.

## Status

- [x] Failure modes written: [app](../../../cal-macro-trackerTests/AttributionTests.md), worker (comment block at the top of each worker test file)
- [x] Worker: schema, ledger, routes, report script, runtime QA group (`make qa-network`, artifact `build/runtime-qa/attribution-e2e.json`)
- [x] App: parser, milestone rules, store, reporter, onboarding page, privacy manifest
- [x] Docs: [privacy label answers and review notes](../../app-store/privacy-labels-attribution.md), privacy policy text, retention row
- [x] 2026-12-20: `ATTRIBUTION_REPORT_TOKEN` created (owner's copy in `~/.macros/attribution-report-token.txt` on the Windows PC, never in the repo) and `usda-proxy` deployed from main `45f3d27a` as version `46947d19` (rollback `2b4835fc`). Live checks: report 404 without or with a wrong token, `{"rows":[]}` with it, malformed event 400, food search 200.
- [x] 2026-12-20: privacy policy published, `macros-web` version `c0e7d676` (rollback `9ac880f8`); macrosios.com/privacy/ shows the new section.
- [ ] Add the three App Privacy answers in App Store Connect and paste the review notes when submitting
- [ ] Price check: owner decision 2026-12-20, no purchase retest when purchase/payment code is unchanged. This change only reads `Transaction.currentEntitlements`; `PurchaseStore`, the paywall, products and Pro gating are untouched. Confirm App Store Connect prices, products and intro offers are unchanged before passing `PRICES_UNCHANGED=1`.
- [ ] TestFlight checks below, recorded here with the build number

## TestFlight checks

| Check | Expected | Result |
| --- | --- | --- |
| Device with Developer Mode on | Apple returns the test payload; log shows `ads=unknown`; nothing is sent | open |
| Developer Mode off, installed from TestFlight | `attribution=false`; log shows `ads=none` (unverified until observed) | open |
| Airplane mode on first launch | App launches, onboarding works, lookup retried on a later launch | open |
| Sandbox trial purchase | Purchase completes as before; no request to `/v1/attribution/events` | open |
| Onboarding | Question appears once, Skip works, VoiceOver reads each choice | open |
| Paywall | All three prices load (no purchase code changed; see the price check line above) | open |

## Reading the report

`cd worker/usda-proxy && bun scripts/attributionReport.ts --from 2026-12-01 --to 2026-12-31 [--spend 42.09]`. It defaults to the production worker and reads the token from `ATTRIBUTION_REPORT_TOKEN` or `~/.macros/attribution-report-token.txt`.

## Not covered by design

People who installed before this build and bought before it, refunds, purchases made outside the app, and anyone whose event never reaches the worker within 30 days.
