---
title: "What a Calorie Tracker Can Do Offline on iPhone"
description: "A clear MACROS offline and online matrix: logging and label reading work offline; online food search and barcode lookup need internet."
published: 2026-12-20
updated: 2026-12-20
draft: false
image: ../../assets/app-images/app-add-food.png
imageAlt: "MACROS food search showing on-device matches and online search results"
imageCaption: "Saved on-device matches are distinct from online search results."
related:
  - guides/iphone-calorie-tracker-no-account
  - guides/free-barcode-and-label-scanning
  - guides/how-macros-works-offline
faqs:
  - question: "Does MACROS work fully offline?"
    answer: "No. Logging, saved and bundled foods, and label text recognition work offline, but online food search and barcode lookup need a connection."
  - question: "Can I log food without internet?"
    answer: "Yes. You can log manually and use foods saved on the device."
  - question: "Can MACROS read a nutrition label offline?"
    answer: "Yes. Nutrition-label text recognition runs on the iPhone."
---

MACROS can log food, search saved and bundled foods, and read nutrition labels offline. Online food search and barcode lookup need a connection.

MACROS makes this page; here is how we checked. The boundaries below come from the current product behavior described in the app and website. No network benchmark or independent test is implied.

| Action | Offline? | What to know |
| --- | --- | --- |
| Manual food logging | Yes | Enter details yourself and review before saving. |
| Search saved foods | Yes | Foods already stored on the iPhone remain available. |
| Search bundled common foods | Yes | The app includes a bundled common-food list. |
| Read a nutrition label | Yes | Text recognition runs on the iPhone; review the result. |
| Online food search | No | The request needs a network connection. |
| Barcode lookup | No | The product lookup needs a network connection. |

Offline capability applies to the listed on-device tasks, not every feature. In particular, MACROS is not a fully offline food database.

## Keep logging when a lookup is unavailable

If online search or barcode lookup cannot reach its service, use a saved or bundled food, enter the food manually, or scan its nutrition label. Check serving quantities and nutrients before logging. MACROS does not infer grams from a volume-only serving without a confirmed conversion.

## What requests use the network?

Online search sends a search term to the MACROS food-search service. Barcode lookup sends the barcode. The app does not send the food diary with these lookup requests. See the [privacy policy's lookup details](/privacy/#food-search-and-barcode-lookup).

## Does offline logging need an account?

No. Tracking does not require an account, whether or not you have a connection. Optional sharing is a separate network feature.

Compare the two scan paths in [free barcode and label scanning](/guides/free-barcode-and-label-scanning/).
