# Private Trial and Purchase Attribution

Started 2026-12-20. Owner decisions the same day: add the optional "How did you hear about MACROS?" onboarding page, accept the App Privacy label change, events only for trials and purchases (no install events), the phone calls Apple directly, 12-month retention, privacy text and review notes as drafted. Deploying the worker and creating the `ATTRIBUTION_REPORT_TOKEN` secret are **not** authorized yet; the app tolerates the route being absent.

## What it does

On first launch the app asks Apple (AdServices) whether the install followed an Apple Ads ad and keeps the answer on the phone. Onboarding has one optional question, also kept on the phone. Only when a trial starts or a first payment happens does the app send one anonymous event to `usda-proxy`, which adds 1 to a daily counter. No install ID, IP, token or transaction ID is stored.

## Status

- [ ] Failure modes written: [app](../../../cal-macro-trackerTests/AttributionTests.md), worker (comment block at the top of each worker test file)
- [ ] Worker: schema, ledger, routes, report script, runtime QA group (`make qa-network`, artifact `build/runtime-qa/attribution-e2e.json`)
- [ ] App: parser, milestone rules, store, reporter, onboarding page, privacy manifest
- [ ] Docs: [privacy label answers and review notes](../../app-store/privacy-labels-attribution.md), privacy policy text, retention row
- [ ] Owner: create `ATTRIBUTION_REPORT_TOKEN` (`wrangler secret put`) and authorize the `usda-proxy` deploy (new Durable Object `AttributionLedger`, migration `v3`, rate limiter `ATTRIBUTION_LIMITER`)
- [ ] Owner: add the three App Privacy answers in App Store Connect and paste the review notes when submitting
- [ ] Owner: fresh recorded price check for the build (this change adds StoreKit reads, so `PRICES_UNCHANGED=1` should not be used)
- [ ] TestFlight checks below, recorded here with the build number

## TestFlight checks

| Check | Expected | Result |
| --- | --- | --- |
| Device with Developer Mode on | Apple returns the test payload; log shows `ads=unknown`; nothing is sent | open |
| Developer Mode off, installed from TestFlight | `attribution=false`; log shows `ads=none` (unverified until observed) | open |
| Airplane mode on first launch | App launches, onboarding works, lookup retried on a later launch | open |
| Sandbox trial purchase | Purchase completes as before; no request to `/v1/attribution/events` | open |
| Onboarding | Question appears once, Skip works, VoiceOver reads each choice | open |
| Paywall | All three prices load (required by `make submission-check`) | open |

## Not covered by design

People who installed before this build and bought before it, refunds, purchases made outside the app, and anyone whose event never reaches the worker within 30 days.
