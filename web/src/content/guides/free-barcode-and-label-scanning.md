---
title: "Free Barcode and Nutrition-Label Scanning on iPhone"
description: "Compare MACROS barcode lookup with on-device label reading, including free-tier access and which scan needs internet."
published: 2026-12-20
updated: 2026-12-20
draft: false
image: ../../assets/app-images/app-scan-review.png
imageAlt: "MACROS label scan review with serving controls and editable food details"
imageCaption: "Review a scan and correct its serving or nutrition details before logging."
related:
  - guides/how-label-scanning-works
  - guides/how-macros-works-offline
  - guides/iphone-calorie-tracker-no-account
  - guides/switching-from-myfitnesspal
faqs:
  - question: "Are barcode and nutrition-label scans free in MACROS?"
    answer: "Yes. Barcode and nutrition-label scans are included in the MACROS free tier."
  - question: "Does label reading work offline?"
    answer: "Yes. Nutrition-label text recognition runs on the iPhone and does not require a network connection."
  - question: "Does barcode lookup work offline?"
    answer: "No. Barcode lookup requests product information online and needs a connection."
---

MACROS includes barcode and nutrition-label scans in its free tier. Label reading works offline; online barcode lookups need a connection.

MACROS makes this page; here is how we checked. We checked the current product description and app behavior in the MACROS source. We did not run an independent accuracy test.

| Scan path | What it reads | Internet needed? | Free tier? | Source |
| --- | --- | --- | --- | --- |
| Barcode lookup | Product information associated with a barcode | Yes | Yes | [Product facts](/what-is-macros/) |
| Nutrition-label reading | Text printed on a nutrition label | No, recognition runs on iPhone | Yes | [Label-scanning guide](/guides/how-label-scanning-works/) |
| Manual edit | Serving amount and nutrition values | No | Yes | [Scan review steps](/guides/how-label-scanning-works/) |

The scan methods solve different problems. Barcode lookup requests a product record; label reading recognizes printed text. Neither removes the need to review the result and serving details before logging.

## Barcode lookup needs a connection

MACROS sends a scanned barcode to its food-search service to request a matching product. If the lookup cannot run, use a saved food, search when connected, enter the food manually, or read the package label.

## Label reading runs on the phone

The app uses on-device text recognition for nutrition labels. The label image is not uploaded for text recognition. Check the recognized values and correct them as needed. A scan may not provide every nutrient, serving detail, or conversion you need.

Do not treat a volume-only serving as a known weight. If a label or food record does not establish grams, use a user-confirmed conversion or enter a quantity you know.

## What happens after a scan?

Review the serving size and amount eaten. Edit a value if the recognized or returned information is incomplete. A scan is an entry point to review, not an accuracy guarantee.

For the broader network boundary, read [what MACROS can do offline](/guides/how-macros-works-offline/).
