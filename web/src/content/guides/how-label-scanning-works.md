---
title: "Free barcode and nutrition label scanner for iPhone"
description: "MACROS looks up barcodes in Open Food Facts and reads nutrition labels on your iPhone. Check the serving and values before you log. Both are free."
published: 2026-11-18
updated: 2026-12-28
draft: false
image: ../../assets/app-images/app-scan-details.png
imageAlt: "MACROS label-scan editor with nutrition values, serving size, and editable food details"
imageCaption: "Check the scan and correct any values that do not match the package."
related:
  - guides/calorie-counter-no-account
  - guides/how-macros-works-offline
  - guides/how-to-set-macro-goals
  - blog/label-calories-4-4-9
faqs:
  - question: "Are barcode and nutrition-label scans free in MACROS?"
    answer: "Yes. Both are free and need no account."
  - question: "Does label reading work offline?"
    answer: "Yes. Apple Vision recognizes the text on the iPhone without a network connection."
  - question: "Does barcode lookup work offline?"
    answer: "It does for a food already saved on your iPhone. A new barcode needs a connection."
---

MACROS matches a barcode to a product, or reads the text of a nutrition label with Apple Vision on your iPhone. Either way, you get a food entry to check, with its serving and the amount you ate, before anything is logged.

MACROS: Nutrition Tracker is an iPhone calorie and macro tracker for iOS 26 or later. Barcode and label scans are free.

| Scan | What it uses | Internet needed? | What is sent |
| --- | --- | --- | --- |
| Barcode | A saved food, or a product from Open Food Facts | Only for a new barcode | The barcode number, for a new barcode |
| Nutrition label | The text printed on the label | No | Nothing for text recognition |
| Meal photo | A picture of your food | Yes | A smaller copy of the photo |

## How does a barcode scan work?

Point the camera at the barcode. MACROS first looks for a saved food with that number. If there is none, it sends the number to its food-search service, which requests the product from Open Food Facts. The request includes standard network details, such as your IP address, and does not include your food diary.

If the lookup cannot run or finds no product, read the package label, use a saved food, or enter the food by hand.

## How does label reading work?

Take a photo of the label with the shutter button. The app passes the image to Apple's Vision text recognition on the device. It can read a label for a product that is missing from the online database. You can also pick a photo from your library, and MACROS looks for a barcode in it before reading the label.

## When does a photo leave the iPhone?

Label text recognition never sends the image. The same camera also estimates meals, though. If MACROS reads none of calories, protein, carbs, or fat from a photo, and you have Pro or a free meal scan left, it treats the picture as a meal. A smaller copy then goes through the MACROS service to Google Gemini for an estimate. MACROS does not store meal photos. If the estimate finds a packaged product, the app searches for it by its name or the words on the package, and sends those as search text. You get 5 meal photo scans without Pro, and the [Pro page](/pro/) lists what Pro adds.

For a label, fill the frame with the nutrition facts and keep the text sharp.

## What should I check after a scan?

Compare the food name, serving description, calories, and nutrients with the package. Product records can be incomplete, and text recognition can misread small print, symbols, or a faint image. Open Edit details to correct a value or add one the scan did not read. MACROS records the values you approve.

<!-- visual:scan-review -->

## How does MACROS scale the numbers to my portion?

If the values describe one serving, MACROS multiplies them by the number of servings you ate. For gram entry, it multiplies them by the grams you ate divided by the confirmed grams in one serving. When a barcode result provides nutrition per 100 g, the app uses the known serving weight to convert those values to a serving before logging.

For example, one and a half servings multiplies each per-serving value by 1.5. If you enter 60 g for a serving that the label defines as 40 g, the multiplier is 60 divided by 40, or 1.5. A source value of 200 calories per 100 g for a confirmed 40 g serving becomes 80 calories per serving.

<!-- visual:serving-ruler -->

<!-- visual:quantity-steps -->

The app does not invent a gram weight for a volume-only serving. Grams stays unavailable until you enter a serving weight in grams. You can still log the food by servings.

Read [what works offline](/guides/how-macros-works-offline/) or the [privacy policy](/privacy/#food-search-and-barcode-lookup).
