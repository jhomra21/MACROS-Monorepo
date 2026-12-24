# App Store privacy labels: trial, purchase and return attribution

Working mapping for the private attribution feature ([tracker](../plans/active/private-attribution-tracker.md)) and, from 1.5, the anonymous return counts ([retention plan](../plans/active/retention-1.5.md), section 5). Owner decisions 2026-12-20: accept the label change, events only for trials and purchases, the phone calls Apple directly, 12-month retention. Nothing here has been entered in App Store Connect. Enter it when the build that contains this feature is submitted.

## What leaves the phone

On first launch the app asks Apple (AdServices) whether the install followed an Apple Ads ad, and keeps the answer on the device. Onboarding has one optional question, "How did you hear about MACROS?", also kept on the device. When a trial starts or a first payment happens, the app sends one anonymous event to the food worker. The worker adds 1 to a daily counter and stores no row per person: no install ID, no IP address, no Apple token, no transaction ID. People who never start a trial or pay send nothing.

The event body is fixed: event (`trial_started` or `paid`), product, the Apple Ads answer, campaign, ad group and keyword IDs when Apple Ads was the source, and the optional answer. It has no date, country, device, version or identifier.

From 1.5 the app also sends one return count, only for installs whose first launch was on 1.5 or later (an upgrade from 1.4.x sends nothing). The first time food is logged on the install day, and again on days 1, 7 and 30 after it, after onboarding, the app sends `{"v":1,"event":"active_day","day":N,"cohortWeek":"YYYY-MM-DD"}` to the same route. `cohortWeek` is the UTC Monday of the install week. There is no install ID, exact install date, device, version, country or food data. The worker adds 1 to a separate daily counter (`retention_daily`) and stores no row per person. A backup import or bulk backfill never sends it. If the phone is offline the day is retried until 37 days after the install week's Monday, then dropped. A reinstall or a second device counts as a new install; that bias is accepted because fixing it would need an identifier.

## Tracking stays No

- Apple states that AdServices does not engage in tracking under App Tracking Transparency, and its payload does not identify a user or device.
- The event has no identifier and is not combined with another company's data. It is not shared with anyone.
- No ATT prompt, no `NSUserTrackingUsageDescription`. `NSPrivacyTracking` stays false and `NSPrivacyTrackingDomains` stays empty.

## Answers to add in App Store Connect

"Do you or your third-party partners collect data from this app?" stays Yes. Add these four. Everything else stays as published on 2026-11-27.

| Data type | Purpose | Linked to the user | Used for tracking |
| --- | --- | --- | --- |
| Purchases, Purchase History | Analytics | No | No |
| Usage Data, Advertising Data | Analytics | No | No |
| Other Data, Other Data Types | Analytics (keep any purpose already selected for this type) | No | No |
| Usage Data, Product Interaction | Analytics | No | No |

Reasons: the event records that a trial or purchase of a named product happened (Purchase History), which Apple Ads campaign and keyword led to the install (Advertising Data), the optional self-reported answer (Other Data Types), and, from 1.5, that food was logged on day 0, 1, 7 or 30 (Product Interaction). The purpose is Analytics. It is not Developer's Advertising or Marketing, because nothing is shown to users or shared with an ad platform.

Not linked: the worker stores only daily sums with no identifier. Caveat to keep: this worker's sampled operational logs (about 1 in 10 requests, 7 days) can hold the IP address and the request path, which shows that an IP sent an attribution event, but never the event contents.

This is the conservative reading. Apple's page does not address aggregate counters, so the plan declares them because the event leaves the phone and is retained. The public label will list Purchases and Usage Data under "Data Not Linked to You".

`PrivacyInfo.xcprivacy` gets the same four entries (`NSPrivacyCollectedDataTypePurchaseHistory`, `NSPrivacyCollectedDataTypeAdvertisingData`, `NSPrivacyCollectedDataTypeOtherDataTypes`, `NSPrivacyCollectedDataTypeProductInteraction`), each not linked, not tracking, purpose Analytics. The manifest on main does not list every type in the published label (for example Photos or Videos). That is outside this change and was left alone.

## App Review notes

Paste into the review notes when submitting:

> MACROS uses Apple's AdServices framework (AAAttribution.attributionToken) to learn whether an install followed one of our Apple Ads campaigns. The app does not use App Tracking Transparency because it does not track: it has no third-party SDKs, no advertising identifier, and no cross-app or cross-site data. The Apple attribution answer stays on the device. Only if the user starts a trial or buys MACROS Pro, the app sends one anonymous event (trial or purchase, plan, Apple Ads campaign, ad group, and keyword IDs, and an optional self-reported "How did you hear about MACROS?" answer) to our server. From version 1.5 the app also sends one anonymous count when food is logged on the install day and on days 1, 7 and 30 after it (only the day number and the install week). Our server stores daily totals only, with no user, device, or transaction identifier. This is declared in App Privacy as Purchase History, Advertising Data, Other Data Types, and Product Interaction, used for Analytics, not linked to the user, not used for tracking. The onboarding question is optional and can be skipped.

## Open before release

- The 1.5 return counts need the worker with the `active_day` schema deployed before the 1.5 build reaches users, or the events return 400 and are dropped. Done: the worker was deployed 2026-12-21, and App Store Connect already listed Product Interaction when 1.5 (78) was submitted on 2026-12-23.
- Owner creates `ATTRIBUTION_REPORT_TOKEN` and authorizes the `usda-proxy` deploy. Until then the route answers 404 and the app keeps each event for up to 30 days of retries.
- This change adds StoreKit reads, so `tools/release/submission_check.py` will probably count it as purchase-adjacent. Record a fresh price check for that build instead of passing `PRICES_UNCHANGED=1`.
- Apple Ads reports are still the cross-check: the ledger should never show more trials or payers than App Store Connect for the same dates.
